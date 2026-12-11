"""Bully Modern Launcher - graphics, enhancement, controller and mod settings for Bully: Scholarship Edition.

Every option writes to the place the game (or mod) actually reads it from:
  * HKCU\\Software\\Rockstar Games\\Bully Scholarship Edition\\A0   resolution, AA, vsync, shadows, window flag
  * SilentPatchBully.ini                                              FPS limit
  * Bully.WidescreenFix.ini                                           field of view
  * dxvk.conf / d3d9.dll                                              Vulkan renderer, anisotropic filtering, FPS counter
  * ReShade.ini + BullyModern_ReShade.ini                             post-processing preset
  * _derpy_script_loader\\scripts\\BullyModern\\config.txt            display mode, controller, HUD and gameplay options
"""
from __future__ import annotations

import ctypes
import json
import os
import re
import sys
import tkinter as tk
import winreg
from pathlib import Path
from tkinter import messagebox, ttk

APP_NAME = "Bully Modern Launcher"
STEAM_APPID = "12200"
GAME_DIR = Path(__file__).resolve().parent
REG_PATH = r"Software\Rockstar Games\Bully Scholarship Edition\A0"
MOD_CFG = GAME_DIR / "_derpy_script_loader" / "scripts" / "BullyModern" / "config.txt"
SILENTPATCH_INI = GAME_DIR / "SilentPatchBully.ini"
WSFIX_INI = GAME_DIR / "Bully.WidescreenFix.ini"
DXVK_DLL = GAME_DIR / "d3d9.dll"
DXVK_OFF = GAME_DIR / "d3d9.dll.disabled"
PS_DLL = GAME_DIR / "xinput1_3.dll"
PS_OFF = GAME_DIR / "xinput1_3.dll.disabled"
DXVK_CONF = GAME_DIR / "dxvk.conf"
RESHADE_INI = GAME_DIR / "ReShade.ini"
RESHADE_PRESET = GAME_DIR / "BullyModern_ReShade.ini"
RESHADE_OFF_PRESET = GAME_DIR / "BullyModern_ReShade_Off.ini"

DISPLAY_MODES = ["Fullscreen", "Windowed", "Borderless windowed"]
DISPLAY_TO_CFG = {"Fullscreen": "fullscreen", "Windowed": "windowed", "Borderless windowed": "borderless"}
AA_LEVELS = {"Off": 0, "2x MSAA": 2, "4x MSAA": 4, "8x MSAA": 8}
SHADOWS = {"Off": 0, "Low": 1, "Medium": 2, "High": 3}
FPS_LIMITS = {"30": 30, "60 (recommended)": 60, "120": 120, "144": 144, "165": 165, "Unlimited": 0}
AF_LEVELS = {"Off": 0, "2x": 2, "4x": 4, "8x": 8, "16x": 16}
FOV_FACTORS = ["0.9", "1.0", "1.1", "1.2", "1.3", "1.4", "1.5"]
CAM_SENS = ["0.5", "0.75", "1.0", "1.25", "1.5", "2.0"]
DEADZONES = {"0%": 0, "10%": 0.1, "20%": 0.2, "30%": 0.3}
MENU_BUTTONS = {"Hold D-pad Down": 3, "Hold D-pad Up": 2}
HOLD_TIMES = ["250", "500", "800"]
HUD_SIZES = {"70%": 0.7, "80%": 0.8, "90%": 0.9, "100%": 1.0, "120%": 1.2, "140%": 1.4}


# ------------------------------------------------------------------ small file helpers
def read_text(path: Path) -> str:
    try:
        return path.read_text(encoding="utf-8", errors="replace")
    except OSError:
        return ""


def ini_get(path: Path, key: str, default: str) -> str:
    m = re.search(rf"^[ \t]*{re.escape(key)}[ \t]*=[ \t]*([^\r\n;#]*)", read_text(path), re.M)
    return m.group(1).strip() if m else default


def ini_set(path: Path, key: str, value, section: str) -> None:
    text = read_text(path)
    line = f"{key}={value}"
    if re.search(rf"^[ \t]*{re.escape(key)}[ \t]*=", text, re.M):
        text = re.sub(rf"^[ \t]*{re.escape(key)}[ \t]*=[^\r\n]*", lambda _m: line, text, count=1, flags=re.M)
    elif f"[{section}]" in text:
        text = text.replace(f"[{section}]", f"[{section}]\n{line}", 1)
    else:
        text = text.rstrip() + f"\n[{section}]\n{line}\n"
    path.write_text(text, encoding="utf-8")


def conf_get(path: Path, key: str, default: str) -> str:
    """DXVK style 'key = value'."""
    m = re.search(rf"^[ \t]*{re.escape(key)}[ \t]*=[ \t]*([^\r\n#]*)", read_text(path), re.M)
    return m.group(1).strip().strip('"') if m else default


def conf_set(path: Path, key: str, value: str) -> None:
    text = read_text(path)
    line = f"{key} = {value}"
    if re.search(rf"^[ \t]*{re.escape(key)}[ \t]*=", text, re.M):
        text = re.sub(rf"^[ \t]*{re.escape(key)}[ \t]*=[^\r\n]*", lambda _m: line, text, count=1, flags=re.M)
    else:
        text = text.rstrip() + "\n" + line + "\n"
    path.write_text(text, encoding="utf-8")


def dsl_get(text: str, key: str, default: str) -> str:
    """derpy's script loader style 'key value   # comment'."""
    m = re.search(rf"^[ \t]*{re.escape(key)}[ \t]+([^\s#]+)", text, re.M)
    return m.group(1) if m else default


def dsl_set(text: str, key: str, value) -> str:
    if isinstance(value, bool):
        value = "true" if value else "false"
    if re.search(rf"^[ \t]*{re.escape(key)}[ \t]+", text, re.M):
        return re.sub(rf"^([ \t]*{re.escape(key)}[ \t]+)[^\s#]+", lambda m: m.group(1) + str(value), text, count=1, flags=re.M)
    marker = "[DSL SCRIPT COLLECTION CONFIG]"
    if marker in text:
        return text.replace(marker, f"{key} {value}\n\n{marker}", 1)
    return text.rstrip() + f"\n{key} {value}\n"


def reg_read() -> dict:
    values = {}
    try:
        with winreg.OpenKey(winreg.HKEY_CURRENT_USER, REG_PATH) as k:
            i = 0
            while True:
                try:
                    name, val, _ = winreg.EnumValue(k, i)
                except OSError:
                    break
                values[name] = val
                i += 1
    except OSError:
        pass
    return values


def reg_write(values: dict) -> None:
    with winreg.CreateKey(winreg.HKEY_CURRENT_USER, REG_PATH) as k:
        for name, val in values.items():
            winreg.SetValueEx(k, name, 0, winreg.REG_DWORD, int(val))


def screen_size():
    u = ctypes.windll.user32
    try:
        ctypes.windll.shcore.SetProcessDpiAwareness(2)
    except (AttributeError, OSError):
        pass
    return u.GetSystemMetrics(0), u.GetSystemMetrics(1)


def key_for(mapping: dict, value, fallback):
    for k, v in mapping.items():
        if v == value:
            return k
    return fallback


# ------------------------------------------------------------------ settings model
class Settings:
    def __init__(self):
        sw, sh = screen_size()
        self.native = f"{sw}x{sh}"
        resolutions = ["1280x720", "1600x900", "1920x1080", "2560x1080", "2560x1440", "3440x1440", "3840x2160"]
        if self.native not in resolutions:
            resolutions.append(self.native)
        self.resolutions = sorted(resolutions, key=lambda r: [int(x) for x in r.split("x")])

    def load(self) -> dict:
        reg = reg_read()
        cfg = read_text(MOD_CFG)
        preset = read_text(RESHADE_PRESET)
        techniques = re.search(r"^Techniques=([^\r\n]*)", preset, re.M)
        techniques = techniques.group(1) if techniques else ""
        fps = int(float(ini_get(SILENTPATCH_INI, "FPSLimit", "60")))
        af = int(float(conf_get(DXVK_CONF, "d3d9.samplerAnisotropy", "16")))
        cas = re.search(r"\[CAS\.fx\][^\[]*?Sharpening=([\d.]+)", preset, re.S)
        vib = re.search(r"\[Vibrance\.fx\][^\[]*?Vibrance=([\d.]+)", preset, re.S)
        mode = dsl_get(cfg, "display_mode", "fullscreen")
        return {
            "display_mode": key_for(DISPLAY_TO_CFG, mode, "Fullscreen"),
            "resolution": f"{reg.get('RESW', 1920)}x{reg.get('RESH', 1080)}",
            "aa": key_for(AA_LEVELS, reg.get("AA", 0), "Off"),
            "vsync": bool(reg.get("VS", 1)),
            "shadows": key_for(SHADOWS, reg.get("SHA", 3), "High"),
            "fps": key_for(FPS_LIMITS, fps, str(fps)),
            "fov_factor": ini_get(WSFIX_INI, "FOVFactor", "1.0"),
            "dxvk": DXVK_DLL.exists(),
            "ps_native": PS_DLL.exists(),
            "af": key_for(AF_LEVELS, af, "16x"),
            "fps_counter": conf_get(DXVK_CONF, "dxvk.hud", "0") not in ("0", ""),
            "reshade": "BullyModern_ReShade_Off" not in ini_get(RESHADE_INI, "PresetPath", ""),
            "smaa": "SMAA@" in techniques,
            "sharpen": float(cas.group(1)) if cas and "ContrastAdaptiveSharpen@" in techniques else 0.0,
            "vibrance": float(vib.group(1)) if vib and "Vibrance@" in techniques else 0.0,
            "cam_sens": dsl_get(cfg, "cam_sens", "1.0"),
            "invert_y": dsl_get(cfg, "invert_y", "false") == "true",
            "deadzone": key_for(DEADZONES, float(dsl_get(cfg, "deadzone", "0")), "0%"),
            "menu_button": key_for(MENU_BUTTONS, int(float(dsl_get(cfg, "menu_button", "3"))), "Hold D-pad Down"),
            "menu_hold_ms": dsl_get(cfg, "menu_hold_ms", "500"),
            "show_hud": dsl_get(cfg, "show_hud", "true") == "true",
            "hud_24h": dsl_get(cfg, "hud_24h", "false") == "true",
            "hud_scale": key_for(HUD_SIZES, float(dsl_get(cfg, "hud_scale", "0.9")), "90%"),
            "letterbox": dsl_get(cfg, "letterbox", "false") == "true",
            "health_regen": dsl_get(cfg, "health_regen", "true") == "true",
            "fast_heat_decay": dsl_get(cfg, "fast_heat_decay", "true") == "true",
            "no_forced_sleep": dsl_get(cfg, "no_forced_sleep", "false") == "true",
        }

    def save(self, s: dict) -> None:
        # --- registry (game's own graphics settings)
        w, h = (int(v) for v in s["resolution"].split("x"))
        reg_write({
            "RESW": w, "RESH": h,
            "AA": AA_LEVELS[s["aa"]],
            "VS": 1 if s["vsync"] else 0,
            "SHA": SHADOWS[s["shadows"]],
            "WIN": 0 if s["display_mode"] == "Fullscreen" else 1,
        })
        # --- SilentPatch / WidescreenFix
        ini_set(SILENTPATCH_INI, "FPSLimit", FPS_LIMITS[s["fps"]], "SilentPatch")
        ini_set(WSFIX_INI, "FOVFactor", s["fov_factor"], "MAIN")
        # --- PlayStation controller DLL
        if s["ps_native"] and PS_OFF.exists() and not PS_DLL.exists():
            PS_OFF.rename(PS_DLL)
        elif not s["ps_native"] and PS_DLL.exists():
            PS_DLL.replace(PS_OFF)
        # --- DXVK
        if s["dxvk"] and DXVK_OFF.exists() and not DXVK_DLL.exists():
            DXVK_OFF.rename(DXVK_DLL)
        elif not s["dxvk"] and DXVK_DLL.exists():
            DXVK_DLL.replace(DXVK_OFF)
        conf_set(DXVK_CONF, "d3d9.samplerAnisotropy", str(AF_LEVELS[s["af"]]))
        conf_set(DXVK_CONF, "dxvk.hud", "fps" if s["fps_counter"] else "0")
        # --- ReShade
        self._write_reshade(s)
        # --- mod config (read by the in-game script)
        cfg = read_text(MOD_CFG)
        updates = {
            "display_mode": DISPLAY_TO_CFG[s["display_mode"]],
            "cam_sens": s["cam_sens"],
            "invert_y": s["invert_y"],
            "deadzone": DEADZONES[s["deadzone"]],
            "menu_button": MENU_BUTTONS[s["menu_button"]],
            "menu_hold_ms": s["menu_hold_ms"],
            "show_hud": s["show_hud"],
            "hud_24h": s["hud_24h"],
            "hud_scale": HUD_SIZES[s["hud_scale"]],
            "letterbox": s["letterbox"],
            "health_regen": s["health_regen"],
            "fast_heat_decay": s["fast_heat_decay"],
            "no_forced_sleep": s["no_forced_sleep"],
            "launcher_rev": int(float(dsl_get(cfg, "launcher_rev", "0"))) + 1,
        }
        for k, v in updates.items():
            cfg = dsl_set(cfg, k, v)
        MOD_CFG.write_text(cfg, encoding="utf-8")

    def _write_reshade(self, s: dict) -> None:
        techs = []
        if s["smaa"]:
            techs.append("SMAA@SMAA.fx")
        if s["vibrance"] > 0:
            techs.append("Vibrance@Vibrance.fx")
        if s["sharpen"] > 0:
            techs.append("ContrastAdaptiveSharpen@CAS.fx")
        joined = ",".join(techs)
        RESHADE_PRESET.write_text(
            f"Techniques={joined}\nTechniqueSorting={joined}\n\n"
            f"[CAS.fx]\nContrast=0.000000\nSharpening={s['sharpen']:.6f}\n\n"
            f"[Vibrance.fx]\nVibrance={s['vibrance']:.6f}\n",
            encoding="utf-8",
        )
        RESHADE_OFF_PRESET.write_text("Techniques=\nTechniqueSorting=\n", encoding="utf-8")
        target = RESHADE_PRESET if s["reshade"] else RESHADE_OFF_PRESET
        ini_set(RESHADE_INI, "PresetPath", ".\\" + target.name, "GENERAL")


# ------------------------------------------------------------------ UI
BG, PANEL, FG, MUTED, ACCENT = "#111318", "#1b1e25", "#edf0f6", "#a7afbf", "#2f7de1"


class Launcher(tk.Tk):
    def __init__(self):
        super().__init__()
        self.title(APP_NAME)
        self.geometry("820x700")
        self.minsize(760, 640)
        self.configure(bg=BG)
        self.model = Settings()
        self.vars: dict[str, tk.Variable] = {}
        self._style()
        self._build()
        self._load()

    # ---------- style
    def _style(self):
        st = ttk.Style(self)
        try:
            st.theme_use("clam")
        except tk.TclError:
            pass
        st.configure(".", font=("Segoe UI", 10), background=BG, foreground=FG)
        st.configure("TFrame", background=BG)
        st.configure("Panel.TFrame", background=PANEL)
        st.configure("TLabel", background=PANEL, foreground=FG)
        st.configure("Muted.TLabel", background=PANEL, foreground=MUTED)
        st.configure("Bg.TLabel", background=BG, foreground=MUTED)
        st.configure("Header.TLabel", font=("Segoe UI Semibold", 22), background=BG, foreground="#ffffff")
        st.configure("Section.TLabel", font=("Segoe UI Semibold", 11), background=PANEL, foreground="#ffffff")
        st.configure("TCheckbutton", background=PANEL, foreground=FG)
        st.map("TCheckbutton", background=[("active", PANEL)])
        st.configure("TNotebook", background=BG, borderwidth=0)
        st.configure("TNotebook.Tab", padding=(16, 8), background="#22262f", foreground=MUTED)
        st.map("TNotebook.Tab", background=[("selected", PANEL)], foreground=[("selected", "#ffffff")])
        st.configure("TButton", padding=(12, 8))
        st.configure("Accent.TButton", padding=(18, 10), font=("Segoe UI Semibold", 10), background=ACCENT, foreground="#ffffff")
        st.map("Accent.TButton", background=[("active", "#4b92ec")])

    # ---------- widgets
    def _var(self, name, kind=tk.StringVar):
        v = kind()
        self.vars[name] = v
        return v

    def _section(self, parent, title):
        ttk.Label(parent, text=title, style="Section.TLabel").pack(anchor="w", pady=(14, 4))
        grid = ttk.Frame(parent, style="Panel.TFrame")
        grid.pack(fill="x")
        grid.columnconfigure(1, weight=1)
        grid._row = 0
        return grid

    def _combo(self, grid, label, name, values, hint=""):
        r = grid._row
        ttk.Label(grid, text=label).grid(row=r, column=0, sticky="w", padx=(0, 14), pady=4)
        ttk.Combobox(grid, textvariable=self._var(name), values=list(values), state="readonly", width=24).grid(row=r, column=1, sticky="w", pady=4)
        if hint:
            ttk.Label(grid, text=hint, style="Muted.TLabel").grid(row=r, column=2, sticky="w", padx=(12, 0))
        grid._row += 1

    def _check(self, grid, label, name, hint=""):
        r = grid._row
        ttk.Checkbutton(grid, text=label, variable=self._var(name, tk.BooleanVar)).grid(row=r, column=0, columnspan=2, sticky="w", pady=3)
        if hint:
            ttk.Label(grid, text=hint, style="Muted.TLabel").grid(row=r, column=2, sticky="w", padx=(12, 0))
        grid._row += 1

    def _scale(self, grid, label, name, lo, hi, hint=""):
        r = grid._row
        ttk.Label(grid, text=label).grid(row=r, column=0, sticky="w", padx=(0, 14), pady=4)
        var = self._var(name, tk.DoubleVar)
        row = ttk.Frame(grid, style="Panel.TFrame")
        row.grid(row=r, column=1, sticky="w")
        readout = ttk.Label(row, width=5)
        ttk.Scale(row, from_=lo, to=hi, variable=var, length=180,
                  command=lambda _=None: readout.configure(text=f"{var.get():.2f}")).pack(side="left")
        readout.pack(side="left", padx=(8, 0))
        var.trace_add("write", lambda *_: readout.configure(text=f"{var.get():.2f}"))
        if hint:
            ttk.Label(grid, text=hint, style="Muted.TLabel").grid(row=r, column=2, sticky="w", padx=(12, 0))
        grid._row += 1

    def _tab(self, nb, title):
        outer = ttk.Frame(nb, style="Panel.TFrame", padding=(20, 6, 20, 16))
        nb.add(outer, text=title)
        return outer

    def _build(self):
        root = ttk.Frame(self, padding=(22, 18, 22, 14))
        root.pack(fill="both", expand=True)
        ttk.Label(root, text="BULLY", style="Header.TLabel").pack(anchor="w")
        ttk.Label(root, text="MODERN LAUNCHER  •  Scholarship Edition", style="Bg.TLabel").pack(anchor="w", pady=(0, 10))

        nb = ttk.Notebook(root)
        nb.pack(fill="both", expand=True)

        # GRAPHICS
        t = self._tab(nb, "Graphics")
        g = self._section(t, "DISPLAY")
        self._combo(g, "Display mode", "display_mode", DISPLAY_MODES)
        self._combo(g, "Resolution", "resolution", self.model.resolutions, f"native: {self.model.native}")
        self._check(g, "Vertical sync", "vsync", "prevents tearing")
        self._combo(g, "Frame rate limit", "fps", FPS_LIMITS, "above 60 can break some physics / minigames")
        g = self._section(t, "QUALITY")
        self._combo(g, "Anti-aliasing", "aa", AA_LEVELS)
        self._combo(g, "Shadow quality", "shadows", SHADOWS)
        self._combo(g, "Field of view", "fov_factor", FOV_FACTORS, "1.0 = original (WidescreenFix)")

        # ENHANCEMENTS
        t = self._tab(nb, "Enhancements")
        g = self._section(t, "RENDERER")
        self._check(g, "DXVK Vulkan renderer", "dxvk", "smoother frame pacing on modern GPUs")
        self._combo(g, "Anisotropic filtering", "af", AF_LEVELS, "sharper textures at angles (needs DXVK)")
        self._check(g, "Show FPS counter", "fps_counter", "DXVK overlay, top-left")
        g = self._section(t, "RESHADE POST-PROCESSING  (needs DXVK  •  Home key opens the ReShade menu in game)")
        self._check(g, "Enable ReShade", "reshade")
        self._check(g, "SMAA anti-aliasing", "smaa", "cleaner edges than the game's MSAA")
        self._scale(g, "Sharpening (AMD CAS)", "sharpen", 0.0, 1.0, "0 = off")
        self._scale(g, "Vibrance", "vibrance", 0.0, 0.5, "0 = off")

        # CONTROLLER
        t = self._tab(nb, "Controller")
        g = self._section(t, "CAMERA  (Bully Modern mod • experimental)")
        self._combo(g, "Camera sensitivity", "cam_sens", CAM_SENS, "1.0 = original")
        self._check(g, "Invert camera Y axis", "invert_y")
        self._combo(g, "Left stick deadzone", "deadzone", DEADZONES, "raise if your character drifts")
        g = self._section(t, "PHONE MENU")
        self._combo(g, "Open menu with", "menu_button", MENU_BUTTONS, "keyboard: F7")
        self._combo(g, "Hold time (ms)", "menu_hold_ms", HOLD_TIMES)
        g = self._section(t, "PLAYSTATION CONTROLLERS")
        self._check(g, "Native DualShock 4 / DualSense support", "ps_native", "USB or Bluetooth, detected the moment it connects")
        ttk.Label(g, wraplength=700, justify="left", text=(
            "Xbox controllers always work. With native support on, PS4/PS5 pads work even without Steam Input "
            "(rumble + blue light bar included). If Steam Input is on, Steam provides the pad instead - either way works.")).grid(row=g._row, column=0, columnspan=3, sticky="w")
        ttk.Button(g, text="Open Steam controller layout", command=lambda: os.startfile(f"steam://controllerconfig/{STEAM_APPID}")).grid(row=g._row + 1, column=0, sticky="w", pady=(8, 0))

        # MOD
        t = self._tab(nb, "Mod / HUD")
        g = self._section(t, "HUD")
        self._check(g, "Modern HUD (clock + money)", "show_hud")
        self._check(g, "24-hour clock", "hud_24h")
        self._combo(g, "HUD size", "hud_scale", HUD_SIZES)
        self._check(g, "Cinematic letterbox", "letterbox")
        g = self._section(t, "GAMEPLAY")
        self._check(g, "Health regeneration out of combat", "health_regen")
        self._check(g, "Faster trouble-meter cooldown", "fast_heat_decay")
        self._check(g, "No forced 2AM pass-out", "no_forced_sleep")
        ttk.Label(t, style="Muted.TLabel", wraplength=700, justify="left", text=(
            "These options are read by the Bully Modern script. You can also change them in game from the phone menu; "
            "saving here overrides the in-game changes.")).pack(anchor="w", pady=(14, 0))

        # bottom bar
        bar = ttk.Frame(root)
        bar.pack(fill="x", pady=(12, 0))
        ttk.Button(bar, text="Open game folder", command=lambda: os.startfile(str(GAME_DIR))).pack(side="left")
        ttk.Button(bar, text="Reload", command=self._load).pack(side="left", padx=(6, 0))
        ttk.Button(bar, text="Save & Launch", style="Accent.TButton", command=self._launch).pack(side="right")
        ttk.Button(bar, text="Save", command=self._save).pack(side="right", padx=(0, 6))
        self.status = tk.StringVar(value="")
        ttk.Label(root, textvariable=self.status, style="Bg.TLabel").pack(anchor="w", pady=(8, 0))

    # ---------- actions
    def _load(self):
        try:
            data = self.model.load()
        except Exception as exc:  # noqa: BLE001 - surface any parse problem to the user
            messagebox.showerror(APP_NAME, f"Couldn't read current settings:\n{exc}")
            return
        for k, v in data.items():
            if k in self.vars:
                self.vars[k].set(v)
        self.status.set("Loaded current settings.")

    def _collect(self) -> dict:
        return {k: v.get() for k, v in self.vars.items()}

    def _save(self) -> bool:
        s = self._collect()
        if s["reshade"] and not s["dxvk"]:
            if not messagebox.askyesno(APP_NAME, "ReShade is set up to run through DXVK. With DXVK off it won't apply.\n\nSave anyway?"):
                return False
        if self._game_running():
            messagebox.showwarning(APP_NAME, "Close Bully first - settings are read when the game starts.")
            return False
        try:
            self.model.save(s)
        except PermissionError as exc:
            messagebox.showerror(APP_NAME, f"Permission denied writing:\n{exc.filename}\n\nTry running the launcher as administrator.")
            return False
        except Exception as exc:  # noqa: BLE001
            messagebox.showerror(APP_NAME, f"Couldn't save settings:\n{exc}")
            return False
        self.status.set("Settings saved.")
        return True

    def _launch(self):
        if not self._save():
            return
        try:
            os.startfile(f"steam://rungameid/{STEAM_APPID}")
            self.status.set("Settings saved - launching through Steam…")
        except OSError:
            # Steam unavailable: start the exe directly (ShellExecute handles the run-as-admin prompt)
            ctypes.windll.shell32.ShellExecuteW(None, "open", str(GAME_DIR / "Bully.exe"), None, str(GAME_DIR), 1)
            self.status.set("Settings saved - launching Bully.exe…")

    @staticmethod
    def _game_running() -> bool:
        out = os.popen('tasklist /FI "IMAGENAME eq Bully.exe" /NH').read()
        return "Bully.exe" in out


if __name__ == "__main__":
    if "--print" in sys.argv:  # headless check: show what the launcher reads
        print(json.dumps(Settings().load(), indent=2))
    else:
        Launcher().mainloop()
