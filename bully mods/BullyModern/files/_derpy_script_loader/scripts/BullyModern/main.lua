-- BULLY MODERN - modern quality-of-life overhaul for Bully: Scholarship Edition
-- requires derpy's script loader 7 (Lua 5.0: no '#' or '%' operators, varargs via 'arg')

RequireLoaderVersion(7)
LoadScript("window.lua")

-- ============================================================ settings
gConfig = GetScriptConfig()

local function cfgBool(key, def)
	if GetConfigValue(gConfig, key) == nil then return def end
	return GetConfigBoolean(gConfig, key)
end
local function cfgNum(key, def)
	return GetConfigNumber(gConfig, key, def)
end
local function cfgStr(key, def)
	return GetConfigValue(gConfig, key) or def
end

-- defaults (config.txt), overridden by whatever the player changed in the menu (stored in the save)
DEFAULTS = {
	show_hud = cfgBool("show_hud", true),
	hud_x = cfgNum("hud_x", 0.93),
	hud_y = cfgNum("hud_y", 0.02),
	hud_scale = cfgNum("hud_scale", 0.9),
	hud_24h = cfgBool("hud_24h", false),
	health_regen = cfgBool("health_regen", true),
	regen_delay = cfgNum("regen_delay", 8000),
	regen_interval = cfgNum("regen_interval", 400),
	regen_cap = cfgNum("regen_cap", 1.0),
	fast_heat_decay = cfgBool("fast_heat_decay", true),
	heat_decay_amount = cfgNum("heat_decay_amount", 5),
	heat_decay_interval = cfgNum("heat_decay_interval", 3000),
	heat_decay_delay = cfgNum("heat_decay_delay", 10000),
	no_forced_sleep = cfgBool("no_forced_sleep", false),
	menu_key = cfgStr("menu_key", "F7"),
	menu_hold_ms = cfgNum("menu_hold_ms", 500),
	menu_button = cfgNum("menu_button", 3), -- 3 = D-pad down, 2 = D-pad up
	max_pins = cfgNum("max_pins", 8),
	-- cheats
	super_jump = cfgBool("super_jump", false),
	super_jump_ms = cfgNum("super_jump_ms", 550),   -- how long gravity is switched off after take-off
	one_hit_ko = cfgBool("one_hit_ko", false),
	never_wanted = cfgBool("never_wanted", false),
	god_mode = cfgBool("god_mode", false),
	infinite_ammo = cfgBool("infinite_ammo", false),
	-- graphics
	fov = cfgNum("fov", 0),             -- 0 = game default
	letterbox = cfgBool("letterbox", false),
	-- controller
	cam_sens = cfgNum("cam_sens", 1.0),
	invert_y = cfgBool("invert_y", false),
	deadzone = cfgNum("deadzone", 0),
	pad_vibration = cfgNum("pad_vibration", 100),
	pad_light = cfgStr("pad_light", "Blue"),
	pad_brightness = cfgNum("pad_brightness", 100),
	pad_swap_sticks = cfgBool("pad_swap_sticks", false),
	pad_swap_confirm = cfgBool("pad_swap_confirm", false),
	button_icons = cfgStr("button_icons", "PlayStation"),
	-- first person
	first_person = false,
	fp_fov = cfgNum("fp_fov", 85),
	fp_hide_body = cfgBool("fp_hide_body", false),
	fp_key = cfgStr("fp_key", "V"),
}
LAUNCHER_REV = cfgNum("launcher_rev", 0)

S = {}  -- active settings
gSave = nil

local function applyDefaults()
	for k, v in pairs(DEFAULTS) do
		S[k] = v
	end
end
local function loadSettings()
	applyDefaults()
	if gSave and gSave.launcher_rev ~= LAUNCHER_REV then
		-- the launcher saved newer settings: they win over old in-game menu changes
		gSave.settings = {}
		gSave.launcher_rev = LAUNCHER_REV
	end
	if gSave and type(gSave.settings) == "table" then
		for k, v in pairs(gSave.settings) do
			if DEFAULTS[k] ~= nil and type(v) == type(DEFAULTS[k]) then
				S[k] = v
			end
		end
	end
end
local function storeSetting(k, v)
	S[k] = v
	if gSave then
		gSave.settings = gSave.settings or {}
		gSave.settings[k] = v
	end
end

-- ============================================================ helpers
local function try(f, ...)
	if type(f) ~= "function" then return false end
	return pcall(f, unpack(arg))
end
local function clamp(v, lo, hi)
	if v < lo then return lo elseif v > hi then return hi end
	return v
end
local function cycle(list, current, dir)
	local n = table.getn(list)
	local idx = 1
	for i = 1, n do
		if list[i] == current then idx = i end
	end
	idx = idx + (dir or 1)
	if idx > n then idx = 1 elseif idx < 1 then idx = n end
	return list[idx]
end
local function onOff(b)
	if b then return "On" end
	return "Off"
end
local function notify(text)
	gToast = {text = text, t = GetTimer()}
end
local function inFreeRoam()
	if not SystemIsReady() or AreaIsLoading() then return false end
	if MissionActive() then return false end
	local ok, mg = try(MinigameIsActive)
	if ok and mg then return false end
	ok, mg = try(GetCutsceneRunning)
	if ok and mg and mg ~= 0 then return false end
	if IsGamePaused() then return false end
	return true
end
local function canTeleport()
	return inFreeRoam() and not PlayerIsInAnyVehicle()
end

-- ============================================================ curfew
RegisterLocalEventHandler("PlayerSleepCheck", function()
	if S.no_forced_sleep then
		return true
	end
end)

-- ============================================================ drawing
local function text(str, x, y, scale, r, g, b, a)
	SetTextFont("Arial")
	SetTextBold()
	SetTextOutline()
	SetTextScale(scale or 1)
	SetTextPosition(x, y)
	SetTextColor(r or 255, g or 255, b or 255, a or 255)
	DrawText(str)
end

local function formatClock(h, m)
	if S.hud_24h then
		return string.format("%02d:%02d", h, m)
	end
	local suffix = "AM"
	if h >= 12 then suffix = "PM" end
	local h12 = math.mod(h, 12)
	if h12 == 0 then h12 = 12 end
	return string.format("%d:%02d %s", h12, m, suffix)
end

local function drawHud()
	if not S.show_hud or gMenuOpen or AreaIsLoading() then return end
	local h, m = ClockGet()
	local money = PlayerGetMoney() or 0
	local line = formatClock(h or 0, m or 0) .. "   $" .. string.format("%.2f", money / 100)
	local ok, p = try(ClockIsPaused)
	if ok and p then line = line .. "  ||" end
	text(line, S.hud_x, S.hud_y, S.hud_scale, 255, 255, 255, 220)
end

local function drawToast()
	if not gToast then return end
	local age = GetTimer() - gToast.t
	if age > 2500 then gToast = nil return end
	local a = 255
	if age > 2000 then a = 255 * (2500 - age) / 500 end
	text(gToast.text, 0.5, 0.86, 1.0, 255, 230, 120, a)
end

-- ============================================================ graphics features
local function setDisplayMode(mode)
	gWin.override = mode -- session only; the launcher sets the permanent value
	try(ForceWindowUpdate)
end

local function applyLetterbox()
	try(CameraSetWidescreen, S.letterbox)
end

local gFovApplied = false
local function updateFov()
	if FP and FP.active then return end -- first person manages its own FOV
	if S.fov and S.fov > 0 then
		if inFreeRoam() then
			try(CameraSetFOV, S.fov)
			gFovApplied = true
		end
	elseif gFovApplied then
		try(CameraDefaultFOV)
		gFovApplied = false
	end
end

-- ============================================================ controller features
-- stick ids (Bully): 16/17 = left stick X/Y, 18/19 = right stick X/Y
local function updateSticks()
	local sens, dz = S.cam_sens, S.deadzone
	if sens == 1.0 and not S.invert_y and dz == 0 then return end
	if gMenuOpen then return end
	local ok, using = try(IsUsingJoystick, 0)
	if ok and not using then return end
	if dz > 0 then
		for _, id in ipairs({16, 17}) do
			local ok2, v = try(GetStickValue, id, 0)
			if ok2 and v then
				if math.abs(v) < dz then
					v = 0
				else
					local s = 1
					if v < 0 then s = -1 end
					v = s * (math.abs(v) - dz) / (1 - dz)
				end
				try(SetStickValue, id, 0, v)
			end
		end
	end
	if sens ~= 1.0 or S.invert_y then
		local ok2, rx = try(GetStickValue, 18, 0)
		local ok3, ry = try(GetStickValue, 19, 0)
		if ok2 and rx then try(SetStickValue, 18, 0, clamp(rx * sens, -1, 1)) end
		if ok3 and ry then
			ry = ry * sens
			if S.invert_y then ry = -ry end
			try(SetStickValue, 19, 0, clamp(ry, -1, 1))
		end
	end
end

-- ============================================================ first person camera (experimental)
-- The camera sits just in front of Jimmy's head and looks where he faces. Right stick / mouse
-- adds free-look while standing still; once he moves the view eases back to straight ahead.
FP = {active = false, yawOff = 0, pitch = 0, last = 0}

local function fpSuspended()
	if not SystemIsReady() or AreaIsLoading() or IsGamePaused() then return true end
	local ok, cut = try(GetCutsceneRunning)
	if ok and cut and cut ~= 0 then return true end
	return false
end

local function fpStop()
	if FP.active then
		FP.active = false
		try(CameraReturnToPlayer)
		try(CameraDefaultFOV)
		if FP.hidden then try(PedSetAlpha, gPlayer, 255, true) end
		FP.hidden = nil
	end
end

local function fpUpdate()
	if not S.first_person or fpSuspended() then
		fpStop()
		return
	end
	local now = GetTimer()
	local dt = (now - FP.last) / 1000
	FP.last = now
	if dt <= 0 or dt > 0.1 then dt = 0.016 end
	if not FP.active then
		FP.active, FP.yawOff, FP.pitch = true, 0, 0
		try(CameraSetFOV, S.fp_fov)
	end
	if FP.hidden ~= S.fp_hide_body then
		FP.hidden = S.fp_hide_body
		try(PedSetAlpha, gPlayer, S.fp_hide_body and 0 or 255, true)
	end

	-- look input: right stick + mouse
	local lookX, lookY = 0, 0
	local ok, rx = try(GetStickValue, 18, 0)
	local ok2, ry = try(GetStickValue, 19, 0)
	if ok and rx and math.abs(rx) > 0.15 then lookX = rx end
	if ok2 and ry and math.abs(ry) > 0.15 then lookY = ry end
	local okm, mx, my = try(GetMouseInput)
	if okm and mx then lookX = lookX + mx * 0.02 end
	if okm and my then lookY = lookY + my * 0.02 end
	if S.invert_y then lookY = -lookY end
	local speed = 2.2 * S.cam_sens
	FP.yawOff = clamp(FP.yawOff - lookX * speed * dt, -1.6, 1.6)
	FP.pitch = clamp(FP.pitch - lookY * speed * dt, -1.0, 1.0)

	-- moving (or riding): ease free-look back to straight ahead
	local moving = PlayerIsInAnyVehicle()
	local ok3, lx = try(GetStickValue, 16, 0)
	local ok4, ly = try(GetStickValue, 17, 0)
	if (ok3 and lx and math.abs(lx) > 0.3) or (ok4 and ly and math.abs(ly) > 0.3)
		or IsKeyPressed("W") or IsKeyPressed("A") or IsKeyPressed("S") or IsKeyPressed("D") then
		moving = true
	end
	if moving then
		FP.yawOff = FP.yawOff * math.max(0, 1 - dt * 4)
	end

	local yaw = PedGetHeading(gPlayer) + FP.yawOff
	local fx, fy = -math.sin(yaw), math.cos(yaw)
	local hx, hy, hz = PedGetHeadPos(gPlayer)
	if not hx then
		local px, py, pz = PlayerGetPosXYZ()
		hx, hy, hz = px, py, pz + 1.55
	end
	local cx, cy, cz = hx + fx * 0.18, hy + fy * 0.18, hz + 0.06
	local cp = math.cos(FP.pitch)
	CameraSetXYZ(cx, cy, cz, cx + fx * cp * 5, cy + fy * cp * 5, cz + math.sin(FP.pitch) * 5)
end

local function setFirstPerson(on)
	storeSetting("first_person", on)
	if not on then fpStop() end
	if on then notify("First person ON  (" .. S.fp_key .. " to toggle)") else notify("First person OFF") end
end

-- ============================================================ weapons
-- model ids from Objects/default.ide
WEAPONS = {
	-- (the BB gun 391 and paint gun 395 exist but have no player animations - they freeze Jimmy)
	{"Slingshot", 303, 50}, {"Super Slingshot", 306, 50}, {"Spud Gun", 305, 30}, {"Super Spud Gun", 396, 30},
	{"Bottle Rocket Launcher", 307, 20}, {"Firecrackers", 301, 20}, {"Marbles", 349, 10}, {"Stink Bombs", 309, 20},
	{"Itching Powder", 394, 10}, {"Eggs", 312, 30}, {"Snowballs", 313, 30}, {"Fire Extinguisher", 326, 1},
	{"Spray Can", 321, 1}, {"Camera", 328, 1}, {"Newspapers", 320, 30}, {"Bag of Poo", 399, 10},
	{"Baseball Bat", 300, 1}, {"Cricket Bat", 357, 1}, {"Yardstick", 299, 1}, {"Two-by-Four", 323, 1},
	{"Sledgehammer", 324, 1}, {"Water Pipe", 342, 1}, {"Umbrella", 404, 1}, {"Devil Fork", 409, 1},
	{"Pinky Wand", 410, 1}, {"Dead Rat", 346, 10}, {"Banana", 358, 10}, {"Kick Me Sign", 372, 5},
}

local function giveWeapon(w)
	if MissionActive() then
		notify("Not during missions")
		return
	end
	try(WeaponRequestModel, w[2])
	local ok = try(PedSetWeapon, gPlayer, w[2], w[3])
	if ok then notify("Equipped: " .. w[1]) else notify("Couldn't give " .. w[1]) end
end

-- ============================================================ gameplay systems
local gLastHit, gLastRegen, gLastHeat, gLastHp = 0, 0, 0, nil

local function anyoneFightingPlayer()
	local x, y, z = PlayerGetPosXYZ()
	local peds = {PedFindInAreaXYZ(x, y, z, 12)}
	table.remove(peds, 1)
	for _, p in ipairs(peds) do
		if p ~= gPlayer and PedIsValid(p) and not PedIsDead(p) and PedIsInCombat(p) and PedGetTargetPed(p) == gPlayer then
			return true
		end
	end
	return false
end

local function updateSystems(now)
	local hp = PlayerGetHealth()
	if gLastHp and hp < gLastHp then gLastHit = now end
	gLastHp = hp
	local fighting = false
	if math.mod(math.floor(now / 250), 2) == 0 then -- cheap: only scan peds a few times a second
		fighting = anyoneFightingPlayer()
		if fighting then gLastHit = now end
	end

	if S.health_regen and not MissionActive() and hp > 0 then
		local cap = math.floor(PedGetMaxHealth(gPlayer) * S.regen_cap)
		if hp < cap and now - gLastHit > S.regen_delay and now - gLastRegen > S.regen_interval then
			PlayerSetHealth(hp + 1)
			gLastHp = hp + 1
			gLastRegen = now
		end
	end

	if S.fast_heat_decay and now - gLastHit > S.heat_decay_delay and now - gLastHeat > S.heat_decay_interval then
		gLastHeat = now
		local pts = PlayerGetPunishmentPoints() or 0
		if pts > 0 then
			PlayerSetPunishmentPoints(math.max(0, pts - S.heat_decay_amount))
		end
	end
end

-- ============================================================ cheats
-- Super jump: a jump is detected from Jimmy's upward speed (so any jump button works), then gravity is
-- switched off for a moment so the jump keeps rising; the next landing does no damage.
-- 1-hit KO: big outgoing damage multiplier, plus anyone the player just hurt is put down at once.
-- Never wanted: trouble points are held at zero.
CHEAT = {ko = nil, koApplied = 0, lastZ = nil, lastT = 0, ground = 0, jumpT = nil, noGravity = false, hp = {}}

local function gravity(on)
	if on == not CHEAT.noGravity then return true end
	local ok = try(PedSetEffectedByGravity, gPlayer, on)
	if ok then CHEAT.noGravity = not on end
	return ok
end

function endJump()
	if CHEAT.jumpT or CHEAT.noGravity then
		CHEAT.jumpT = nil
		gravity(true)
		try(PedSetNoDamageNextFall, gPlayer)
	end
end

local function updateSuperJump(now)
	if not S.super_jump or PlayerIsInAnyVehicle() or not inFreeRoam() then
		endJump()
		CHEAT.lastZ = nil
		return
	end
	local x, y, z = PlayerGetPosXYZ()
	local dt = now - CHEAT.lastT
	if CHEAT.lastZ and dt > 0 and dt < 150 then
		local vz = (z - CHEAT.lastZ) * 1000 / dt
		if math.abs(vz) < 0.4 then CHEAT.ground = now end
		if CHEAT.jumpT then
			if now - CHEAT.jumpT > S.super_jump_ms then
				endJump()
			elseif not CHEAT.noGravity then
				-- gravity switch unavailable: lift him instead
				PlayerSetPosXYZ(x, y, z + 0.12)
				z = z + 0.12
			end
		elseif vz > 2.5 and now - CHEAT.ground < 300 then
			CHEAT.jumpT = now
			try(PedSetNoDamageNextFall, gPlayer)
			gravity(false)
		end
	end
	CHEAT.lastZ, CHEAT.lastT = z, now
end

local function updateOneHitKO(now)
	if S.one_hit_ko ~= CHEAT.ko or (S.one_hit_ko and now - CHEAT.koApplied > 3000) then
		CHEAT.ko = S.one_hit_ko
		CHEAT.koApplied = now
		try(PedSetDamageGivenMultiplier, gPlayer, 2, S.one_hit_ko and 100 or 1)
	end
	if not S.one_hit_ko then
		CHEAT.hp = {}
		return
	end
	local x, y, z = PlayerGetPosXYZ()
	local peds = {PedFindInAreaXYZ(x, y, z, 8)}
	table.remove(peds, 1)
	local seen = {}
	for _, p in ipairs(peds) do
		if p ~= gPlayer and PedIsValid(p) and not PedIsDead(p) then
			local ok, h = try(PedGetHealth, p)
			if ok and h then
				local was = CHEAT.hp[p]
				if was and h < was and h > 0 then
					local okw, who = try(PedGetWhoHitMeLast, p)
					if okw and who == gPlayer then
						try(PedSetHealth, p, 0)
						h = 0
					end
				end
				seen[p] = h
			end
		end
	end
	CHEAT.hp = seen
end

-- Unlimited health: the game's own invulnerability, re-applied now and then (missions and cutscenes
-- can reset it), with health topped up as a backup.
local function updateGodMode(now)
	if S.god_mode ~= CHEAT.god or (S.god_mode and now - (CHEAT.godApplied or 0) > 2000) then
		local wasOn = CHEAT.god
		CHEAT.god = S.god_mode
		CHEAT.godApplied = now
		-- only switch invulnerability off if we were the ones who switched it on
		if S.god_mode or wasOn then try(PlayerSetInvulnerable, S.god_mode and true or false) end
	end
	if S.god_mode then
		local hp = PlayerGetHealth()
		local okm, max = try(PedGetMaxHealth, gPlayer)
		if hp and okm and max and hp > 0 and hp < max then PlayerSetHealth(max) end
	end
end

-- Unlimited ammo: whatever ranged weapon Jimmy holds is refilled before it runs dry.
local AMMO = {}
local function updateAmmo(now)
	if not S.infinite_ammo or now - (CHEAT.ammoT or 0) < 300 then return end
	CHEAT.ammoT = now
	if not next(AMMO) then
		for _, w in ipairs(WEAPONS) do if w[3] > 1 then AMMO[w[2]] = w[3] end end
	end
	local okw, w = try(PedGetWeapon, gPlayer)
	if not okw or not w or not AMMO[w] then return end
	CHEAT.noRefill = CHEAT.noRefill or {}
	if CHEAT.noRefill[w] then return end
	local okc, count = try(PedGetAmmoCount, gPlayer, w)
	if okc and type(count) == "number" then
		if count < math.max(3, AMMO[w] / 3) then
			-- a refill that didn't raise the count last time means this weapon can't be topped up this way:
			-- stop, instead of re-equipping it over and over (which locks Jimmy up)
			if CHEAT.lastRefillW == w and count <= (CHEAT.lastRefillCount or -1) then
				CHEAT.noRefill[w] = true
				return
			end
			CHEAT.lastRefillW, CHEAT.lastRefillCount = w, count
			try(PedSetWeapon, gPlayer, w, AMMO[w])
		elseif CHEAT.lastRefillW == w then
			CHEAT.lastRefillW = nil
		end
	end
end

local function updateNeverWanted(now)
	if S.never_wanted then
		local ok, pts = try(PlayerGetPunishmentPoints)
		if ok and pts and pts > 0 then PlayerSetPunishmentPoints(0) end
	end
end

function updateCheats(now)
	updateSuperJump(now)
	updateOneHitKO(now)
	updateNeverWanted(now)
	updateGodMode(now)
	updateAmmo(now)
end

-- ============================================================ vehicles
-- model ids from Objects/default.ide ("cars" section)
CARS = {
	{"Police SUV", 295}, {"Taxi", 286}, {"Limo", 290}, {"Green Sedan", 293}, {"Station Wagon", 294},
	{"Foreign Sedan", 292}, {"Domestic Sedan", 296}, {"Pickup Truck", 297}, {"Delivery Truck", 291},
	{"Bulldozer", 288}, {"Go-Kart", 289}, {"Lawn Mower", 284},
}
gMyCar = nil

local function carsAllowed()
	if MissionActive() then notify("Not during missions") return false end
	if not inFreeRoam() then notify("Not right now") return false end
	return true
end

local function driveCar(veh)
	if PlayerIsInAnyVehicle() then
		try(PedWarpOutOfCar, gPlayer)
		Wait(100)
	end
	return try(PedWarpIntoCar, gPlayer, veh)
end

function spawnCar(car)
	if not carsAllowed() then return end
	CreateThread(function()
		local x, y, z = PlayerGetPosXYZ()
		local h = PedGetHeading(gPlayer)
		local cx, cy = x - math.sin(h) * 4, y + math.cos(h) * 4
		try(VehicleRequestModel, car[2])
		local veh
		for i = 1, 30 do
			local ok, v = try(VehicleCreateXYZ, car[2], cx, cy, z + 0.3)
			if ok and v and v ~= -1 then
				veh = v
				break
			end
			Wait(100)
		end
		if not veh then
			notify("Couldn't spawn " .. car[1])
			return
		end
		-- remove the previously spawned car if nobody is using it
		if gMyCar and gMyCar ~= veh then
			local okv, valid = try(VehicleIsValid, gMyCar)
			if okv and valid and not PlayerIsInVehicle(gMyCar) then try(VehicleDelete, gMyCar) end
		end
		gMyCar = veh
		Wait(50)
		if driveCar(veh) then notify(car[1] .. " - drive with the movement controls") else notify("Spawned " .. car[1]) end
	end)
end

function driveNearest()
	if not carsAllowed() then return end
	local x, y, z = PlayerGetPosXYZ()
	local list = {VehicleFindInAreaXYZ(x, y, z, 15)}
	table.remove(list, 1)
	local best, bestD
	for _, v in ipairs(list) do
		local okp, vx, vy = try(VehicleGetPosXYZ, v)
		if okp and vx then
			local d = (vx - x) * (vx - x) + (vy - y) * (vy - y)
			if not bestD or d < bestD then best, bestD = v, d end
		end
	end
	if not best then
		notify("No vehicle nearby")
		return
	end
	CreateThread(function()
		if driveCar(best) then notify("Hijacked!") else notify("Can't drive that one") end
	end)
end

-- ============================================================ fast travel pins
local function pins()
	gSave.pins = gSave.pins or {}
	return gSave.pins
end

local function addPin()
	local list = pins()
	if table.getn(list) >= S.max_pins then
		notify("Pin limit reached (" .. S.max_pins .. ")")
		return
	end
	local x, y, z = PlayerGetPosXYZ()
	local name = "Pin " .. (table.getn(list) + 1)
	local ok, usingPad = try(IsUsingJoystick, 0)
	if not (ok and usingPad) then
		StartTyping()
		while IsTypingActive() do
			text("Name this pin: " .. GetTypingString() .. "_", 0.5, 0.45, 1.2, 255, 255, 150)
			Wait(0)
		end
		if not WasTypingAborted() and GetTypingString() ~= "" then
			name = GetTypingString()
		end
	end
	table.insert(list, {name = name, x = x, y = y, z = z, area = AreaGetVisible(), h = PedGetHeading(gPlayer)})
	SoundPlay2D("ButtonUp")
	notify("Pinned: " .. name)
end

local function travelTo(pin)
	if not canTeleport() then
		notify("Can't fast travel right now")
		return
	end
	closeMenu()
	if pin.area == AreaGetVisible() then
		CameraFade(400, 0)
		Wait(450)
		PlayerSetPosXYZ(pin.x, pin.y, pin.z)
		CameraFade(400, 1)
	else
		AreaTransitionXYZ(pin.area, pin.x, pin.y, pin.z)
	end
	notify("Arrived: " .. pin.name)
end

-- ============================================================ menu
gMenuOpen = false
gStack = {}
gCursor = 1

local PAGES = {}

local function page(name) return PAGES[name] end
local function push(name)
	table.insert(gStack, {name = name, cursor = gCursor})
	gCursor = 1
	gScroll = 0
end
gMenuMode = "phone" -- "phone" (free roam) or "pause" (drawn over the pause screen)
function closeMenu()
	if gMenuOpen then
		gMenuOpen = false
		gStack = {}
		if gMenuMode == "phone" then
			PlayerSetControl(1)
		end
	end
end
local function back()
	local top = table.remove(gStack)
	if table.getn(gStack) == 0 then
		closeMenu()
	else
		gCursor = top.cursor or 1
		gScroll = 0
		SoundPlay2D("ButtonDown")
	end
end
local function openMenu(mode)
	gMenuMode = mode or "phone"
	gMenuOpen = true
	gCursor = 1
	gScroll = 0
	if gMenuMode == "phone" then
		gStack = {{name = "main"}}
		PlayerSetControl(0)
	else
		gStack = {{name = "pause"}}
	end
	SoundPlay2D("ButtonUp")
end

-- an item is {label = "", value = function() return "" end (optional), run = function(dir) end}
local function toggleItem(label, key, after)
	return {label = label, value = function() return onOff(S[key]) end, adjust = true,
		run = function() storeSetting(key, not S[key]) if after then after() end end}
end
local function cycleItem(label, key, list, fmt, after)
	return {label = label, value = function() return fmt(S[key]) end, adjust = true,
		run = function(dir) storeSetting(key, cycle(list, S[key], dir)) if after then after() end end}
end
local function link(label, target)
	return {label = label .. "  >", run = function() push(target) end}
end
local function info(label, valueFn)
	return {label = label, value = valueFn, info = true}
end

PAGES.main = {title = "PHONE", items = function()
	return {
		link("Fast Travel", "travel"),
		link("Weapons", "weapons"),
		{label = "First person", value = function() return onOff(S.first_person) end,
			run = function() setFirstPerson(not S.first_person) end},
		link("Time", "time"),
		link("Graphics", "graphics"),
		link("Controller", "controller"),
		link("Vehicles", "vehicles"),
		link("Gameplay", "gameplay"),
		{label = "Close", run = function() closeMenu() end},
	}
end}

PAGES.pause = {title = "MODERN SETTINGS", items = function()
	return {
		{label = "First person", value = function() return onOff(S.first_person) end,
			run = function() setFirstPerson(not S.first_person) end},
		link("Graphics", "graphics"),
		link("Controller", "controller"),
		link("Gameplay", "gameplay"),
		{label = "Back to pause menu", run = function() closeMenu() end},
	}
end}

PAGES.travel = {title = "FAST TRAVEL", items = function()
	local items = {{label = "+ Pin current location", run = function() addPin() end}}
	for i, p in ipairs(pins()) do
		local pin = p
		table.insert(items, {label = pin.name, run = function() travelTo(pin) end})
	end
	if table.getn(pins()) > 0 then
		table.insert(items, {label = "- Delete last pin", run = function()
			local removed = table.remove(pins())
			if removed then notify("Deleted: " .. removed.name) end
		end})
	end
	return items
end}

PAGES.time = {title = "TIME", items = function()
	return {
		{label = "Wait 1 hour", run = function()
			local h, m = ClockGet()
			ClockSet(math.mod(h + 1, 24), m)
			notify("Skipped 1 hour")
		end},
		{label = "Skip to 8:00 AM", run = function() ClockSet(8, 0) notify("Good morning") end},
		{label = "Skip to 3:30 PM", run = function() ClockSet(15, 30) notify("School's out") end},
		{label = "Skip to 7:00 PM", run = function() ClockSet(19, 0) notify("Evening") end},
		{label = "Freeze clock", value = function()
			local ok, p = try(ClockIsPaused)
			return onOff(ok and p)
		end, run = function()
			local ok, p = try(ClockIsPaused)
			if ok and p then UnpauseGameClock() else PauseGameClock() end
		end},
	}
end}

PAGES.weapons = {title = "WEAPONS", items = function()
	local items = {
		{label = "Refill current weapon", run = function()
			local w = PedGetWeapon(gPlayer)
			if w and w > 0 then try(PedSetWeapon, gPlayer, w, 99) notify("Refilled") else notify("No weapon equipped") end
		end},
		{label = "Unequip (fists)", run = function() try(PedSetWeapon, gPlayer, -1, 0) notify("Fists") end},
	}
	for _, w in ipairs(WEAPONS) do
		local weapon = w
		table.insert(items, {label = weapon[1], run = function() giveWeapon(weapon) end})
	end
	return items
end}

local FOVS = {0, 60, 65, 70, 75, 80, 85, 90, 95, 100, 110}
PAGES.graphics = {title = "GRAPHICS", items = function()
	return {
		cycleItem("Field of view", "fov", FOVS, function(v)
			if v == 0 then return "Default" end
			return tostring(v)
		end, updateFov),
		{label = "Display mode", value = function()
			local m = BM_GetDisplayMode()
			if m == "windowed" then return "Windowed" elseif m == "borderless" then return "Borderless" end
			return "Fullscreen"
		end, run = function()
			local nextMode = cycle({"fullscreen", "windowed", "borderless"}, BM_GetDisplayMode(), 1)
			setDisplayMode(nextMode)
			if nextMode == "fullscreen" then
				notify("Fullscreen may need a restart (set it in the launcher)")
			end
		end},
		{label = "First person", value = function() return onOff(S.first_person) end,
			run = function() setFirstPerson(not S.first_person) end},
		cycleItem("First person FOV", "fp_fov", {70, 75, 80, 85, 90, 95, 100, 110}, function(v) return tostring(v) end,
			function() if FP.active then try(CameraSetFOV, S.fp_fov) end end),
		toggleItem("First person: hide body", "fp_hide_body"),
		toggleItem("Cinematic letterbox", "letterbox", applyLetterbox),
		toggleItem("Modern HUD", "show_hud"),
		toggleItem("24-hour clock", "hud_24h"),
		cycleItem("HUD size", "hud_scale", {0.7, 0.8, 0.9, 1.0, 1.2, 1.4}, function(v) return string.format("%d%%", v * 100 + 0.5) end),
		info("Render res", function()
			local w, h = GetInternalResolution()
			return w .. "x" .. h
		end),
		info("Resolution / AA / FPS", function() return "set outside game" end),
	}
end}

-- PlayStation pad settings are applied by the controller DLL (xinput1_3.dll), which watches this file
LIGHTS = {
	{"Blue", 0, 40, 255}, {"Red", 255, 0, 0}, {"Green", 0, 255, 40}, {"Purple", 150, 0, 255},
	{"Pink", 255, 40, 160}, {"Orange", 255, 110, 0}, {"Yellow", 255, 220, 0}, {"White", 255, 255, 255},
	{"Off", 0, 0, 0},
}
local function lightNames()
	local t = {}
	for _, l in ipairs(LIGHTS) do table.insert(t, l[1]) end
	return t
end
function writePadFile()
	local r, g, b = 0, 40, 255
	for _, l in ipairs(LIGHTS) do
		if l[1] == S.pad_light then r, g, b = l[2], l[3], l[4] end
	end
	local path = "pad_settings.ini"
	local okp, full = try(GetScriptFilePath, "pad_settings.ini")
	if okp and type(full) == "string" then path = full end
	local okf, f = try(OpenFile, path, "w")
	if not okf or not f then return false end
	WriteFile(f, string.format("[pad]\nvibration=%d\nlight_r=%d\nlight_g=%d\nlight_b=%d\nbrightness=%d\nswap_sticks=%d\nswap_cross_circle=%d\nicons=%s\n",
		S.pad_vibration, r, g, b, S.pad_brightness, S.pad_swap_sticks and 1 or 0, S.pad_swap_confirm and 1 or 0,
		S.button_icons == "Xbox" and "xbox" or "ps"))
	CloseFile(f)
	return true
end

PAGES.controller = {title = "CONTROLLER", items = function()
	return {
		info("Input", function()
			local ok, pad = try(IsUsingJoystick, 0)
			if ok and pad then return "Controller" end
			return "Keyboard & mouse"
		end),
		cycleItem("Camera sensitivity", "cam_sens", {0.5, 0.75, 1.0, 1.25, 1.5, 2.0}, function(v) return string.format("%.2fx", v) end),
		toggleItem("Invert camera Y", "invert_y"),
		cycleItem("Left stick deadzone", "deadzone", {0, 0.1, 0.2, 0.3}, function(v) return string.format("%d%%", v * 100 + 0.5) end),
		cycleItem("Menu button", "menu_button", {3, 2}, function(v)
			if v == 2 then return "Hold D-pad Up" end
			return "Hold D-pad Down"
		end),
		cycleItem("Menu hold time", "menu_hold_ms", {250, 500, 800}, function(v) return v .. " ms" end),
		cycleItem("Vibration", "pad_vibration", {0, 25, 50, 75, 100}, function(v)
			if v == 0 then return "Off" end
			return v .. "%"
		end, writePadFile),
		cycleItem("Light bar colour", "pad_light", lightNames(), function(v) return v end, writePadFile),
		cycleItem("Light bar brightness", "pad_brightness", {10, 25, 50, 75, 100}, function(v) return v .. "%" end, writePadFile),
		toggleItem("Swap sticks (left-handed)", "pad_swap_sticks", writePadFile),
		toggleItem("Swap Cross / Circle", "pad_swap_confirm", writePadFile),
		cycleItem("Button icons", "button_icons", {"PlayStation", "Xbox"}, function(v) return v end, function()
			writePadFile()
			notify("Button icons: " .. S.button_icons .. " - applies next time you start the game")
		end),
		{label = "Reset controller settings", run = function()
			for _, k in ipairs({"cam_sens", "invert_y", "deadzone", "menu_button", "menu_hold_ms", "pad_vibration",
				"pad_light", "pad_brightness", "pad_swap_sticks", "pad_swap_confirm"}) do
				storeSetting(k, DEFAULTS[k])
			end
			writePadFile()
			notify("Controller settings reset")
		end},
	}
end}

PAGES.gameplay = {title = "GAMEPLAY", items = function()
	return {
		toggleItem("Health regen", "health_regen"),
		toggleItem("Fast trouble cooldown", "fast_heat_decay"),
		toggleItem("No 2AM pass-out", "no_forced_sleep"),
		toggleItem("Super jump", "super_jump", function() if not S.super_jump then endJump() end end),
		cycleItem("Jump height", "super_jump_ms", {300, 450, 550, 700, 900, 1200}, function(v)
			if v <= 300 then return "Low" elseif v <= 550 then return "High" elseif v <= 900 then return "Huge" end
			return "Moon"
		end),
		toggleItem("Unlimited health", "god_mode"),
		toggleItem("Unlimited ammo", "infinite_ammo"),
		toggleItem("1-hit KO", "one_hit_ko"),
		toggleItem("Never wanted", "never_wanted", function()
			if S.never_wanted then try(PlayerSetPunishmentPoints, 0) end
		end),
	}
end}

PAGES.vehicles = {title = "VEHICLES", items = function()
	local items = {
		{label = "Drive nearest vehicle", run = function() driveNearest() closeMenu() end},
		{label = "Get out", run = function()
			if PlayerIsInAnyVehicle() then try(PedWarpOutOfCar, gPlayer) else notify("Not in a vehicle") end
		end},
	}
	for _, c in ipairs(CARS) do
		local car = c
		table.insert(items, {label = "Spawn " .. car[1], run = function() spawnCar(car) closeMenu() end})
	end
	return items
end}

local MENU_X, MENU_Y, MENU_W, ROW, MAX_ROWS = 0.80, 0.14, 0.34, 0.038, 13
gScroll = 0

local function usingPad()
	local ok, pad = try(IsUsingJoystick, 0)
	return ok and pad
end

local function drawMenu(items, title)
	local n = table.getn(items)
	local rows = math.min(n, MAX_ROWS)
	-- keep the cursor inside the visible window
	if gCursor - 1 < gScroll then gScroll = gCursor - 1 end
	if gCursor > gScroll + rows then gScroll = gCursor - rows end
	gScroll = clamp(gScroll, 0, math.max(0, n - rows))
	local hgt = 0.07 + rows * ROW + 0.075
	DrawRectangle(MENU_X - MENU_W / 2, MENU_Y, MENU_W, hgt, 12, 14, 20, 220)
	DrawRectangle(MENU_X - MENU_W / 2, MENU_Y, MENU_W, 0.055, 40, 120, 230, 235)
	local head = title
	if n > rows then head = title .. "   " .. gCursor .. "/" .. n end
	text(head, MENU_X, MENU_Y + 0.012, 1.1, 255, 255, 255)
	for row = 1, rows do
		local i = gScroll + row
		local it = items[i]
		local y = MENU_Y + 0.07 + (row - 1) * ROW
		if i == gCursor then
			DrawRectangle(MENU_X - MENU_W / 2 + 0.006, y - 0.004, MENU_W - 0.012, ROW, 255, 255, 255, 40)
		end
		local label = it.label
		if it.value then
			if it.adjust and i == gCursor then label = label .. ":  <  " .. it.value() .. "  >"
			else label = label .. ":  " .. it.value() end
		end
		local r, g, b = 235, 235, 235
		if it.info then r, g, b = 150, 160, 175 elseif i == gCursor then r, g, b = 255, 220, 90 end
		text(label, MENU_X, y, 0.85, r, g, b)
	end
	if gScroll > 0 then text("more above", MENU_X, MENU_Y + 0.045, 0.55, 140, 180, 255) end
	if gScroll + rows < n then text("more below", MENU_X, MENU_Y + 0.07 + rows * ROW - 0.004, 0.55, 140, 180, 255) end
	local hint
	if usingPad() and gMenuMode == "pause" then
		hint = "Up/Down move   Right select / change   Left back / change"
	elseif usingPad() then
		local ok, back = "Cross", "Circle"
		if S.button_icons == "Xbox" then ok, back = "A", "B" end
		if S.pad_swap_confirm then ok, back = back, ok end
		hint = ok .. " select   " .. back .. " back   Left/Right change   L1/R1 page"
	else
		hint = "Enter select   Backspace back   Left/Right change   PgUp/PgDn page"
	end
	text(hint, MENU_X, MENU_Y + hgt - 0.035, 0.55, 170, 170, 170)
end

-- our own edge detection: the game's "being pressed" flags may not update while it is paused
local gPrevBtn = {}
local function btnEdge(id)
	local down = IsButtonPressed(id, 0) and true or false
	local was = gPrevBtn[id]
	gPrevBtn[id] = down
	return down and not was
end
local function pressed(btn, key, key2)
	local b = btn and btnEdge(btn)
	return b or (key and IsKeyBeingPressed(key)) or (key2 and IsKeyBeingPressed(key2))
end
-- held buttons repeat after a short delay (scrolling long lists)
local gRepeat = {}
local function repeating(btn, key)
	local down = IsButtonPressed(btn, 0) or IsKeyPressed(key)
	local now = GetTimer()
	local r = gRepeat[btn]
	if not down then
		gRepeat[btn] = nil
		return false
	end
	if not r then
		gRepeat[btn] = {start = now, last = now}
		return true
	end
	if now - r.start > 350 and now - r.last > 90 then
		r.last = now
		return true
	end
	return false
end
-- game button ids (XInput layout): 0 left 1 right 2 up 3 down 4 back/share 5 start/options
-- 6 square 7 cross 8 circle 9 triangle 10 L2 11 L1 12 R2 13 R1 14 L3 15 R3
local BTN_LEFT, BTN_RIGHT, BTN_UP, BTN_DOWN, BTN_CROSS, BTN_CIRCLE, BTN_L1, BTN_R1 = 0, 1, 2, 3, 7, 8, 11, 13

local function updateMenu()
	if gMenuMode == "pause" then
		if not IsGamePaused() then
			closeMenu()
			return
		end
	elseif not inFreeRoam() and not IsTypingActive() then
		closeMenu()
		return
	end
	local top = gStack[table.getn(gStack)]
	local pg = page(top.name)
	local items = pg.items()
	local n = table.getn(items)
	gCursor = clamp(gCursor, 1, math.max(n, 1))

	local selBtn, backBtn = BTN_CROSS, BTN_CIRCLE
	if S.pad_swap_confirm then selBtn, backBtn = BTN_CIRCLE, BTN_CROSS end
	if gMenuMode == "pause" then
		-- the game's own pause menu also reacts to Cross/Circle underneath: D-pad only here
		selBtn, backBtn = nil, nil
	end
	local it = items[gCursor]
	if repeating(BTN_UP, "UP") then
		gCursor = gCursor - 1
		if gCursor < 1 then gCursor = n end
		SoundPlay2D("ButtonUp")
	elseif repeating(BTN_DOWN, "DOWN") then
		gCursor = gCursor + 1
		if gCursor > n then gCursor = 1 end
		SoundPlay2D("ButtonDown")
	elseif pressed(BTN_L1, "PRIOR") then
		gCursor = math.max(1, gCursor - MAX_ROWS)
		SoundPlay2D("ButtonUp")
	elseif pressed(BTN_R1, "NEXT") then
		gCursor = math.min(n, gCursor + MAX_ROWS)
		SoundPlay2D("ButtonDown")
	elseif pressed(BTN_RIGHT, "RIGHT") then
		-- right changes a value, or opens a link / runs an action
		if it and it.run and not it.info then
			SoundPlay2D("ButtonUp")
			it.run(1)
		end
	elseif pressed(BTN_LEFT, "LEFT") then
		if it and it.adjust then
			SoundPlay2D("ButtonDown")
			it.run(-1)
		else
			back()
		end
	elseif pressed(selBtn, "RETURN") then
		if it and it.run and not it.info then
			SoundPlay2D("ButtonUp")
			it.run(1)
		end
	elseif pressed(backBtn, "BACK", "ESCAPE") or IsKeyBeingPressed(S.menu_key) then
		back()
	end
	if gMenuOpen then
		-- items may have changed (e.g. pins added); rebuild for drawing
		drawMenu(page(gStack[table.getn(gStack)].name).items(), pg.title)
	end
end

-- ============================================================ pause screen panel
-- runs in a drawing thread so it keeps working while the game itself is paused
local gPauseHold = nil
local function pauseFrame()
	if not IsGamePaused() then
		gPauseHold = nil
		if gMenuOpen and gMenuMode == "pause" then closeMenu() end
		return
	end
	if gMenuOpen then
		if gMenuMode == "pause" then updateMenu() end
		return
	end
	-- hint + open trigger
	local hint = "Modern Settings:  F7  /  hold D-pad Down"
	if S.menu_button == 2 then hint = "Modern Settings:  F7  /  hold D-pad Up" end
	text(hint, 0.5, 0.93, 0.75, 255, 220, 90, 230)
	if IsKeyBeingPressed(S.menu_key) then
		openMenu("pause")
	elseif IsButtonPressed(S.menu_button, 0) then
		local now = GetTimer()
		gPauseHold = gPauseHold or now
		if now - gPauseHold >= S.menu_hold_ms then
			gPauseHold = nil
			openMenu("pause")
		end
	else
		gPauseHold = nil
	end
end

-- ============================================================ main
function main()
	while not SystemIsReady() do
		Wait(0)
	end
	gSave = GetSaveDataTable("bully_modern")
	loadSettings()
	pcall(writePadFile)
	local lastSaveTable = gSave
	applyLetterbox()
	local holdStart = nil

	CreateDrawingThread(function()
		while true do
			local ok, err = pcall(pauseFrame)
			if not ok then
				PrintError("BullyModern pause panel: " .. tostring(err))
				Wait(1000)
			end
			Wait(0)
		end
	end)

	while true do
		local now = GetTimer()

		-- a different save was loaded: re-read its settings
		local current = GetSaveDataTable("bully_modern")
		if current ~= lastSaveTable then
			gSave, lastSaveTable = current, current
			loadSettings()
			pcall(writePadFile)
			applyLetterbox()
		end

		if gMenuOpen then
			if gMenuMode == "phone" then updateMenu() end
		elseif inFreeRoam() then
			if IsKeyBeingPressed(S.menu_key) then
				openMenu("phone")
			elseif IsButtonPressed(S.menu_button, 0) then
				holdStart = holdStart or now
				if now - holdStart >= S.menu_hold_ms then
					holdStart = nil
					openMenu("phone")
				end
			else
				holdStart = nil
			end
		end

		if not gMenuOpen and inFreeRoam() and IsKeyBeingPressed(S.fp_key) then
			setFirstPerson(not S.first_person)
		end
		if SystemIsReady() and not AreaIsLoading() then
			updateSystems(now)
			local okc, errc = pcall(updateCheats, now)
			if not okc then PrintError("BullyModern cheats: " .. tostring(errc)) end
			updateFov()
			updateSticks()
		end
		local okfp, errfp = pcall(fpUpdate)
		if not okfp then
			PrintError("BullyModern first person: " .. tostring(errfp))
			storeSetting("first_person", false)
			fpStop()
		end
		drawHud()
		drawToast()
		Wait(0)
	end
end
