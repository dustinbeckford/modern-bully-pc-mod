/*
 * Bully Modern - PlayStation controller support (xinput1_3.dll proxy, 32-bit)
 *
 * Bully only talks to XInput (Xbox controllers). This DLL sits in the game folder as xinput1_3.dll:
 *   - Real XInput pads (Xbox, or Steam Input's virtual pad) are passed straight through.
 *   - DualShock 4 and DualSense (USB or Bluetooth) are read directly over HID and presented
 *     as XInput pads in the free slots, the moment they're plugged in / paired.
 *   - Rumble is forwarded to the Sony pad; the light bar is set to blue while connected.
 *
 * Build: build.bat (MSVC x86). Log: xinput_ps.log next to the game exe.
 */
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <setupapi.h>
#include <hidsdi.h>
#include <cfgmgr32.h>
#include <stdio.h>
#include <stdarg.h>
#include <string.h>
#include <stdlib.h>

#pragma comment(lib, "setupapi.lib")
#pragma comment(lib, "hid.lib")
#pragma comment(lib, "cfgmgr32.lib")
#pragma comment(lib, "user32.lib")

/* ---------------------------------------------------------------- XInput types */
#define XUSER_MAX_COUNT 4
#define XINPUT_GAMEPAD_DPAD_UP 0x0001
#define XINPUT_GAMEPAD_DPAD_DOWN 0x0002
#define XINPUT_GAMEPAD_DPAD_LEFT 0x0004
#define XINPUT_GAMEPAD_DPAD_RIGHT 0x0008
#define XINPUT_GAMEPAD_START 0x0010
#define XINPUT_GAMEPAD_BACK 0x0020
#define XINPUT_GAMEPAD_LEFT_THUMB 0x0040
#define XINPUT_GAMEPAD_RIGHT_THUMB 0x0080
#define XINPUT_GAMEPAD_LEFT_SHOULDER 0x0100
#define XINPUT_GAMEPAD_RIGHT_SHOULDER 0x0200
#define XINPUT_GAMEPAD_GUIDE 0x0400
#define XINPUT_GAMEPAD_A 0x1000
#define XINPUT_GAMEPAD_B 0x2000
#define XINPUT_GAMEPAD_X 0x4000
#define XINPUT_GAMEPAD_Y 0x8000

typedef struct { WORD wButtons; BYTE bLeftTrigger, bRightTrigger; SHORT sThumbLX, sThumbLY, sThumbRX, sThumbRY; } XINPUT_GAMEPAD;
typedef struct { DWORD dwPacketNumber; XINPUT_GAMEPAD Gamepad; } XINPUT_STATE;
typedef struct { WORD wLeftMotorSpeed, wRightMotorSpeed; } XINPUT_VIBRATION;
typedef struct { BYTE Type, SubType; WORD Flags; XINPUT_GAMEPAD Gamepad; XINPUT_VIBRATION Vibration; } XINPUT_CAPABILITIES;
typedef struct { BYTE BatteryType, BatteryLevel; } XINPUT_BATTERY_INFORMATION;
typedef struct { WORD VirtualKey; WCHAR Unicode; WORD Flags; BYTE UserIndex, HidCode; } XINPUT_KEYSTROKE;

typedef DWORD (WINAPI *PFN_GetState)(DWORD, XINPUT_STATE *);
typedef DWORD (WINAPI *PFN_SetState)(DWORD, XINPUT_VIBRATION *);
typedef DWORD (WINAPI *PFN_GetCaps)(DWORD, DWORD, XINPUT_CAPABILITIES *);
typedef void  (WINAPI *PFN_Enable)(BOOL);
typedef DWORD (WINAPI *PFN_GetDSound)(DWORD, GUID *, GUID *);
typedef DWORD (WINAPI *PFN_GetBattery)(DWORD, BYTE, XINPUT_BATTERY_INFORMATION *);
typedef DWORD (WINAPI *PFN_GetKeystroke)(DWORD, DWORD, XINPUT_KEYSTROKE *);

static HMODULE g_real;
static PFN_GetState r_GetState, r_GetStateEx;
static PFN_SetState r_SetState;
static PFN_GetCaps r_GetCaps;
static PFN_Enable r_Enable;
static PFN_GetDSound r_GetDSound;
static PFN_GetBattery r_GetBattery;
static PFN_GetKeystroke r_GetKeystroke;

/* ---------------------------------------------------------------- Sony pads */
#define MAX_PADS 4
enum { PAD_DS4 = 1, PAD_DS5 = 2 };

typedef struct {
	volatile LONG active;
	int type;
	int bluetooth;
	HANDLE h;
	HANDLE thread;
	WCHAR path[512];
	USHORT inLen, outLen;
	CRITICAL_SECTION cs;
	XINPUT_GAMEPAD pad;
	DWORD packet;
	BYTE rumbleL, rumbleR;
	BYTE seq;
} SonyPad;

static SonyPad g_pads[MAX_PADS];
static volatile LONG g_running;
static HANDLE g_scanThread, g_scanEvent;
static volatile LONG g_enabled = 1;
static FILE *g_log;
static int g_warned;
static HMODULE g_self;

static void plog(const char *fmt, ...)
{
	va_list ap;
	SYSTEMTIME t;
	if (!g_log) return;
	GetLocalTime(&t);
	fprintf(g_log, "[%02d:%02d:%02d] ", t.wHour, t.wMinute, t.wSecond);
	va_start(ap, fmt);
	vfprintf(g_log, fmt, ap);
	va_end(ap);
	fputc('\n', g_log);
	fflush(g_log);
}

static DWORD crc32_table[256];
static void crc_init(void)
{
	DWORD i, j, c;
	for (i = 0; i < 256; i++) {
		c = i;
		for (j = 0; j < 8; j++) c = (c & 1) ? 0xEDB88320u ^ (c >> 1) : c >> 1;
		crc32_table[i] = c;
	}
}
static DWORD crc32_bt(BYTE seed, const BYTE *p, int n)
{
	DWORD c = 0xFFFFFFFFu;
	int i;
	c = crc32_table[(c ^ seed) & 0xFF] ^ (c >> 8);
	for (i = 0; i < n; i++) c = crc32_table[(c ^ p[i]) & 0xFF] ^ (c >> 8);
	return ~c;
}

static int pad_type_for(USHORT vid, USHORT pid)
{
	if (vid != 0x054C) return 0;
	switch (pid) {
	case 0x05C4: case 0x09CC: case 0x0BA0: return PAD_DS4;   /* DS4 v1, DS4 v2, wireless dongle */
	case 0x0CE6: case 0x0DF2: return PAD_DS5;                 /* DualSense, DualSense Edge */
	}
	return 0;
}

static SHORT axis(BYTE v, int invert)
{
	int x = ((int)v - 128) * 256;
	if (invert) x = -x - 1;
	if (x > 32767) x = 32767;
	if (x < -32768) x = -32768;
	return (SHORT)x;
}

static WORD hat_to_dpad(BYTE hat)
{
	static const WORD map[9] = {
		XINPUT_GAMEPAD_DPAD_UP,
		XINPUT_GAMEPAD_DPAD_UP | XINPUT_GAMEPAD_DPAD_RIGHT,
		XINPUT_GAMEPAD_DPAD_RIGHT,
		XINPUT_GAMEPAD_DPAD_DOWN | XINPUT_GAMEPAD_DPAD_RIGHT,
		XINPUT_GAMEPAD_DPAD_DOWN,
		XINPUT_GAMEPAD_DPAD_DOWN | XINPUT_GAMEPAD_DPAD_LEFT,
		XINPUT_GAMEPAD_DPAD_LEFT,
		XINPUT_GAMEPAD_DPAD_UP | XINPUT_GAMEPAD_DPAD_LEFT,
		0 };
	return map[hat > 8 ? 8 : hat];
}

/* ---------------------------------------------------------------- user settings
 * Written by the BullyModern in-game menu (Controller page) to
 * _derpy_script_loader\scripts\BullyModern\pad_settings.ini and re-read whenever the file changes. */
static volatile LONG g_cfgVib = 100;          /* rumble strength, percent */
static volatile LONG g_cfgR = 0, g_cfgG = 40, g_cfgB = 255; /* light bar colour */
static volatile LONG g_cfgBright = 100;       /* light bar brightness, percent */
static volatile LONG g_cfgSwapSticks = 0;     /* left-handed: swap the sticks */
static volatile LONG g_cfgSwapAB = 0;         /* swap Cross and Circle */

/* sticks at s[0..3]; face/hat byte b1, shoulder byte b2, ps byte b3; analog triggers l2/r2 */
static void fill_pad(XINPUT_GAMEPAD *g, const BYTE *s, BYTE b1, BYTE b2, BYTE b3, BYTE l2, BYTE r2)
{
	WORD w = hat_to_dpad(b1 & 0x0F);
	if (b1 & 0x10) w |= XINPUT_GAMEPAD_X;       /* square   */
	if (b1 & 0x20) w |= g_cfgSwapAB ? XINPUT_GAMEPAD_B : XINPUT_GAMEPAD_A; /* cross  */
	if (b1 & 0x40) w |= g_cfgSwapAB ? XINPUT_GAMEPAD_A : XINPUT_GAMEPAD_B; /* circle */
	if (b1 & 0x80) w |= XINPUT_GAMEPAD_Y;       /* triangle */
	if (b2 & 0x01) w |= XINPUT_GAMEPAD_LEFT_SHOULDER;
	if (b2 & 0x02) w |= XINPUT_GAMEPAD_RIGHT_SHOULDER;
	if (b2 & 0x10) w |= XINPUT_GAMEPAD_BACK;    /* share / create */
	if (b2 & 0x20) w |= XINPUT_GAMEPAD_START;   /* options  */
	if (b2 & 0x40) w |= XINPUT_GAMEPAD_LEFT_THUMB;
	if (b2 & 0x80) w |= XINPUT_GAMEPAD_RIGHT_THUMB;
	if (b3 & 0x01) w |= XINPUT_GAMEPAD_GUIDE;   /* PS button */
	if (b3 & 0x02) w |= XINPUT_GAMEPAD_BACK;    /* touchpad click also = Back (map) */
	g->wButtons = w;
	{
		int l = g_cfgSwapSticks ? 2 : 0, r = g_cfgSwapSticks ? 0 : 2;
		g->sThumbLX = axis(s[l], 0);
		g->sThumbLY = axis(s[l + 1], 1);
		g->sThumbRX = axis(s[r], 0);
		g->sThumbRY = axis(s[r + 1], 1);
	}
	g->bLeftTrigger = l2;
	g->bRightTrigger = r2;
}

static int parse_report(SonyPad *p, const BYTE *r, DWORD n, XINPUT_GAMEPAD *g)
{
	if (n < 10) return 0;
	if (p->type == PAD_DS4) {
		if (r[0] == 0x01) {                       /* USB, or Bluetooth basic mode */
			fill_pad(g, r + 1, r[5], r[6], r[7], r[8], r[9]);
			return 1;
		}
		if (r[0] == 0x11 && n >= 12) {            /* Bluetooth full mode */
			fill_pad(g, r + 3, r[7], r[8], r[9], r[10], r[11]);
			return 1;
		}
	} else {
		if (r[0] == 0x01 && n >= 11 && !p->bluetooth) {   /* USB */
			fill_pad(g, r + 1, r[8], r[9], r[10], r[5], r[6]);
			return 1;
		}
		if (r[0] == 0x01) {                       /* Bluetooth simple mode: DS4-style layout */
			fill_pad(g, r + 1, r[5], r[6], r[7], r[8], r[9]);
			return 1;
		}
		if (r[0] == 0x31 && n >= 12) {            /* Bluetooth full mode */
			fill_pad(g, r + 2, r[9], r[10], r[11], r[6], r[7]);
			return 1;
		}
	}
	return 0;
}

static BOOL write_report(SonyPad *p, BYTE *buf, DWORD len)
{
	OVERLAPPED ov;
	DWORD done = 0;
	BOOL ok;
	BYTE out[1024]; /* Windows HID wants exactly OutputReportByteLength bytes: zero-pad (like hidapi) */
	DWORD n = len;
	if (p->outLen > n && p->outLen <= sizeof out) n = p->outLen;
	if (n > sizeof out) n = sizeof out;
	memset(out, 0, sizeof out);
	memcpy(out, buf, len < n ? len : n);
	memset(&ov, 0, sizeof ov);
	ov.hEvent = CreateEventW(NULL, TRUE, FALSE, NULL);
	ok = WriteFile(p->h, out, n, NULL, &ov);
	if (!ok && GetLastError() == ERROR_IO_PENDING) {
		if (WaitForSingleObject(ov.hEvent, 100) == WAIT_OBJECT_0)
			ok = GetOverlappedResult(p->h, &ov, &done, FALSE);
		else
			CancelIo(p->h);
	}
	CloseHandle(ov.hEvent);
	return ok;
}

/* rumble + light bar */
static void send_output(SonyPad *p)
{
	BYTE buf[80];
	BYTE R = (BYTE)(g_cfgR * g_cfgBright / 100), G = (BYTE)(g_cfgG * g_cfgBright / 100), B = (BYTE)(g_cfgB * g_cfgBright / 100);
	memset(buf, 0, sizeof buf);
	if (p->type == PAD_DS4) {
		if (!p->bluetooth) {
			buf[0] = 0x05; buf[1] = 0x07;
			buf[4] = p->rumbleR; buf[5] = p->rumbleL;
			buf[6] = R; buf[7] = G; buf[8] = B;
			write_report(p, buf, p->outLen ? p->outLen : 32);
		} else {
			DWORD crc;
			buf[0] = 0x11; buf[1] = 0xC4; buf[3] = 0x03; /* HID+CRC; enable rumble + light bar */
			buf[6] = p->rumbleR; buf[7] = p->rumbleL;
			buf[8] = R; buf[9] = G; buf[10] = B;
			crc = crc32_bt(0xA2, buf, 74);
			memcpy(buf + 74, &crc, 4);
			write_report(p, buf, 78);
		}
	} else {
		BYTE *c; /* common 47-byte DualSense output block */
		if (!p->bluetooth) {
			buf[0] = 0x02;
			c = buf + 1;
		} else {
			buf[0] = 0x31;
			buf[1] = 0x02;         /* magic value (same as SDL) */
			c = buf + 2;
		}
		c[0] = 0x03;               /* rumble emulation + use rumble values */
		c[1] = 0x04;               /* light bar control */
		c[2] = p->rumbleR;         /* right (light) motor */
		c[3] = p->rumbleL;         /* left (heavy) motor */
		c[44] = R; c[45] = G; c[46] = B;
		if (!p->bluetooth) {
			write_report(p, buf, p->outLen ? p->outLen : 48);
		} else {
			DWORD crc = crc32_bt(0xA2, buf, 74);
			memcpy(buf + 74, &crc, 4);
			write_report(p, buf, 78);
		}
	}
}

static void close_pad(SonyPad *p)
{
	EnterCriticalSection(&p->cs);
	InterlockedExchange(&p->active, 0);
	memset(&p->pad, 0, sizeof p->pad);
	LeaveCriticalSection(&p->cs);
	if (p->h != INVALID_HANDLE_VALUE && p->h) {
		CancelIoEx(p->h, NULL);
		CloseHandle(p->h);
	}
	p->h = INVALID_HANDLE_VALUE;
	p->path[0] = 0;
}

static DWORD WINAPI read_thread(LPVOID arg)
{
	SonyPad *p = (SonyPad *)arg;
	BYTE buf[1024]; /* Bluetooth DS4 input reports are 547 bytes */
	DWORD want = p->inLen && p->inLen <= sizeof buf ? p->inLen : sizeof buf;
	OVERLAPPED ov;
	XINPUT_GAMEPAD g;
	memset(&ov, 0, sizeof ov);
	ov.hEvent = CreateEventW(NULL, TRUE, FALSE, NULL);
	send_output(p);
	while (g_running && p->active) {
		DWORD n = 0;
		BOOL ok;
		ResetEvent(ov.hEvent);
		ok = ReadFile(p->h, buf, want, NULL, &ov);
		if (!ok && GetLastError() != ERROR_IO_PENDING) break;
		if (WaitForSingleObject(ov.hEvent, 1000) != WAIT_OBJECT_0) {
			CancelIo(p->h);
			continue; /* no data for a second: pad idle, keep waiting */
		}
		if (!GetOverlappedResult(p->h, &ov, &n, FALSE)) break;
		if (parse_report(p, buf, n, &g)) {
			EnterCriticalSection(&p->cs);
			if (memcmp(&g, &p->pad, sizeof g) != 0) {
				p->pad = g;
				p->packet++;
			}
			LeaveCriticalSection(&p->cs);
		}
	}
	CloseHandle(ov.hEvent);
	plog("pad %d disconnected", (int)(p - g_pads));
	close_pad(p);
	return 0;
}

static int path_in_use(const WCHAR *path)
{
	int i;
	for (i = 0; i < MAX_PADS; i++)
		if (g_pads[i].active && _wcsicmp(g_pads[i].path, path) == 0) return 1;
	return 0;
}

static void try_open_path(const WCHAR *path)
{
	HIDD_ATTRIBUTES attr;
	PHIDP_PREPARSED_DATA pp;
	HIDP_CAPS caps;
	HANDLE h;
	int type, slot;
	SonyPad *p;
	if (path_in_use(path)) return;
	/* query with no access rights first: works for every HID device, even keyboards/mice in use */
	h = CreateFileW(path, 0, FILE_SHARE_READ | FILE_SHARE_WRITE, NULL, OPEN_EXISTING, 0, NULL);
	if (h == INVALID_HANDLE_VALUE) return;
	attr.Size = sizeof attr;
	type = HidD_GetAttributes(h, &attr) ? pad_type_for(attr.VendorID, attr.ProductID) : 0;
	CloseHandle(h);
	if (!type) return;
	static int seen; if (seen++ < 8) plog("found Sony device %04X:%04X", attr.VendorID, attr.ProductID);
	h = CreateFileW(path, GENERIC_READ | GENERIC_WRITE, FILE_SHARE_READ | FILE_SHARE_WRITE,
	                NULL, OPEN_EXISTING, FILE_FLAG_OVERLAPPED, NULL);
	if (h == INVALID_HANDLE_VALUE) {
		DWORD err = GetLastError();
		h = CreateFileW(path, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE,
		                NULL, OPEN_EXISTING, FILE_FLAG_OVERLAPPED, NULL);
		if (!g_warned) plog("Sony pad %04X: read/write open failed (error %lu)%s", attr.ProductID, err,
		                    h == INVALID_HANDLE_VALUE ? ", read-only also failed - is another tool (DS4Windows/HidHide) hiding it?" : ", using read-only (no rumble)");
		g_warned = 1;
		if (h == INVALID_HANDLE_VALUE) return;
	}
	if (!HidD_GetPreparsedData(h, &pp)) { CloseHandle(h); return; }
	HidP_GetCaps(pp, &caps);
	HidD_FreePreparsedData(pp);
	if (caps.UsagePage != 0x01 || caps.Usage != 0x05) { static int skip; if (skip++ < 8) plog("skipping collection usage %04X:%04X", caps.UsagePage, caps.Usage); CloseHandle(h); return; } /* gamepad collection only */
	for (slot = 0; slot < MAX_PADS && g_pads[slot].active; slot++) {}
	if (slot == MAX_PADS) { CloseHandle(h); return; }
	p = &g_pads[slot];
	p->h = h;
	p->type = type;
	p->inLen = caps.InputReportByteLength;
	p->outLen = caps.OutputReportByteLength;
	/* USB pads report 64-byte input; Bluetooth reports differ (DS4 547, DualSense 78, or 10 in simple mode) */
	p->bluetooth = caps.InputReportByteLength != 64;
	p->rumbleL = p->rumbleR = 0;
	p->packet = 1;
	memset(&p->pad, 0, sizeof p->pad);
	lstrcpynW(p->path, path, 512);
	if (p->type == PAD_DS4 && p->bluetooth) {
		/* reading feature report 0x02 switches a Bluetooth DS4 into full report mode */
		BYTE feat[64];
		memset(feat, 0, sizeof feat);
		feat[0] = 0x02;
		HidD_GetFeature(h, feat, 37);
	}
	if (p->type == PAD_DS5 && p->bluetooth) {
		/* feature report 0x05 (calibration) switches a Bluetooth DualSense into full report mode */
		BYTE feat[64];
		memset(feat, 0, sizeof feat);
		feat[0] = 0x05;
		HidD_GetFeature(h, feat, 41);
	}
	InterlockedExchange(&p->active, 1);
	plog("pad %d connected: %s over %s (vid %04X pid %04X, in %u out %u)", slot,
	     type == PAD_DS4 ? "DualShock 4" : "DualSense", p->bluetooth ? "Bluetooth" : "USB",
	     attr.VendorID, attr.ProductID, caps.InputReportByteLength, caps.OutputReportByteLength);
	p->thread = CreateThread(NULL, 0, read_thread, p, 0, NULL);
	if (p->thread) CloseHandle(p->thread);
}

/* Steam hides controllers it manages from SetupDi enumeration inside games, so enumerate with
 * the Configuration Manager API first and fall back to SetupDi. */
static void scan_devices(void)
{
	GUID hid;
	ULONG len = 0;
	HDEVINFO set;
	SP_DEVICE_INTERFACE_DATA ifd;
	DWORD idx;
	HidD_GetHidGuid(&hid);
	if (CM_Get_Device_Interface_List_SizeW(&len, &hid, NULL, CM_GET_DEVICE_INTERFACE_LIST_PRESENT) == CR_SUCCESS && len > 1) {
		WCHAR *list = (WCHAR *)HeapAlloc(GetProcessHeap(), HEAP_ZERO_MEMORY, len * sizeof(WCHAR));
		if (list) {
			if (CM_Get_Device_Interface_ListW(&hid, NULL, list, len, CM_GET_DEVICE_INTERFACE_LIST_PRESENT) == CR_SUCCESS) {
				WCHAR *it;
				for (it = list; *it; it += lstrlenW(it) + 1) try_open_path(it);
			}
			HeapFree(GetProcessHeap(), 0, list);
		}
	}
	set = SetupDiGetClassDevsW(&hid, NULL, NULL, DIGCF_PRESENT | DIGCF_DEVICEINTERFACE);
	if (set == INVALID_HANDLE_VALUE) return;
	ifd.cbSize = sizeof ifd;
	for (idx = 0; SetupDiEnumDeviceInterfaces(set, NULL, &hid, idx, &ifd); idx++) {
		BYTE detailBuf[1024];
		SP_DEVICE_INTERFACE_DETAIL_DATA_W *det = (SP_DEVICE_INTERFACE_DETAIL_DATA_W *)detailBuf;
		det->cbSize = sizeof(SP_DEVICE_INTERFACE_DETAIL_DATA_W);
		if (SetupDiGetDeviceInterfaceDetailW(set, &ifd, det, sizeof detailBuf, NULL, NULL))
			try_open_path(det->DevicePath);
	}
	SetupDiDestroyDeviceInfoList(set);
}

static DWORD WINAPI scan_thread(LPVOID arg)
{
	(void)arg;
	while (g_running) {
		scan_devices();
		WaitForSingleObject(g_scanEvent, 1000); /* re-scan every second for hot-plug */
	}
	return 0;
}

static void start(void)
{
	WCHAR sys[MAX_PATH], path[MAX_PATH], logpath[MAX_PATH], *slash;
	static const WCHAR *names[] = { L"\\xinput1_3.dll", L"\\xinput1_4.dll", L"\\xinput9_1_0.dll" };
	int i;

	(void)logpath; (void)slash;
	plog("starting up");
	crc_init();

	GetSystemDirectoryW(sys, MAX_PATH); /* SysWOW64 for this 32-bit process */
	for (i = 0; i < 3 && !g_real; i++) {
		lstrcpyW(path, sys);
		lstrcatW(path, names[i]);
		g_real = LoadLibraryW(path);
		if (g_real) plog("real XInput: %ls", path);
	}
	if (g_real) {
		r_GetState = (PFN_GetState)GetProcAddress(g_real, "XInputGetState");
		r_GetStateEx = (PFN_GetState)GetProcAddress(g_real, (LPCSTR)100);
		r_SetState = (PFN_SetState)GetProcAddress(g_real, "XInputSetState");
		r_GetCaps = (PFN_GetCaps)GetProcAddress(g_real, "XInputGetCapabilities");
		r_Enable = (PFN_Enable)GetProcAddress(g_real, "XInputEnable");
		r_GetDSound = (PFN_GetDSound)GetProcAddress(g_real, "XInputGetDSoundAudioDeviceGuids");
		r_GetBattery = (PFN_GetBattery)GetProcAddress(g_real, "XInputGetBatteryInformation");
		r_GetKeystroke = (PFN_GetKeystroke)GetProcAddress(g_real, "XInputGetKeystroke");
	} else {
		plog("no system XInput found - Sony pads only");
	}

	for (i = 0; i < MAX_PADS; i++) {
		InitializeCriticalSection(&g_pads[i].cs);
		g_pads[i].h = INVALID_HANDLE_VALUE;
	}
	g_running = 1;
	g_scanEvent = CreateEventW(NULL, FALSE, FALSE, NULL);
	/* find pads before the game's first query: games often check once at startup and never again */
	scan_devices();
	{
		int n = 0;
		for (i = 0; i < MAX_PADS; i++) if (g_pads[i].active) n++;
		plog("initial scan done: %d PS pad(s) ready", n);
	}
	g_scanThread = CreateThread(NULL, 0, scan_thread, NULL, 0, NULL);
}

/* ---------------------------------------------------------------- slot mapping
 * XInput user index u: if a real XInput pad is there, use it. Otherwise it is the k-th free slot,
 * and gets the k-th connected Sony pad. */
static volatile LONG g_started;
static LONG g_realOk[XUSER_MAX_COUNT];
static DWORD g_realTick[XUSER_MAX_COUNT];

static void ensure_started(void)
{
	static volatile LONG done;
	if (done) return;
	if (InterlockedCompareExchange(&g_started, 1, 0) == 0) {
		start();
		InterlockedExchange(&done, 1);
	} else {
		while (!done) Sleep(1);
	}
}

/* polling an empty XInput slot is slow, so empty slots are only re-checked once a second */
static int real_connected(DWORD u)
{
	XINPUT_STATE tmp;
	DWORD now = GetTickCount();
	if (!r_GetState) return 0;
	if (g_realOk[u] || now - g_realTick[u] > 1000) {
		LONG was = g_realOk[u];
		g_realOk[u] = r_GetState(u, &tmp) == ERROR_SUCCESS;
		if (was != g_realOk[u]) plog("XInput slot %lu: real pad %s (Xbox pad or Steam Input virtual pad)", u, g_realOk[u] ? "connected" : "disconnected");
		g_realTick[u] = now;
	}
	return g_realOk[u];
}

/* Slot order: directly-read Sony pads first (slot 0, 1, ...), then real XInput pads (Xbox pads or
 * Steam Input's virtual pad). So a PS controller always lands in slot 0, which is the one Bully uses. */
static int sony_count(void)
{
	int i, n = 0;
	for (i = 0; i < MAX_PADS; i++) if (g_pads[i].active) n++;
	return n;
}
static SonyPad *sony_index(int k)
{
	int i, n = 0;
	for (i = 0; i < MAX_PADS; i++) {
		if (g_pads[i].active) {
			if (n == k) return &g_pads[i];
			n++;
		}
	}
	return NULL;
}
/* returns the Sony pad for this user slot, or NULL and the real XInput index in *real (-1 = none) */
static SonyPad *map_user(DWORD user, int *real)
{
	int n = sony_count();
	*real = -1;
	if ((int)user < n) return sony_index((int)user);
	if ((int)user - n < XUSER_MAX_COUNT) *real = (int)user - n;
	return NULL;
}

static volatile LONG g_calls, g_activity;
static WORD g_lastButtons[XUSER_MAX_COUNT];
static void note_activity(DWORD user, const XINPUT_STATE *st, const char *src)
{
	WORD b = st->Gamepad.wButtons;
	int moving = st->Gamepad.sThumbLX > 12000 || st->Gamepad.sThumbLX < -12000 || st->Gamepad.sThumbLY > 12000 || st->Gamepad.sThumbLY < -12000;
	if ((b && b != g_lastButtons[user]) || (moving && !g_lastButtons[user])) {
		if (g_activity < 12) {
			InterlockedIncrement(&g_activity);
			plog("game read input on slot %lu from %s: buttons %04X  LX %d LY %d  LT %u RT %u", user, src, b,
			     st->Gamepad.sThumbLX, st->Gamepad.sThumbLY, st->Gamepad.bLeftTrigger, st->Gamepad.bRightTrigger);
		}
	}
	g_lastButtons[user] = b ? b : (WORD)(moving ? 1 : 0);
}

static volatile WORD g_padButtons; /* slot 0, as the game last read it */
static DWORD get_state_inner(PFN_GetState real, DWORD user, XINPUT_STATE *st, int ex);
static DWORD get_state(PFN_GetState real, DWORD user, XINPUT_STATE *st, int ex)
{
	DWORD r = get_state_inner(real, user, st, ex);
	if (user == 0) g_padButtons = r == ERROR_SUCCESS ? st->Gamepad.wButtons : 0;
	return r;
}
static DWORD get_state_inner(PFN_GetState real, DWORD user, XINPUT_STATE *st, int ex)
{
	SonyPad *p;
	int r;
	LONG calls;
	ensure_started();
	if (user >= XUSER_MAX_COUNT || !st) return ERROR_BAD_ARGUMENTS;
	calls = InterlockedIncrement(&g_calls);
	if (calls == 1 || calls == 100 || calls == 1000 || calls == 20000)
		plog("game has called XInputGetState %ld times (last: slot %lu, %d PS pad(s) connected)", calls, user, sony_count());
	p = map_user(user, &r);
	if (!p) {
		if (r < 0 || !real || !real_connected((DWORD)r)) return ERROR_DEVICE_NOT_CONNECTED;
		if (real((DWORD)r, st) != ERROR_SUCCESS) { g_realOk[r] = 0; return ERROR_DEVICE_NOT_CONNECTED; }
		note_activity(user, st, "real XInput / Steam");
		return ERROR_SUCCESS;
	}
	EnterCriticalSection(&p->cs);
	st->dwPacketNumber = p->packet;
	st->Gamepad = p->pad;
	LeaveCriticalSection(&p->cs);
	if (!ex) st->Gamepad.wButtons &= ~XINPUT_GAMEPAD_GUIDE;
	if (!g_enabled) memset(&st->Gamepad, 0, sizeof st->Gamepad);
	note_activity(user, st, p->type == PAD_DS4 ? "DualShock 4" : "DualSense");
	return ERROR_SUCCESS;
}

/* ---------------------------------------------------------------- exports */
DWORD WINAPI XInputGetState(DWORD user, XINPUT_STATE *st) { return get_state(r_GetState, user, st, 0); }
DWORD WINAPI XInputGetStateEx(DWORD user, XINPUT_STATE *st) { return get_state(r_GetStateEx ? r_GetStateEx : r_GetState, user, st, 1); }

static DWORD XInputSetState_impl(DWORD user, XINPUT_VIBRATION *v);
DWORD WINAPI XInputSetState(DWORD user, XINPUT_VIBRATION *v) { return XInputSetState_impl(user, v); }
static DWORD XInputSetState_impl(DWORD user, XINPUT_VIBRATION *v)
{
	{ static int once; if (!once++) plog("game called XInputSetState"); }
	SonyPad *p;
	int r;
	ensure_started();
	if (user >= XUSER_MAX_COUNT || !v) return ERROR_BAD_ARGUMENTS;
	p = map_user(user, &r);
	if (!p) {
		if (r >= 0 && real_connected((DWORD)r)) return r_SetState ? r_SetState((DWORD)r, v) : ERROR_SUCCESS;
		return ERROR_DEVICE_NOT_CONNECTED;
	}
	{
		BYTE L = (BYTE)((v->wLeftMotorSpeed >> 8) * g_cfgVib / 100), R = (BYTE)((v->wRightMotorSpeed >> 8) * g_cfgVib / 100);
		if (!g_enabled) L = R = 0;
		if (L != p->rumbleL || R != p->rumbleR) {
			p->rumbleL = L;
			p->rumbleR = R;
			send_output(p);
		}
	}
	return ERROR_SUCCESS;
}

static DWORD XInputGetCapabilities_impl(DWORD user, DWORD flags, XINPUT_CAPABILITIES *c);
DWORD WINAPI XInputGetCapabilities(DWORD user, DWORD flags, XINPUT_CAPABILITIES *c) { return XInputGetCapabilities_impl(user, flags, c); }
static DWORD XInputGetCapabilities_impl(DWORD user, DWORD flags, XINPUT_CAPABILITIES *c)
{
	{ static int once; if (!once++) plog("game called XInputGetCapabilities"); }
	int r;
	ensure_started();
	if (user >= XUSER_MAX_COUNT || !c) return ERROR_BAD_ARGUMENTS;
	if (!map_user(user, &r)) {
		if (r >= 0 && real_connected((DWORD)r)) return r_GetCaps ? r_GetCaps((DWORD)r, flags, c) : ERROR_DEVICE_NOT_CONNECTED;
		return ERROR_DEVICE_NOT_CONNECTED;
	}
	memset(c, 0, sizeof *c);
	c->Type = 1;      /* XINPUT_DEVTYPE_GAMEPAD */
	c->SubType = 1;   /* XINPUT_DEVSUBTYPE_GAMEPAD */
	c->Gamepad.wButtons = 0xF3FF;
	c->Gamepad.bLeftTrigger = c->Gamepad.bRightTrigger = 0xFF;
	c->Gamepad.sThumbLX = c->Gamepad.sThumbLY = c->Gamepad.sThumbRX = c->Gamepad.sThumbRY = (SHORT)0xFFC0;
	c->Vibration.wLeftMotorSpeed = c->Vibration.wRightMotorSpeed = 0xFFFF;
	return ERROR_SUCCESS;
}

void WINAPI XInputEnable(BOOL enable)
{
	{ static int once; if (!once++) plog("game called XInputEnable"); }
	ensure_started();
	InterlockedExchange(&g_enabled, enable ? 1 : 0);
	if (r_Enable) r_Enable(enable);
}

DWORD WINAPI XInputGetDSoundAudioDeviceGuids(DWORD user, GUID *render, GUID *capture)
{
	if (r_GetDSound) return r_GetDSound(user, render, capture);
	return ERROR_DEVICE_NOT_CONNECTED;
}

DWORD WINAPI XInputGetBatteryInformation(DWORD user, BYTE type, XINPUT_BATTERY_INFORMATION *b)
{
	if (r_GetBattery) return r_GetBattery(user, type, b);
	return ERROR_DEVICE_NOT_CONNECTED;
}

DWORD WINAPI XInputGetKeystroke(DWORD user, DWORD reserved, XINPUT_KEYSTROKE *k)
{
	if (r_GetKeystroke) return r_GetKeystroke(user, reserved, k);
	return ERROR_EMPTY;
}

/* ---------------------------------------------------------------- Bully: treat PS pads as XInput pads
 * Bully: Scholarship Edition (Steam) reads controllers like this: while DirectInput enumerates the
 * joysticks, a helper at 0x7380C0 asks WMI whether each one "is an XInput device". Only those get their
 * own controller record, an XInput slot and per-frame XInputGetState polling (which lands in this DLL).
 * Everything else is lumped in with keyboard + mouse as a generic DirectInput pad with no default buttons.
 * A DualShock 4 / DualSense fails that check, so we replace the helper: Sony pads (which this DLL serves
 * as XInput slot 0..) and genuine XInput pads ("IG_" in the device path) return TRUE. The patch is only
 * applied after the exact original bytes are found, so other builds of the exe are never touched.
 * (The Steam exe decrypts its code at startup, so we keep checking until the bytes appear.) */
static const BYTE BULLY_ISXI_SIG[] = { 0x81, 0xEC, 0x84, 0x00, 0x00, 0x00, 0x53, 0x56, 0x57, 0x33, 0xDB, 0x6A, 0x4C };
#define BULLY_ISXI_ADDR 0x007380C0u

static int bully_sig_ok(void)
{
	MEMORY_BASIC_INFORMATION mbi;
	if (!VirtualQuery((LPCVOID)BULLY_ISXI_ADDR, &mbi, sizeof mbi) || mbi.State != MEM_COMMIT) return 0;
	if (mbi.Protect & (PAGE_NOACCESS | PAGE_GUARD)) return 0;
	return memcmp((const void *)BULLY_ISXI_ADDR, BULLY_ISXI_SIG, sizeof BULLY_ISXI_SIG) == 0;
}

static int raw_input_is_xinput(USHORT vid, USHORT pid)
{
	UINT n = 0, i, found = 0;
	RAWINPUTDEVICELIST *list;
	char want_v[16], want_p[16];
	if (GetRawInputDeviceList(NULL, &n, sizeof(RAWINPUTDEVICELIST)) != 0 || n == 0) return 0;
	list = (RAWINPUTDEVICELIST *)calloc(n, sizeof *list);
	if (!list) return 0;
	if (GetRawInputDeviceList(list, &n, sizeof(RAWINPUTDEVICELIST)) == (UINT)-1) { free(list); return 0; }
	wsprintfA(want_v, "VID_%04X", vid);
	wsprintfA(want_p, "PID_%04X", pid);
	for (i = 0; i < n && !found; i++) {
		char name[512];
		UINT len = sizeof name;
		if (list[i].dwType != RIM_TYPEHID) continue;
		if (GetRawInputDeviceInfoA(list[i].hDevice, RIDI_DEVICENAME, name, &len) == (UINT)-1) continue;
		name[sizeof name - 1] = 0;
		CharUpperA(name);
		if (strstr(name, "IG_") && strstr(name, want_v) && strstr(name, want_p)) found = 1;
	}
	free(list);
	return found;
}

/* replacement for Bully's BOOL __cdecl IsXInputDevice(const GUID *guidProduct) */
static BOOL __cdecl bully_is_xinput_device(const GUID *g)
{
	static LONG calls;
	USHORT vid, pid;
	BOOL r;
	if (!g) return FALSE;
	vid = LOWORD(g->Data1);
	pid = HIWORD(g->Data1);
	r = pad_type_for(vid, pid) ? TRUE : (raw_input_is_xinput(vid, pid) ? TRUE : FALSE);
	if (InterlockedIncrement(&calls) <= 16)
		plog("Bully asked about controller VID %04X PID %04X -> %s", vid, pid, r ? "XInput pad" : "generic DirectInput");
	return r;
}




/* ---------------------------------------------------------------- Bully: import-table guard
 * Overlay/capture tools (Steam overlay, recording apps) hook the exported XInput functions of whatever
 * xinput1_3.dll is loaded and can swallow every call. Bully reaches XInput through its import table
 * (0x8FC2A4 GetCapabilities, 0x8FC2A8 SetState, 0x8FC2AC GetState), so we point those entries at private
 * copies the hooks don't know about and re-assert them every second. */
static volatile LONG g_priv[3]; /* also keeps the linker from folding these into the exported functions */
static DWORD WINAPI priv_GetState(DWORD u, XINPUT_STATE *st) { g_priv[0]++; return get_state(r_GetState, u, st, 0); }
static DWORD WINAPI priv_SetState(DWORD u, XINPUT_VIBRATION *v) { g_priv[1]++; return XInputSetState_impl(u, v); }
static DWORD WINAPI priv_GetCaps(DWORD u, DWORD f, XINPUT_CAPABILITIES *c) { g_priv[2]++; return XInputGetCapabilities_impl(u, f, c); }
static void bully_iat_guard(void)
{
	static const struct { DWORD slot; void *fn; const char *name; } e[] = {
		{ 0x008FC2ACu, (void *)priv_GetState, "XInputGetState" },
		{ 0x008FC2A8u, (void *)priv_SetState, "XInputSetState" },
		{ 0x008FC2A4u, (void *)priv_GetCaps, "XInputGetCapabilities" },
	};
	static const void *mine[3];
	static int logged[3];
	int i;
	if (!mine[0]) { mine[0] = (void *)XInputGetState; mine[1] = (void *)XInputSetState; mine[2] = (void *)XInputGetCapabilities; }
	for (i = 0; i < 3; i++) {
		void * volatile *slot = (void * volatile *)e[i].slot;
		void *cur = *slot;
		DWORD old;
		if (cur == e[i].fn) continue;
		/* only take over entries that still lead to this DLL (never touch a foreign wrapper chain) */
		if (cur != mine[i] && !(g_self && (BYTE *)cur >= (BYTE *)g_self && (BYTE *)cur < (BYTE *)g_self + 0x100000)) {
			if (logged[i] < 1) { logged[i]++; plog("import guard: %s entry points elsewhere (%p) - left alone", e[i].name, cur); }
			continue;
		}
		if (VirtualProtect((void *)slot, 4, PAGE_READWRITE, &old)) {
			*slot = e[i].fn;
			VirtualProtect((void *)slot, 4, old, &old);
			if (logged[i] < 3) { logged[i]++; plog("import guard: %s now goes straight to xinput_ps (bypasses overlay hooks)", e[i].name); }
		}
	}
}

/* ---------------------------------------------------------------- car tuning
 * main.lua writes what it wants into [car] of pad_settings.ini; the numbers go into the game's handling table. */
#define TUNE_TABLE (0x00C2DED0u + 0x14u)
#include "tune.h"
static int g_tune[6] = {0, 100, 100, 100, 100, 100}, g_weight;
static char g_fixes[2048];
static int g_fixesDirty, g_tableReady;
static volatile LONG g_horn = 1; /* L3 / H honks in a car */
static void tune_read(const char *path)
{
	static const char *key[6] = {"row", "top", "power", "grip", "brakes", "steer"};
	int i, v[6];
	for (i = 0; i < 6; i++) v[i] = GetPrivateProfileIntA("car", key[i], i ? 100 : 0, path);
	if (g_tune[0] && g_tune[0] != v[0]) tune_set(g_tune[0], 100, 100, 100, 100, 100);
	if (v[0] && memcmp(v, g_tune, sizeof(v)) != 0)
		plog("car tuning: row %d, top %d%%, power %d%%, grip %d%%, brakes %d%%, steering %d%% - %s",
			v[0], v[1], v[2], v[3], v[4], v[5], tune_set(v[0], v[1], v[2], v[3], v[4], v[5]) ? "done" : "table not recognised");
	memcpy(g_tune, v, sizeof(v));
	g_weight = GetPrivateProfileIntA("car", "weight", 0, path);
	InterlockedExchange(&g_horn, GetPrivateProfileIntA("car", "horn", 1, path));
	GetPrivateProfileStringA("car", "fixes", "", g_fixes, sizeof(g_fixes), path);
	g_fixesDirty = 1;
}
/* after the weights, so that a percent is of the weight the car really has */
static void fixes_apply(void)
{
	static char last[sizeof(g_fixes)];
	int n;
	if (!g_fixesDirty || !g_tableReady) return;
	g_fixesDirty = 0;
	if (!lstrcmpA(last, g_fixes)) return;
	lstrcpyA(last, g_fixes);
	n = tune_fixes(g_fixes);
	plog("car handling: %d numbers set", n);
}
/* as soon as the game has filled the table, long before the first car */
static void tune_weights(void)
{
	static int done, seen;
	if (done || !tune_row(61) || !tune_row(65)) return;
	if (++seen < 2) return; /* not while the game is still reading the file */
	if (g_weight && tune_weight(61, 300) && tune_weight(65, 400)) plog("car weights: sedans and police car set");
	done = g_tableReady = 1;
}

/* ---------------------------------------------------------------- horn
 * Cars in Bully have a horn only for the people who drive them: the game honks with the car's own function
 * (entry 55 of its table; the same one its drivers use), which picks the horn of the model. Pressing L3 or H
 * in a car does the same for Jimmy. It runs inside the game's own pad reading, so on the game's thread. */
#define BULLY_PLAYER 0x00C1AEA8u   /* the player's ped */
#define PED_CAR 0x1554u            /* the vehicle a ped sits in */
#define CAR_TABLE 0x00905D04u      /* cars (not bikes, boats or the go-kart's own kind) */
static int horn_readable(const void *p, SIZE_T n)
{
	MEMORY_BASIC_INFORMATION mbi;
	if (!p || !VirtualQuery(p, &mbi, sizeof mbi) || mbi.State != MEM_COMMIT) return 0;
	if (mbi.Protect & (PAGE_NOACCESS | PAGE_GUARD)) return 0;
	return (const BYTE *)p + n <= (const BYTE *)mbi.BaseAddress + mbi.RegionSize;
}
static int horn_held(void)
{
	static DWORD pid;
	HWND fg;
	DWORD wpid = 0;
	if (g_padButtons & XINPUT_GAMEPAD_LEFT_THUMB) return 1;
	if (!(GetAsyncKeyState('H') & 0x8000)) return 0;
	if (!pid) pid = GetCurrentProcessId();
	fg = GetForegroundWindow();
	if (fg) GetWindowThreadProcessId(fg, &wpid);
	return wpid == pid;
}
/* Entry 12 of the cars' table is their update, once a frame for every car; it now passes by horn_frame first. */
#define CAR_UPDATE 12
static DWORD horn_orig;
static void __cdecl horn_frame(BYTE *car)
{
	static DWORD next;
	static int was, logged;
	BYTE *ped;
	if (!g_horn) return;
	ped = *(BYTE **)BULLY_PLAYER;
	if (!ped || *(BYTE **)(ped + PED_CAR) != car) return;
	if (!horn_held()) { was = 0; return; }
	if (was && (LONG)(GetTickCount() - next) < 0) return;
	was = 1;
	next = GetTickCount() + 550; /* held: once more each time the last one is about done */
	((void (__fastcall *)(void *, void *))((DWORD *)CAR_TABLE)[55])(car, 0);
	if (logged < 3) { logged++; plog("horn: honked"); }
}
static __declspec(naked) void horn_update(void)
{
	__asm {
		pushfd
		pushad
		push ecx
		call horn_frame
		add esp, 4
		popad
		popfd
		jmp dword ptr [horn_orig]
	}
}
/* only where the table is exactly the one this build has */
static void horn_install(void)
{
	DWORD *t = (DWORD *)CAR_TABLE, old;
	if (!horn_readable(t, 60 * 4) || t[55] != 0x004A9D60u || t[CAR_UPDATE] != 0x004AE430u) { plog("horn: car table differs - no horn"); return; }
	horn_orig = t[CAR_UPDATE];
	if (!VirtualProtect(&t[CAR_UPDATE], 4, PAGE_READWRITE, &old)) return;
	t[CAR_UPDATE] = (DWORD)horn_update;
	VirtualProtect(&t[CAR_UPDATE], 4, old, &old);
	plog("horn: ready (L3 or H in a car)");
}

/* ---------------------------------------------------------------- settings file */
static void settings_poll(void)
{
	static FILETIME last;
	static int haveLast;
	static char path[MAX_PATH];
	WIN32_FILE_ATTRIBUTE_DATA fa;
	int i;
	if (!path[0]) {
		char *sl;
		GetModuleFileNameA(g_self, path, MAX_PATH);
		sl = strrchr(path, '\\');
		if (!sl) return;
		lstrcpyA(sl, "\\_derpy_script_loader\\scripts\\BullyModern\\pad_settings.ini");
	}
	if (!GetFileAttributesExA(path, GetFileExInfoStandard, &fa)) return;
	if (haveLast && CompareFileTime(&fa.ftLastWriteTime, &last) == 0) return;
	last = fa.ftLastWriteTime;
	haveLast = 1;
	tune_read(path);
	InterlockedExchange(&g_cfgVib, GetPrivateProfileIntA("pad", "vibration", 100, path));
	InterlockedExchange(&g_cfgR, GetPrivateProfileIntA("pad", "light_r", 0, path) & 255);
	InterlockedExchange(&g_cfgG, GetPrivateProfileIntA("pad", "light_g", 40, path) & 255);
	InterlockedExchange(&g_cfgB, GetPrivateProfileIntA("pad", "light_b", 255, path) & 255);
	InterlockedExchange(&g_cfgBright, GetPrivateProfileIntA("pad", "brightness", 100, path));
	InterlockedExchange(&g_cfgSwapSticks, GetPrivateProfileIntA("pad", "swap_sticks", 0, path) ? 1 : 0);
	InterlockedExchange(&g_cfgSwapAB, GetPrivateProfileIntA("pad", "swap_cross_circle", 0, path) ? 1 : 0);
	if (g_cfgVib < 0) g_cfgVib = 0; else if (g_cfgVib > 100) g_cfgVib = 100;
	if (g_cfgBright < 0) g_cfgBright = 0; else if (g_cfgBright > 100) g_cfgBright = 100;
	plog("controller settings: vibration %ld%%, light bar %ld,%ld,%ld at %ld%%, swap sticks %ld, swap cross/circle %ld",
		g_cfgVib, g_cfgR, g_cfgG, g_cfgB, g_cfgBright, g_cfgSwapSticks, g_cfgSwapAB);
	for (i = 0; i < MAX_PADS; i++) {
		if (g_pads[i].active) {
			EnterCriticalSection(&g_pads[i].cs);
			g_pads[i].rumbleL = (BYTE)(g_pads[i].rumbleL * g_cfgVib / 100);
			g_pads[i].rumbleR = (BYTE)(g_pads[i].rumbleR * g_cfgVib / 100);
			send_output(&g_pads[i]);
			LeaveCriticalSection(&g_pads[i].cs);
		}
	}
}

/* ---------------------------------------------------------------- Bully: diagnostics
 * Counts how often the game's per-frame controller loop (0x738610) and the per-controller update
 * (0x50CD30) run, and which controller records the update sees, so the log shows where input stops. */
static volatile LONG g_dLoop, g_dUpd, g_dUpdRec[4], g_dUpdXi;
static void *g_retLoop = (void *)0x00738616u, *g_retUpd = (void *)0x0050CD37u;
static void __stdcall diag_upd(BYTE *rec)
{
	DWORD i = (DWORD)(rec - (BYTE *)0x020CECF0u) / 0x914u;
	InterlockedIncrement(&g_dUpd);
	if (i < 4) InterlockedIncrement(&g_dUpdRec[i]);
	if (*rec) InterlockedIncrement(&g_dUpdXi);
}
static __declspec(naked) void hook_loop(void)
{
	__asm {
		lock inc dword ptr [g_dLoop]
		push esi
		mov esi, 0x020CECF0
		jmp dword ptr [g_retLoop]
	}
}
static __declspec(naked) void hook_upd(void)
{
	__asm {
		pushad
		push ecx
		call diag_upd
		popad
		sub esp, 0x24
		push ebx
		push ebp
		mov ebp, ecx
		jmp dword ptr [g_retUpd]
	}
}
static int patch_jmp(DWORD at, const BYTE *orig, int len, void *to)
{
	BYTE *p = (BYTE *)at;
	DWORD old;
	LONG rel;
	int i;
	if (memcmp(p, orig, len) != 0) return 0;
	if (!VirtualProtect(p, len, PAGE_EXECUTE_READWRITE, &old)) return 0;
	rel = (LONG)((BYTE *)to - (p + 5));
	p[0] = 0xE9;
	memcpy(p + 1, &rel, 4);
	for (i = 5; i < len; i++) p[i] = 0x90;
	VirtualProtect(p, len, old, &old);
	FlushInstructionCache(GetCurrentProcess(), p, len);
	return 1;
}
static void bully_diag_install(void)
{
	static const BYTE oLoop[] = { 0x56, 0xBE, 0xF0, 0xEC, 0x0C, 0x02 };
	static const BYTE oUpd[] = { 0x83, 0xEC, 0x24, 0x53, 0x55, 0x8B, 0xE9 };
	int a = patch_jmp(0x00738610u, oLoop, sizeof oLoop, hook_loop);
	int b = patch_jmp(0x0050CD30u, oUpd, sizeof oUpd, hook_upd);
	plog("diagnostics: loop counter %s, update counter %s", a ? "on" : "unavailable", b ? "on" : "unavailable");
}
static void bully_diag_report(void)
{
	static DWORD last;
	static LONG lastLoop, lastUpd, lastCalls;
	static int reports;
	DWORD now = GetTickCount();
	if (now - last < 5000 || reports >= 40) return;
	last = now;
	reports++;
	plog("diag: per 5 s -> controller loop %ld, updates %ld (XInput-flagged %ld; rec0 %ld rec1 %ld), XInputGetState %ld | active controller %ld, rec1 flag %u slot %ld",
		g_dLoop - lastLoop, g_dUpd - lastUpd, g_dUpdXi, g_dUpdRec[0], g_dUpdRec[1], g_calls - lastCalls,
		*(volatile LONG *)0x020CECE8u, *(volatile BYTE *)(0x020CECF0u + 0x914u), *(volatile LONG *)(0x020CECF0u + 0x914u + 0x13Cu));
	lastLoop = g_dLoop; lastUpd = g_dUpd; lastCalls = g_calls;
}

/* ---------------------------------------------------------------- Bully: hot-plug
 * Bully only enumerates controllers once, at startup. If a PS pad connects later we run the same
 * registration the game would have done: enumerate game controllers through the game's own
 * IDirectInput8 object and hand each Sony pad to the game's enumeration callback (0x7383D0). Our
 * IsXInputDevice replacement then makes it an XInput controller record and the game starts polling it. */
#define BULLY_DI_OWNER     0x00A45A30u   /* object holding IDirectInput8* at +0x24 */
#define BULLY_ENUM_CB      0x007383D0u   /* BOOL __stdcall cb(const DIDEVICEINSTANCE *, void *) */
#define BULLY_REC1_FLAG    (0x020CECF0u + 0x914u)
#define BULLY_XI_COUNT     0x020D1140u
static const BYTE BULLY_CB_SIG[] = { 0x56, 0x8B, 0x35, 0x40, 0x11, 0x0D, 0x02, 0x83, 0xC6, 0x01, 0x83, 0xFE, 0x04 };
typedef BOOL (__stdcall *GameEnumCb)(const void *, void *);
typedef HRESULT (__stdcall *EnumDevicesFn)(void *self, DWORD type, BOOL (__stdcall *cb)(const void *, void *), void *ref, DWORD flags);
static int g_hotplugged;

static BOOL __stdcall hotplug_enum_cb(const void *ddi, void *ref)
{
	const GUID *prod = (const GUID *)((const BYTE *)ddi + 0x14);
	(void)ref;
	if (pad_type_for(LOWORD(prod->Data1), HIWORD(prod->Data1))) {
		plog("hot-plug: registering PS controller %04X:%04X with the game", LOWORD(prod->Data1), HIWORD(prod->Data1));
		((GameEnumCb)BULLY_ENUM_CB)(ddi, NULL);
		g_hotplugged = 1;
	}
	return TRUE; /* DIENUM_CONTINUE */
}

static int sony_pads_connected(void)
{
	int i, n = 0;
	for (i = 0; i < MAX_PADS; i++) if (g_pads[i].active) n++;
	return n;
}

static void bully_hotplug_loop(void)
{
	DWORD diSeen = 0;
	int attempts = 0;
	if (memcmp((const void *)BULLY_ENUM_CB, BULLY_CB_SIG, sizeof BULLY_CB_SIG) != 0) {
		plog("hot-plug: game callback not recognised - hot-plug disabled");
		return;
	}
	while (g_running || !g_started) {
		void *di = *(void * volatile *)(BULLY_DI_OWNER + 0x24);
		{ static DWORD lg; if (GetTickCount() - lg > 1000) { lg = GetTickCount(); bully_iat_guard(); settings_poll(); tune_weights(); fixes_apply(); } }
		if (!di) { diSeen = 0; Sleep(250); continue; }
		if (!diSeen) diSeen = GetTickCount();
		/* give the game's own startup enumeration time to finish first */
		if (GetTickCount() - diSeen > 3000 && attempts < 20 &&
			*(volatile BYTE *)BULLY_REC1_FLAG == 0 && *(volatile LONG *)BULLY_XI_COUNT == 0 &&
			sony_pads_connected() > 0) {
			void **vtbl = *(void ***)di;
			attempts++;
			g_hotplugged = 0;
			((EnumDevicesFn)vtbl[4])(di, 4 /* DI8DEVCLASS_GAMECTRL */, hotplug_enum_cb, NULL, 1 /* DIEDFL_ATTACHEDONLY */);
			plog("hot-plug: %s (controller record %s)", g_hotplugged ? "done" : "PS pad not visible to DirectInput yet",
				*(volatile BYTE *)BULLY_REC1_FLAG ? "ready" : "not set up");
			Sleep(g_hotplugged ? 1000 : 2000);
			continue;
		}
		Sleep(500);
	}
}

static DWORD WINAPI starter_thread(LPVOID arg)
{
	(void)arg;
	ensure_started(); /* start reading PS pads right away, well before the game asks */
	return 0;
}

static DWORD WINAPI bully_xinput_thread(LPVOID arg)
{
	int tries = 0;
	char exe[MAX_PATH], *name;
	HANDLE st;
	(void)arg;
	st = CreateThread(NULL, 0, starter_thread, NULL, 0, NULL);
	if (st) CloseHandle(st);
	GetModuleFileNameA(NULL, exe, MAX_PATH);
	name = strrchr(exe, '\\');
	if (_stricmp(name ? name + 1 : exe, "Bully.exe") != 0) return 0;
	for (;;) {
		if (bully_sig_ok()) {
			BYTE *p = (BYTE *)BULLY_ISXI_ADDR;
			DWORD old;
			if (VirtualProtect(p, 5, PAGE_EXECUTE_READWRITE, &old)) {
				LONG rel = (LONG)((BYTE *)bully_is_xinput_device - (p + 5));
				p[0] = 0xE9;
				memcpy(p + 1, &rel, 4);
				VirtualProtect(p, 5, old, &old);
				FlushInstructionCache(GetCurrentProcess(), p, 5);
				plog("Bully build recognised - PS controllers will be treated as XInput pads (after %d ms)", tries);
				horn_install();
				bully_hotplug_loop();
			} else {
				plog("Bully build recognised but the patch could not be applied (error %lu)", GetLastError());
			}
			return 0;
		}
		if (++tries > 120000) { /* ~2 minutes */
			plog("Bully build not recognised - leaving the game alone");
			return 0;
		}
		Sleep(1);
	}
}

/* ---------------------------------------------------------------- button icon style
 * Bully loads its button-prompt textures once at startup, so the PlayStation/Xbox choice from the menu
 * (pad_settings.ini, icons=ps|xbox) is applied here, before the game reads them: the matching copies
 * (TXD\HUDElems.nft.ps/.xbox, Graphics\UISkinFull.dds.ps/.xbox) are put in place. The files themselves are
 * compared on every start: a texture pack copied over the game puts its own icons back. */
static int same_file(const WCHAR *a, const WCHAR *b)
{
	static char x[65536], y[65536];
	FILE *f = _wfopen(a, L"rb"), *g = _wfopen(b, L"rb");
	int same = f && g;
	while (same) {
		size_t n = fread(x, 1, sizeof x, f), m = fread(y, 1, sizeof y, g);
		if (n != m || memcmp(x, y, n)) same = 0;
		if (!n || !m) break;
	}
	if (f) fclose(f);
	if (g) fclose(g);
	return same;
}
static void apply_icon_style(void)
{
	WCHAR dir[MAX_PATH], ini[MAX_PATH], marker[MAX_PATH], want[16];
	WCHAR *sl;
	static const WCHAR *files[2] = { L"\\TXD\\HUDElems.nft", L"\\Graphics\\UISkinFull.dds" };
	int i, ok = 1, changed = 0;
	FILE *f;
	GetModuleFileNameW(g_self, dir, MAX_PATH);
	sl = wcsrchr(dir, L'\\');
	if (!sl) return;
	*sl = 0;
	wsprintfW(ini, L"%s\\_derpy_script_loader\\scripts\\BullyModern\\pad_settings.ini", dir);
	GetPrivateProfileStringW(L"pad", L"icons", L"ps", want, 16, ini);
	if (lstrcmpiW(want, L"xbox") != 0) lstrcpyW(want, L"ps");
	wsprintfW(marker, L"%s\\button_icons.current", dir);
	for (i = 0; i < 2; i++) {
		WCHAR src[MAX_PATH], dst[MAX_PATH];
		wsprintfW(dst, L"%s%s", dir, files[i]);
		wsprintfW(src, L"%s%s.%s", dir, files[i], want);
		if (GetFileAttributesW(src) == INVALID_FILE_ATTRIBUTES) { ok = 0; continue; }
		if (same_file(src, dst)) continue;
		SetFileAttributesW(dst, FILE_ATTRIBUTE_NORMAL);
		if (CopyFileW(src, dst, FALSE)) changed = 1; else ok = 0;
	}
	if (ok && !changed) return;
	if (ok) {
		f = _wfopen(marker, L"w");
		if (f) { fputws(want, f); fclose(f); }
		plog("button icons switched to %ls", lstrcmpiW(want, L"xbox") == 0 ? L"Xbox" : L"PlayStation");
	} else {
		plog("button icons: could not switch to %ls (icon files missing - reinstall BullyModern)", want);
	}
}

BOOL WINAPI DllMain(HINSTANCE inst, DWORD reason, LPVOID reserved)
{
	(void)reserved;
	if (reason == DLL_PROCESS_ATTACH) {
		g_self = inst;
		{
			WCHAR lp[MAX_PATH], exe[MAX_PATH], *sl;
			GetModuleFileNameW(inst, lp, MAX_PATH); /* log next to this DLL (the game folder) */
			sl = wcsrchr(lp, L'\\');
			if (sl) { lstrcpyW(sl, L"\\xinput_ps.log"); g_log = _wfopen(lp, L"w"); }
			GetModuleFileNameW(NULL, exe, MAX_PATH);
			plog("xinput_ps loaded into %ls", exe);
			{
				WCHAR *n = wcsrchr(exe, L'\\');
				if (_wcsicmp(n ? n + 1 : exe, L"Bully.exe") == 0) apply_icon_style();
			}
		}
		DisableThreadLibraryCalls(inst);
		{
			HANDLE t = CreateThread(NULL, 0, bully_xinput_thread, NULL, 0, NULL);
			if (t) CloseHandle(t);
		} /* real work starts on the first XInput call, outside the loader lock */
	} else if (reason == DLL_PROCESS_DETACH && reserved == NULL) {
		g_running = 0;
		if (g_scanEvent) SetEvent(g_scanEvent);
	}
	return TRUE;
}
