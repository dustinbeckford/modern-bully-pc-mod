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

-- one of a few choices: from config.txt a value of several words may come without the rest, so the first word decides
local function cfgPick(key, def, list)
	local _, _, word = string.find(cfgStr(key, def), "^%s*(%S+)")
	for _, v in ipairs(list) do if word and string.find(v .. " ", word .. " ", 1, true) == 1 then return v end end
	return def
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
	hit_take = cfgNum("hit_take", 1),             -- damage Jimmy takes (options.lua)
	hit_give = cfgNum("hit_give", 1),             -- damage he deals
	weather = cfgPick("weather", "Bully's own", {"Bully's own", "Sunny", "Cloudy", "Rain", "Fog", "Bright sun", "Storm"}),
	day_length = cfgPick("day_length", "Normal", {"Half", "Normal", "Twice as long", "4x as long", "8x as long"}),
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
	infinite_sprint = cfgBool("infinite_sprint", false),
	money_mult = cfgNum("money_mult", 1),         -- money earned is multiplied by this
	tri_cars = cfgBool("tri_cars", true),         -- Triangle gets in and out of any car
	car_drag = cfgBool("car_drag", true),         -- people who are after you can pull you out of a car that stands still
	car_anim = cfgBool("car_anim", true),         -- play the getting in/out animation (off: straight into the seat)
	car_power = cfgNum("car_power", 1),           -- faster acceleration for the car Jimmy drives
	-- fighting (fight.lua)
	fight_style = cfgStr("fight_style", "Brawler"),
	fight_missions = cfgBool("fight_missions", true),
	fight_advanced = cfgBool("fight_advanced", true), -- locked on: Square light, Triangle heavy, Circle special, Cross jump
	fight_hints = cfgBool("fight_hints", true),       -- the buttons of it on the screen
	lk_on = cfgBool("lk_on", true),                   -- lock-on keeps the opponent up to 25 metres away (lock.lua)
	lk_mode = cfgPick("lk_mode", "Tap or hold", {"Tap or hold", "Hold", "Press"}),       -- its button: Tap or hold / Hold / Press
	lk_dash = cfgBool("lk_dash", true),               -- locked on, an attack from up to 7 metres away rushes at the opponent
	fight_combo = cfgBool("fight_combo", true),       -- launchers, finishers, counters (combat.lua)
	fight_auto = cfgPick("fight_auto", "Off", {"Off", "Tap", "One press"}),         -- auto combo: Off / Tap / One press
	fight_pick = cfgStr("fight_pick", "Best"),        -- which combo that is (names: see the combo guide)
	drift_points = cfgBool("drift_points", true),     -- points for driving sideways
	fight_counter = cfgBool("fight_counter", true),   -- the number of hits on the screen
	lk_auto = cfgPick("lk_auto", "When I attack", {"When I attack", "Always", "Off"}),     -- locks on by itself: When I attack / Always / Off
	fight_camera = cfgPick("fight_camera", "Fight club", {"Off", "Fight club", "Always"}), -- the fight from the side: Off / Fight club / Always
	fight_bars = cfgBool("fight_bars", true),         -- health, power and K.O. of a fight
	fight_foes = cfgPick("fight_foes", "Normal", {"Off", "Normal", "Hard"}),      -- enemies that dodge and hit back: Off / Normal / Hard (foe.lua)
	fight_levels = cfgPick("fight_levels", "Normal", {"Off", "Normal", "Hard"}),  -- enemies get stronger with Jimmy's level, and by their group (level.lua)
	fight_knock = cfgBool("fight_knock", true),       -- heavy blows send them sliding (ninja.lua)
	fight_stun = cfgBool("fight_stun", true),         -- strong blows leave them dazed
	-- the HUD, the weapon wheel and the phone
	hud_style = cfgPick("hud_style", "Modern", {"Modern", "Classic", "Hidden"}), -- Modern / Classic / Hidden
	hud_bars = cfgBool("hud_bars", true),             -- the parts of the modern one: health and power
	hud_stars = cfgBool("hud_stars", true),           -- trouble
	hud_weapon = cfgBool("hud_weapon", true),         -- weapon and ammo
	hud_back = cfgNum("hud_back", 1),                 -- the plates behind it: 0 / 0.5 / 1
	wheel = cfgBool("wheel", true),                   -- hold D-pad left for the weapon wheel
	phone_wall = cfgPick("phone_wall", "Sunset", {"Sunset", "Night", "Day", "Colour"}),
	phone = cfgBool("phone", true),                   -- a short D-pad up opens the phone
	calls = cfgPick("calls", "Now and then", {"Off", "Now and then", "Often"}),          -- Off / Now and then / Often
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
	fp_head = cfgStr("fp_head", "Steady"),
	fp_key = cfgStr("fp_key", "V"),
	-- waypoints and objectives
	wp_hud = cfgBool("wp_hud", true),
	wp_minimap = cfgStr("wp_minimap", "Auto"),       -- Auto (with somewhere to go) / Always / Off
	wp_units = cfgStr("wp_units", "Metres"),         -- Metres / Feet
	wp_objectives = cfgBool("wp_objectives", true),  -- guide to the current mission's marker
	wp_free = cfgBool("wp_free", true),              -- outside missions: the next mission that can be started, and the way there
	-- street life, speedometer and car tuning (street.lua)
	st_talk = cfgBool("st_talk", true),
	st_key = cfgStr("st_key", "B"),
	st_guard = cfgStr("st_guard", "Off"),         -- Off / Dodge / Parry / Both
	st_reverse = cfgBool("st_reverse", true),     -- X turns the grabs of prefects, police and other adults around
	st_ride = cfgBool("st_ride", true),
	circle_rivals = cfgBool("circle_rivals", true),  -- friends Jimmy keeps hitting become rivals, who taunt him and pick fights           -- friends and the crew get into the car with Jimmy
	st_dorm = cfgBool("st_dorm", true),           -- the rooms in the boys' dorm are open
	st_dodge = cfgBool("st_dodge", true),         -- with that off: Cross dodges a blow that is coming
	st_smart = cfgStr("st_smart", "Smart"),       -- Off / Smart / Hard
	st_people = cfgBool("st_people", true),
	st_crash = cfgBool("st_crash", true),
	st_weight = cfgBool("st_weight", true),
	st_horn = cfgBool("st_horn", true),
	st_handling = cfgPick("st_handling", "Modern", {"Modern", "Classic"}),
	st_speedo = cfgStr("st_speedo", "km/h"),      -- km/h / mph / Off
	t_top = cfgNum("t_top", 1),
	t_acc = cfgNum("t_acc", 1),
	t_grip = cfgNum("t_grip", 1),
	t_brake = cfgNum("t_brake", 1),
	t_steer = cfgNum("t_steer", 1),
	ui_accent = cfgStr("ui_accent", "Gold"),
	ui_font = cfgStr("ui_font", "Bahnschrift"),
	ui_dim = cfgPick("ui_dim", "Normal", {"See-through", "Normal", "Dark"}),
	ui_notes = cfgPick("ui_notes", "Normal", {"Short", "Normal", "Long"}), -- how long messages stay
	wp_explain = string.find(cfgStr("wp_explain", "When new"), "^When") and "When new" or cfgStr("wp_explain", "When new"),   -- When new / Always / Off
}
LAUNCHER_REV = cfgNum("launcher_rev", 0)

S = {}  -- active settings
gSave = nil

-- The loader's per-save table. While a save is still being loaded the loader raises an error instead of
-- returning it (which used to stop the whole mod on existing saves), so a temporary table stands in until then.
local TEMP_SAVE = {}
local function saveTable()
	if type(IsSaveDataReady) == "function" then
		local okr, ready = pcall(IsSaveDataReady)
		if okr and not ready then return TEMP_SAVE end
	end
	local ok, t = pcall(GetSaveDataTable, "bully_modern")
	if ok and type(t) == "table" then return t end
	return TEMP_SAVE
end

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
	-- changes made on the title screen (title.lua) win; they are kept until there is a save to put them in
	local ok, t = pcall(LoadTable, "title_changes.dat")
	if ok and type(t) == "table" and next(t) ~= nil then
		for k, v in pairs(t) do
			if DEFAULTS[k] ~= nil and type(v) == type(DEFAULTS[k]) then
				S[k] = v
				if gSave then
					gSave.settings = gSave.settings or {}
					gSave.settings[k] = v
				end
			end
		end
		if gSave and gSave ~= TEMP_SAVE then pcall(SaveTable, "title_changes.dat", {}) end
	end
	-- "Right" and "Left" are from before the map had its fixed place
	if S.wp_minimap ~= "Off" and S.wp_minimap ~= "Always" then S.wp_minimap = "Auto" end
	gMirror = true
end
-- for the title screen: what is switched on at the moment
function BM_Mirror()
	gMirror = false
	local t = {}
	for k in pairs(DEFAULTS) do t[k] = S[k] end
	pcall(SaveTable, "last_settings.dat", t)
end
local function storeSetting(k, v)
	gMirror = true
	S[k] = v
	if GARAGE and GARAGE.owns(k) then return end -- the tuning of one of his own vehicles is kept with it
	if gSave then
		gSave.settings = gSave.settings or {}
		gSave.settings[k] = v
	end
end

-- everything as it was in the beginning, except the tuning that belongs to one of his vehicles
local function resetSettings()
	for k, v in pairs(DEFAULTS) do
		if not GARAGE.owns(k) then S[k] = v end
	end
	if gSave then gSave.settings = {} end
	gMirror = true
end

-- ============================================================ helpers
local function try(f, ...)
	if type(f) ~= "function" then return false end
	return pcall(f, unpack(arg))
end
-- one part failing must not take the rest of the mod down with it; each error is logged once
local gGuardErr = {}
local function guard(what, f, ...)
	local ok, err = pcall(f, unpack(arg))
	if not ok and gGuardErr[what] ~= err then
		gGuardErr[what] = err
		PrintError("BullyModern " .. what .. ": " .. tostring(err))
	end
	return ok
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
	UI.toast(text)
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
	if not S.show_hud or gMenuOpen or AreaIsLoading() or PHOTO.on() or HUD.modern() then return end
	local h, m = ClockGet()
	local money = PlayerGetMoney() or 0
	local line = formatClock(h or 0, m or 0) .. "   $" .. string.format("%.2f", money / 100)
	local ok, p = try(ClockIsPaused)
	if ok and p then line = line .. "  ||" end
	text(line, S.hud_x, S.hud_y, S.hud_scale, 255, 255, 255, 220)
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
	if FPV and FPV.on() then return end -- first person manages its own FOV
	if PHOTO.on() then return end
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
	if gMenuOpen or COMBAT.advanced() or FPV.on() or WHEEL.open() then return end -- first person uses these settings itself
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

-- ============================================================ first person (fpv.lua, the same file as on the Vita)
LoadScript("fpv.lua")
FPS = {} -- its settings, from ours
FPA = {busyT = 0, aimT = 0}
-- weapons the game aims with a view of its own
FPA.own = {[303] = true, [306] = true, [305] = true, [396] = true, [307] = true, [328] = true, [326] = true, [321] = true, [309] = true, [394] = true,
	[312] = true, [313] = true, [301] = true, [349] = true, [320] = true, [399] = true, [325] = true}
function FPA.yes(f, ...) local ok, v = try(f, unpack(arg)) return ok and v and v ~= 0 end
function FPA.stick(id) local ok, v = try(GetStickValue, id, 0) return ok and type(v) == "number" and v or 0 end
function FPA.any(list) for _, b in ipairs(list) do if FPA.yes(IsButtonPressed, b, 0) then return true end end end
function FPA.keys() for _, k in ipairs({"W", "A", "S", "D"}) do if FPA.yes(IsKeyPressed, k) then return true end end end
FPV.start({S = FPS, me = function() return gPlayer end, look = function() return FPA.stick(18), FPA.stick(19) end, -- left and up are positive
	mouse = function()
		local ok, x, y = try(GetMouseInput)
		if ok and type(x) == "number" and type(y) == "number" then return x, y end
	end,
	walking = function() return math.abs(FPA.stick(16)) + math.abs(FPA.stick(17)) > 0.25 or FPA.keys() end,
	riding = function() return FPA.yes(PlayerIsInAnyVehicle) end,
	target = function() if LOCK.kept() or FPA.yes(IsButtonPressed, 10, 0) then return LOCK.target() end end,
	frozen = function() return gMenuOpen or WHEEL.open() end,
	busy = function()
		if FPA.any({6, 7, 8, 9, 12, 13}) or COMBAT.advanced() then FPA.busyT = GetTimer() + 700 end
		return GetTimer() < FPA.busyT and FPA.busyT - GetTimer() < 2000
	end,
	away = function()
		if not SystemIsReady() or AreaIsLoading() or IsGamePaused() or PHOTO.on() or FPA.yes(GetCutsceneRunning) or FPA.yes(MinigameIsActive) then return true end
		local ok, w = try(PedGetWeapon, gPlayer)
		if ok and FPA.own[w or -1] and FPA.any({10, 11, 12, 13}) then FPA.aimT = GetTimer() + 250 end
		return GetTimer() < FPA.aimT and FPA.aimT - GetTimer() < 1000
	end})
local function fpUpdate()
	FPS.fp, FPS.fp_fov, FPS.fp_speed, FPS.fp_invert, FPS.fp_head, FPS.fp_body = S.first_person, S.fp_fov, S.cam_sens, S.invert_y, S.fp_head, not S.fp_hide_body
	FPV.update(GetTimer())
end

local function setFirstPerson(on)
	storeSetting("first_person", on)
	if not on then FPV.stop() end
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

-- everything Jimmy can store. Bats, sticks and the like can only be held: the game drops them for the next weapon
local KEEP = {{303, 50}, {306, 50}, {305, 30}, {396, 30}, {307, 20}, {301, 20}, {349, 10}, {309, 20},
	{394, 10}, {312, 30}, {321, 1}, {328, 1}, {325, 1}, {437, 1}}
local function allWeapons()
	if MissionActive() then notify("Not during missions") return end
	local have, all = 0, table.getn(KEEP)
	for _, w in ipairs(KEEP) do
		local ok, has = try(PlayerHasWeapon, w[1])
		if not (ok and has) then try(GiveWeaponToPlayer, w[1], false) end
		if w[2] > 1 then try(GiveAmmoToPlayer, w[1], w[2], false) end
		ok, has = try(PlayerHasWeapon, w[1])
		if ok and has then have = have + 1 end
	end
	if have == all then notify("All " .. all .. " storable weapons added, ammo filled")
	else notify("Got " .. have .. " of " .. all .. " storable weapons") end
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

	if S.health_regen and not MissionActive() and not BM.busy and hp > 0 then
		local heal = 1 - 0.25 * LIFE.perk("heal")
		local cap = math.floor(PedGetMaxHealth(gPlayer) * S.regen_cap)
		if hp < cap and now - gLastHit > S.regen_delay * heal and now - gLastRegen > S.regen_interval * heal then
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
	if not S.super_jump or PlayerIsInAnyVehicle() or not inFreeRoam() or COMBAT.jumping() then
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
	local want = S.one_hit_ko and 100 or LIFE.damage() * S.hit_give
	if want ~= CHEAT.ko or (want ~= 1 and now - CHEAT.koApplied > 3000) then
		CHEAT.ko = want
		CHEAT.koApplied = now
		try(PedSetDamageGivenMultiplier, gPlayer, 2, want)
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

-- money earned is multiplied: every rise in money the menu did not make itself gets topped up
local MONEY = {last = nil, skip = 0}
function giveMoney(cents)
	MONEY.skip = GetTimer() + 600
	try(PlayerAddMoney, cents, false)
end
local function updateMoney(now)
	local ok, m = try(PlayerGetMoney)
	-- not checked for a while (loading, a save being loaded): start over rather than multiply the jump
	if not ok or type(m) ~= "number" or now - (MONEY.t or 0) > 1000 then MONEY.last = nil end
	MONEY.t = now
	if not ok or type(m) ~= "number" then return end
	local mult = (S.money_mult or 1) * (1 + 0.1 * LIFE.perk("hustle") + TOGETHER.perk("money"))
	if mult > 1 and MONEY.last and now > MONEY.skip and m > MONEY.last and m - MONEY.last <= 500000 then
		local extra = math.floor((m - MONEY.last) * (mult - 1) + 0.5)
		try(PlayerAddMoney, extra, false)
		m = m + extra
	end
	MONEY.last = m
end

-- The game only lets Jimmy ride bikes and the like. When it does nothing about a Triangle press near a car,
-- he takes it: the driver is thrown out first. Pressed inside a car, he gets out.
local TRI = {failIn = 0, failOut = 0}
local function yes(f, ...)
	local ok, v = try(f, unpack(arg))
	return ok and v and v ~= 0
end
local function waitFor(ms, done)
	local t = GetTimer()
	while GetTimer() - t < ms do
		Wait(0)
		if done and done() then return true end
	end
	return false
end
local function nearestCar(reach, any) -- any: bikes as well, but not what he sits on
	local isCar = {}
	for _, c in ipairs(CARS) do isCar[c[2]] = true end
	local x, y, z = PlayerGetPosXYZ()
	local ok, list = try(VehicleFindInAreaXYZ, x, y, z, reach + 1, false)
	local best, bestD
	if ok and type(list) == "table" then
		for _, v in pairs(list) do
			local okm, model = try(VehicleGetModelId, v)
			local okp, vx, vy = try(VehicleGetPosXYZ, v)
			if okm and okp and vx and ((any and not yes(PlayerIsInVehicle, v)) or (not any and isCar[model])) then
				local d = (vx - x) * (vx - x) + (vy - y) * (vy - y)
				if d < reach * reach and (not bestD or d < bestD) then best, bestD = v, d end
			end
		end
	end
	return best
end
local function driverOf(veh)
	local ok, x, y, z = try(VehicleGetPosXYZ, veh)
	if not ok or not x then return nil end
	local peds = {PedFindInAreaXYZ(x, y, z, 6)}
	table.remove(peds, 1)
	for _, p in ipairs(peds) do
		if p ~= gPlayer and yes(PedIsValid, p) and yes(PedIsInVehicle, p, veh) and not STREET.rides(p) then return p end
	end
end
local carSet
local function carModels()
	if not carSet then
		carSet = {}
		for _, c in ipairs(CARS) do carSet[c[2]] = true end
	end
	return carSet
end
-- >>> cars (made from _bully_modern_src/cars_shared.lua by put_cars.py: change it there)
local GRAB, GRAB_ACT = "/Global/Actions/Grapples/Front/Grapples", "Act/Globals/GlobalActions.act"
local GROUND = "/Global/HitTree/Standing/PostHit/"
local BESIDE = {[288] = 2.4, [291] = 2.3, [295] = 1.95, [297] = 1.95, [290] = 1.9, [289] = 1.3, [284] = 1.3} -- centre to door, by model
local function doorGap(veh)
	local ok, model = try(VehicleGetModelId, veh)
	return ok and BESIDE[model] or 1.75
end
-- a point beside the driver's door; h = heading of the car, which is also the heading of whoever sits in it
local function doorSpot(veh, h, along, more)
	if not yes(VehicleIsValid, veh) then return nil end
	local ok, x, y, z = try(VehicleGetPosXYZ, veh)
	if not ok or not x then return nil end
	local out, s, c = doorGap(veh) + (more or 0), math.sin(h), math.cos(h)
	return x - c * out - s * along, y - s * out + c * along, z + (TRI.dz or 0.1)
end
-- how far above the car's own height Jimmy stands here: used to put people on the ground again
local function learnHeight(veh)
	local ok, x, y, z = try(VehicleGetPosXYZ, veh)
	if not ok or not z or yes(PlayerIsInAnyVehicle) then return end
	local px, py, pz = PlayerGetPosXYZ()
	local d = pz - z
	if d > -1.2 and d < 1 then TRI.dz = d + 0.05 end
end
local function putBeside(ped, veh, h, along, more)
	local x, y, z = doorSpot(veh, h, along, more)
	if x then try(PedSetPosXYZ, ped, x, y, z) end
end
local function face(ped, h) try(PedFaceHeading, ped, math.mod(math.deg(h) + 720, 360), 0) end
local function within(ped, r, x, y)
	local ok, px, py = try(PedGetPosXYZ, ped)
	return ok and px and x and (px - x) * (px - x) + (py - y) * (py - y) < r * r
end
-- inside the outline of the car: the game would push him up through the roof
local function inBody(ped, veh, h)
	if not yes(VehicleIsValid, veh) then return false end
	local ok, x, y = try(VehicleGetPosXYZ, veh)
	local okp, px, py = try(PedGetPosXYZ, ped)
	if not ok or not okp or not x or not px then return false end
	local dx, dy, s, c = px - x, py - y, math.sin(h), math.cos(h)
	return math.abs(dx * c + dy * s) < doorGap(veh) - 0.5 and math.abs(dy * c - dx * s) < 3
end
local function warpOut(ped, veh, h, along, more)
	try(PedWarpOutOfCar, ped)
	putBeside(ped, veh, h, along, more) -- in the same frame, before the game can push him out
end
-- the game's own getting in/out is tried first; if Jimmy does not react he is simply put there
local function getIn(veh)
	local function inside() return yes(PedIsInVehicle, gPlayer, veh) end
	learnHeight(veh)
	if S.car_anim and TRI.failIn < 1 then
		try(PedEnterVehicle, gPlayer, veh)
		if waitFor(1500, inside) then TRI.failIn = 0 return true end
		TRI.failIn = TRI.failIn + 1
		try(PedClearObjectives, gPlayer)
	end
	if not yes(VehicleIsValid, veh) then return false end
	try(PedWarpIntoCar, gPlayer, veh)
	return waitFor(300, inside)
end
local function getOut(veh)
	local function outside() return not yes(PlayerIsInAnyVehicle) end
	local h = PedGetHeading(gPlayer)
	if S.car_anim and TRI.failOut < 1 then
		try(PedExitVehicle, gPlayer)
		if waitFor(1200, outside) then
			TRI.failOut = 0
			if veh and inBody(gPlayer, veh, h) then putBeside(gPlayer, veh, h, 0.2) end
			return
		end
		TRI.failOut = TRI.failOut + 1
		try(PedClearObjectives, gPlayer)
	end
	if veh then warpOut(gPlayer, veh, h, 0.2) else try(PedWarpOutOfCar, gPlayer) end
	waitFor(300, outside)
end
local function control(on) try(PlayerSetControl, on and 1 or 0) end
local function onGround(ped)
	if not yes(PedIsValid, ped) then return false end
	return yes(PedIsPlaying, ped, GROUND .. "BellyUp", true) or yes(PedIsPlaying, ped, GROUND .. "BellyDown", true)
end
local function knockDown(ped) try(PedSetActionNode, ped, GROUND .. "BellyUp/OnGroundBounce/BounceLegsUp_L", "Act/HitTree.act") end
local function normal() try(PedSetActionNode, gPlayer, "/Global/Player", "Act/Player.act") end
-- Jimmy walks to the door, pulls the driver out, holds him and pushes him over towards the back of the car
local function dragOut(driver, veh)
	local h = PedGetHeading(driver)
	local x, y, z = doorSpot(veh, h, 0.5)
	if not x then return end
	control(false)
	try(PedMoveToXYZ, gPlayer, 1, x, y, z)
	waitFor(1800, function() return within(gPlayer, 0.7, x, y) end)
	try(PedClearObjectives, gPlayer)
	waitFor(250)
	if yes(PedIsValid, driver) and yes(PedIsInVehicle, driver, veh) then
		h = PedGetHeading(driver)
		warpOut(driver, veh, h, -0.4)
		if not within(gPlayer, 0.9, x, y) then putBeside(gPlayer, veh, h, 0.5) end
		face(gPlayer, h + math.pi)
		face(driver, h)
		try(PedSetGrappleTarget, gPlayer, driver)
		try(PedSetGrappleTarget, driver, gPlayer)
		try(PedSetActionNode, gPlayer, GRAB .. "/GrappleAttempt", GRAB_ACT)
		local function held() return yes(PedIsValid, driver) and yes(PedIsPlaying, driver, GRAB, true) end
		if waitFor(700, held) then
			waitFor(450)
			try(PedSetActionNode, gPlayer, GRAB .. "/GrappleMoves/DirectionalPush/PushFwd", GRAB_ACT)
			waitFor(1000, function() return not held() or onGround(driver) end)
		end
		normal()
		if yes(PedIsValid, driver) and not onGround(driver) then knockDown(driver) end
		try(PedSetGrappleTarget, gPlayer, nil)
		if yes(PedIsValid, driver) then try(PedSetGrappleTarget, driver, nil) end
	end
	control(true)
end
local function takeCar(veh)
	if not yes(VehicleIsValid, veh) then return end
	local driver = driverOf(veh)
	learnHeight(veh)
	try(VehicleStop, veh)
	if driver then
		try(VehicleEnableEngine, veh, false)
		dragOut(driver, veh)
		if yes(PedIsValid, driver) then
			local ok, model = try(VehicleGetModelId, veh)
			if ok and (model == 295 or math.random(100) <= 35) then -- police always fight back, others sometimes
				try(PedAttackPlayer, driver, 3)
				TRI.angry, TRI.angryT = driver, GetTimer()
			else
				try(PedFlee, driver, gPlayer)
			end
		end
		if not S.never_wanted then -- one bar of trouble, as for other serious mischief
			local okp, p = try(PlayerGetPunishmentPoints)
			if okp and type(p) == "number" and p < 300 then try(PlayerSetPunishmentPoints, math.min(300, p + 100)) end
		end
	end
	if not yes(VehicleIsValid, veh) then return end
	if not getIn(veh) then notify("Couldn't get in") end
	if not yes(VehicleIsValid, veh) then return end
	try(VehicleEnableEngine, veh, true)
	TRI.dragT = GetTimer()
	waitFor(350)
end
local function driving()
	local ok, veh = try(VehicleFromDriver, gPlayer)
	if ok and type(veh) == "number" and veh >= 0 and yes(VehicleIsValid, veh) then return veh end
	veh = nearestCar(5)
	if veh and yes(PedIsInVehicle, gPlayer, veh) then return veh end
end
local function isCar(veh)
	local ok, model = try(VehicleGetModelId, veh)
	return ok and carModels()[model]
end
-- brakes first: stepping out at speed left the car rolling on without anybody in it
local function brake(veh)
	STREET.calm(4000)
	try(VehicleStop, veh)
	local x, y, t = nil, nil, 0
	waitFor(2000, function()
		if GetTimer() - t < 150 then return false end
		t = GetTimer()
		local ok, nx, ny = try(VehicleGetPosXYZ, veh)
		if not ok or not nx then return true end
		local still = x and math.abs(nx - x) + math.abs(ny - y) < 0.15
		x, y = nx, ny
		return still
	end)
end
local function leaveCar()
	local veh = driving()
	local car = veh and isCar(veh)
	if car then brake(veh) end
	if veh and not yes(VehicleIsValid, veh) then veh, car = nil, nil end
	getOut(veh)
	if car and yes(VehicleIsValid, veh) and not yes(PlayerIsInAnyVehicle) then
		if TRI.powered == veh then try(VehicleSetAccelerationMult, veh, 1) TRI.powered = nil end
		try(VehicleEnableEngine, veh, false)
	end
end
-- somebody who is after Jimmy comes to the door and pulls him out; driving off in time prevents it
local function draggedOut(who, veh)
	local h = PedGetHeading(gPlayer)
	local x, y, z = doorSpot(veh, h, 0.5, 0.2)
	local function off() return not yes(PedIsInVehicle, gPlayer, veh) or not within(gPlayer, 2.5, TRI.atX, TRI.atY) or not yes(PedIsValid, who) or yes(PedIsDead, who) or onGround(who) end
	TRI.dragT = GetTimer()
	if not x then return end
	try(PedMoveToXYZ, who, 2, x, y, z)
	waitFor(2500, function() return off() or within(who, 1.1, x, y) end)
	if off() or not within(who, 1.6, x, y) then
		if yes(PedIsValid, who) and not yes(PedIsDead, who) then try(PedAttackPlayer, who, 3) end
		return
	end
	h = PedGetHeading(gPlayer)
	control(false)
	face(who, h + math.pi)
	waitFor(250)
	if yes(PedIsInVehicle, gPlayer, veh) and yes(PedIsValid, who) then
		warpOut(gPlayer, veh, h, -0.5)
		putBeside(who, veh, h, 0.5)
		try(PedSetActionNode, who, "/Global/Player/Social_Actions/HarassMoves/Shove_Still/Shove", "Act/Player.act")
		knockDown(gPlayer)
		waitFor(1200)
	end
	control(true)
	if yes(PedIsValid, who) and not yes(PedIsDead, who) then try(PedAttackPlayer, who, 3) end
	TRI.dragT = GetTimer()
end
-- is somebody close enough to pull Jimmy out of a car that is (nearly) standing still?
local function attackerNear(now)
	if not S.car_drag or now < (TRI.lookT or 0) then return nil end
	TRI.lookT = now + 400
	if not yes(PlayerIsInAnyVehicle) or yes(MissionActive) then TRI.slow = 0 return nil end
	local x, y, z = PlayerGetPosXYZ()
	local dx, dy = x - (TRI.atX or x + 9), y - (TRI.atY or y)
	TRI.atX, TRI.atY = x, y
	if dx * dx + dy * dy > 0.4 then TRI.slow = 0 return nil end
	TRI.slow = (TRI.slow or 0) + 1
	if TRI.slow < 2 or now - (TRI.dragT or 0) < 9000 then return nil end
	local veh = driving()
	if not veh then return nil end -- the game does not check car numbers itself
	local okm, model = try(VehicleGetModelId, veh)
	if not okm or not carModels()[model] then return nil end
	local peds = {PedFindInAreaXYZ(x, y, z, 5)}
	table.remove(peds, 1)
	for _, p in ipairs(peds) do
		if p ~= gPlayer and yes(PedIsValid, p) and not yes(PedIsDead, p) and not yes(PedIsInAnyVehicle, p) and not onGround(p) then
			local ok, t = try(PedGetTargetPed, p)
			if (p == TRI.angry and now - TRI.angryT < 45000) or (ok and t == gPlayer and yes(PedIsInCombat, p)) then return p, veh end
		end
	end
end
-- <<< cars
-- someone standing right in front of Jimmy: then Triangle is meant for them (grabbing)
local function grabbing()
	local ok, p = try(PedGetTargetPed, gPlayer)
	if not ok or type(p) ~= "number" or p < 0 or p == gPlayer or not yes(PedIsValid, p) or yes(PedIsInAnyVehicle, p) then return false end
	local okp, px, py = try(PedGetPosXYZ, p)
	if not okp or not px then return false end
	local x, y = PlayerGetPosXYZ()
	return (px - x) * (px - x) + (py - y) * (py - y) < 3
end
local function carThread()
	local f, a, b = TRI.action, TRI.target, TRI.target2
	f(a, b)
	TRI.busyT = nil
end
local function updateTriangle(now)
	if TRI.busyT and now - TRI.busyT < 12000 and now >= TRI.busyT then return end -- still getting in or out
	TRI.busyT = nil
	if inFreeRoam() then
		local who, veh = attackerNear(now)
		if who then
			TRI.action, TRI.target, TRI.target2, TRI.busyT = draggedOut, who, veh, now
			CreateThread(carThread)
			return
		end
	end
	if not S.tri_cars or gMenuOpen or PHOTO.on() then TRI.at = nil return end
	if IsButtonPressed(9, 0) then
		if not TRI.held then
			TRI.held, TRI.at, TRI.inVeh, TRI.veh = true, now, yes(PlayerIsInAnyVehicle), nil
			if not TRI.inVeh and not grabbing() then TRI.veh = nearestCar(5) end
		end
	else
		TRI.held = false
	end
	if not TRI.at or now - TRI.at < 400 then return end
	TRI.at = nil
	if not inFreeRoam() then return end
	local inVeh = yes(PlayerIsInAnyVehicle)
	if TRI.inVeh and inVeh then
		TRI.action, TRI.target = leaveCar, nil
	elseif not TRI.inVeh and not inVeh and TRI.veh and yes(VehicleIsValid, TRI.veh) then
		TRI.action, TRI.target = takeCar, TRI.veh
	else
		return
	end
	TRI.busyT = now
	CreateThread(carThread) -- it waits for animations, which this function must not do
end

function BM_GetOut() CreateThread(leaveCar) end

-- faster acceleration for the car Jimmy drives; goes back to normal when he leaves it
local function updateCarPower(now)
	if now < (TRI.powerT or 0) then return end
	TRI.powerT = now + 1000
	local veh
	if (S.car_power > 1 or TRI.powered) and yes(PlayerIsInAnyVehicle) and not yes(MissionActive) then
		veh = driving()
		if veh and not isCar(veh) then veh = nil end
	end
	if TRI.powered and (TRI.powered ~= veh or S.car_power == 1) then
		if yes(VehicleIsValid, TRI.powered) then try(VehicleSetAccelerationMult, TRI.powered, 1) end
		TRI.powered = nil
	end
	if veh and S.car_power > 1 then try(VehicleSetAccelerationMult, veh, S.car_power) TRI.powered = veh end
end
local function unstick()
	local veh = yes(PlayerIsInAnyVehicle) and driving()
	if not veh or not isCar(veh) then notify("Get in a car first") return end
	if not inFreeRoam() then notify("Not right now") return end
	local ok, x, y, z = try(VehicleGetPosXYZ, veh)
	if ok and x and try(VehicleSetPosXYZ, veh, x, y, z + 1.5) then notify("Car lifted") end
end

local function updateSprint(now)
	if S.infinite_sprint and now - (CHEAT.sprintT or 0) > 3000 then
		CHEAT.sprintT = now
		try(PedSetInfiniteSprint, gPlayer, true)
	end
end

function updateCheats(now)
	updateMoney(now)
	updateTriangle(now)
	updateCarPower(now)
	updateSprint(now)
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

-- the nearest vehicle, whoever is in it
local function takeNearest()
	local best = TRI.target
	local driver = driverOf(best)
	if driver then -- never put Jimmy into an occupied seat
		if not isCar(best) then notify("Somebody is riding it") return end
		try(VehicleStop, best)
		warpOut(driver, best, PedGetHeading(driver), -0.4)
		try(PedFlee, driver, gPlayer)
		Wait(100)
	end
	if not yes(VehicleIsValid, best) then return end
	try(VehicleEnableEngine, best, true)
	if driveCar(best) then notify("Hijacked!") else notify("Can't drive that one") end
end
function driveNearest()
	if not carsAllowed() then return end
	if TRI.busyT then return end -- still getting in or out
	local best = nearestCar(15, true)
	if not best then notify("No vehicle nearby") return end
	TRI.action, TRI.target, TRI.busyT = takeNearest, best, GetTimer()
	CreateThread(carThread)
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
	local px, py = PlayerGetPosXYZ()
	local far = math.abs(pin.x - px) + math.abs(pin.y - py) > 80 -- far spots must be loaded first
	if pin.area == AreaGetVisible() and not far then
		CameraFade(400, 0)
		Wait(450)
		PlayerSetPosXYZ(pin.x, pin.y, pin.z)
		CameraFade(400, 1)
	else
		AreaTransitionXYZ(pin.area, pin.x, pin.y, pin.z)
	end
	notify("Arrived: " .. pin.name)
end

-- ============================================================ shared with waypoint.lua / unlocks.lua
BM = {try = try, text = text, notify = notify, clamp = clamp, inMission = function()
	local ok, m = try(MissionActive)
	return ok and m
end, yes = yes, within = within, onGround = onGround, normal = normal, GRAB = GRAB, free = inFreeRoam, cycle = cycle, clockText = formatClock,
	setFirstPerson = setFirstPerson, names = function(list)
		local t = {}
		for _, e in ipairs(list) do table.insert(t, e[1]) end
		return t
	end}
-- what the files shared with the Vita expect to find in BM
BM.is, BM.S = yes, {}
function BM.num(f, ...) local ok, v = try(f, unpack(arg)) if ok and type(v) == "number" then return v end end
do -- the game has keys for all of the pad's buttons; the arrows are asked for as well, in case they are set to something else
	local KEYS = {[0] = "LEFT", [1] = "RIGHT", [2] = "UP", [3] = "DOWN"}
	function BM.down(id) return yes(IsButtonPressed, id, 0) or KEYS[id] and yes(IsKeyPressed, KEYS[id]) or false end
end
function BM.sync() -- every frame, before any of them runs
	BM.me = gPlayer
	BM.S.stun, BM.S.knock, BM.S.foes = S.fight_stun, S.fight_knock, S.fight_foes
	BM.S.levels = S.fight_levels
	BM.S.circle_rivals = S.circle_rivals
end
BM.sync()
LoadScript("guide_data.lua")
LoadScript("waypoint.lua")
LoadScript("unlocks.lua")
LoadScript("imported.lua")
LoadScript("combat.lua")
LoadScript("lock.lua")
LoadScript("fight.lua")
LoadScript("street.lua")
for _, f in ipairs({"ui.lua", "life.lua", "garage.lua", "social.lua", "activities.lua", "train.lua", "photo.lua", "race.lua", "maker.lua", "extra.lua",
	"tekken.lua", "ninja.lua", "level.lua", "together.lua", "circle.lua", "foe.lua", "hud.lua", "wheel.lua"}) do LoadScript(f) end
-- the car's values in the game's handling table are set by xinput1_3.dll, which reads them from pad_settings.ini
gTune = {row = 0, 100, 100, 100, 100, 100}
function BM.sit()
	local veh = driving()
	return veh, veh and isCar(veh)
end
function BM.setting(k, v) storeSetting(k, v) end
TOGETHER.start(SOCIAL.env)
STREET.start({S = S, notify = notify, me = function() return gPlayer end, lesson = FIGHT.lesson,
	cross = function() return not gMenuOpen and not PHOTO.on() and yes(IsButtonPressed, 7, 0) end, free = function() return inFreeRoam() and not BM.busy end,
	rode = SOCIAL.rode, painted = GARAGE.painted, bribed = function() LIFE.count("bribes") LIFE.earn(15) end,
	guard = function() return COMBAT.guard(GetTimer()) end, parried = FIGHT.parried,
	hold = function()
		if gMenuOpen or PHOTO.on() or yes(IsTypingActive) or PHONE.busy() or COMBAT.advanced() and FIGHT.guarding() then return false end
		return yes(IsButtonPressed, S.menu_button == 2 and 3 or 2, 0) or yes(IsKeyPressed, S.st_key)
	end,
	sit = BM.sit,
	tune = function(row, ...)
		gTune = {row = row, unpack(arg)}
		writePadFile()
	end})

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
		if BM.TABS == PHONE.TABS then BM.TABS, UI.tab = BM.MAIN, BM.mainTab or 1 end
		if gMenuMode == "phone" then
			HAND.walk(nil)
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
		if FIGHT.closet then UI.tab = 5 end
		gStack = {{name = BM.TABS[UI.tab][2]}}
		if FIGHT.closet then push("fight") end -- at the closet: straight to the fighting styles
		PlayerSetControl(0)
	else
		gStack = {{name = "pause"}}
	end
	UI.opened()
	SoundPlay2D("ButtonUp")
end
function BM.openPhone(name) -- Jimmy's phone (phone.lua, handset.lua): the pages of the menu on another screen. name: straight to that page
	if not gMenuOpen then openMenu("phone") elseif gMenuMode ~= "phone" then notify("Close the pause menu first") return end
	if BM.TABS ~= PHONE.TABS then BM.mainTab = UI.tab end
	BM.TABS, UI.tab = PHONE.TABS, 1
	gStack, gCursor, gScroll = {{name = BM.TABS[1][2]}}, 1, 0
	if name then push(name) end
end
local function setTab(dir)
	local n = table.getn(BM.TABS)
	UI.tab = math.mod(UI.tab + dir - 1 + n, n) + 1
	gStack, gCursor, gScroll = {{name = BM.TABS[UI.tab][2]}}, 1, 0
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

PAGES.pause = {title = "MODERN SETTINGS", items = function()
	return {
		{label = "First person", value = function() return onOff(S.first_person) end,
			run = function() setFirstPerson(not S.first_person) end},
		link("Objective", "objective"),
		link("Waypoint", "waypoint"),
		link("Graphics", "graphics"),
		link("Controller", "controller"),
		link("Fighting style", "fight"),
		link("Gameplay", "gameplay"),
		{label = "Back to pause menu", run = function() closeMenu() end},
	}
end}

PAGES.travel = {title = "FAST TRAVEL", items = function()
	local items = {}
	if WP.user and WP.user.area == 0 then
		table.insert(items, {label = "To my waypoint: " .. WP.user.name, run = function() if WP.user then travelTo(WP.user) end end})
	end
	for i, g in ipairs(LANDMARKS) do table.insert(items, link(g.title, "travel" .. i)) end
	table.insert(items, {label = "+ Pin current location", run = function() addPin() end})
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

PAGES.waypoint = {title = "WAYPOINT", items = function()
	local items = {}
	if WP.user then
		table.insert(items, {label = "Clear: " .. WP.user.name, run = function() WP.clear() end})
	else
		table.insert(items, info("No waypoint set"))
	end
	if gMenuMode == "phone" then
		table.insert(items, {label = "Pick on the map  >", run = function() WP.openMap() end})
	end
	table.insert(items, link("Available missions", "wpmissions"))
	for i, g in ipairs(LANDMARKS) do table.insert(items, link(g.title, "waypoint" .. i)) end
	if table.getn(pins()) > 0 then table.insert(items, link("My pins", "wppins")) end
	table.insert(items, link("Guidance options", "wpoptions"))
	return items
end}
-- one page per district, for travelling and for waypoints
for i, g in ipairs(LANDMARKS) do
	local group = g
	PAGES["travel" .. i] = {title = string.upper(group.title), items = function()
		local items = {}
		for _, l in ipairs(group.list) do
			local mark = l
			table.insert(items, {label = mark[1], run = function()
				travelTo({name = mark[1], x = mark[2], y = mark[3], z = mark[4], area = 0})
			end})
		end
		return items
	end}
	PAGES["waypoint" .. i] = {title = string.upper(group.title), items = function()
		local items = {}
		for _, l in ipairs(group.list) do
			local mark = l
			table.insert(items, {label = mark[1], run = function()
				WP.set(mark[1], mark[2], mark[3], mark[4], 0)
				closeMenu()
			end})
		end
		return items
	end}
end
PAGES.wppins = {title = "MY PINS", items = function()
	local items = {}
	for _, p in ipairs(pins()) do
		local pin = p
		table.insert(items, {label = pin.name, run = function()
			WP.set(pin.name, pin.x, pin.y, pin.z, pin.area)
			closeMenu()
		end})
	end
	return items
end}
PAGES.wpmissions = {title = "AVAILABLE MISSIONS", items = function()
	local items = {}
	for _, m in ipairs(WP.missions()) do
		local mission = m
		table.insert(items, {label = mission[1], run = function()
			WP.set(mission[1], mission[3], mission[4], mission[5], mission[2])
			closeMenu()
		end})
	end
	if table.getn(items) == 0 then table.insert(items, info("None right now")) end
	return items
end}
PAGES.wpoptions = {title = "GUIDANCE OPTIONS", items = function()
	return {
		toggleItem("Directions", "wp_hud"),
		cycleItem("GPS minimap", "wp_minimap", {"Auto", "Always", "Off"}, function(v) return v end),
		toggleItem("Guide to objectives", "wp_objectives"),
		toggleItem("Next mission outside missions", "wp_free"),
		cycleItem("Explain objectives", "wp_explain", {"When new", "Always", "Off"}, function(v) return v end),
		cycleItem("Distances", "wp_units", {"Metres", "Feet"}, function(v) return v end),
	}
end}
PAGES.objective = {title = "OBJECTIVE", items = function()
	local items = {}
	local title, obj, tip = WP.objective()
	if title then table.insert(items, info(WP.mission and "Mission: " .. title or title)) end
	if obj then
		for _, l in ipairs(WP.wrap(obj, 40)) do table.insert(items, {label = l}) end
		for _, l in ipairs(WP.wrap(tip or "Follow the marker on your map.", 40)) do table.insert(items, info(l)) end
	elseif title then
		table.insert(items, info("No instruction at the moment"))
	else
		table.insert(items, info("No mission is running"))
	end
	if not WP.mission then table.insert(items, link("Available missions", "wpmissions")) end
	if WP.user and WP.mission then
		table.insert(items, {label = "Guide me to the objective", run = function()
			WP.clear(true)
			storeSetting("wp_objectives", true)
			notify("Guiding to the objective")
		end})
	end
	table.insert(items, cycleItem("Show on screen", "wp_explain", {"When new", "Always", "Off"}, function(v) return v end))
	return items
end}
PAGES.map = {title = "MAP", custom = WP.mapPage, items = function() return {} end}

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
		{label = "Give all weapons", run = function() allWeapons() end},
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
		cycleItem("First person FOV", "fp_fov", {70, 75, 80, 85, 90, 95, 100, 110}, function(v) return tostring(v) end),
		toggleItem("First person: hide body", "fp_hide_body"),
		cycleItem("First person: head movement", "fp_head", FPV.HEADS, function(v) return v end),
		toggleItem("Cinematic letterbox", "letterbox", applyLetterbox),
		cycleItem("HUD", "hud_style", HUD.STYLES, tostring),
		toggleItem("Clock and money", "show_hud"),
		HUD.testItem(),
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
	-- OpenFile already works inside this script's own folder
	local okf, f = pcall(OpenFile, "pad_settings.ini", "wb")
	if not okf or not f then
		PrintWarning("BullyModern couldn't save controller settings: " .. tostring(f))
		return false
	end
	WriteFile(f, string.format("[pad]\nvibration=%d\nlight_r=%d\nlight_g=%d\nlight_b=%d\nbrightness=%d\nswap_sticks=%d\nswap_cross_circle=%d\nicons=%s\n",
		S.pad_vibration, r, g, b, S.pad_brightness, S.pad_swap_sticks and 1 or 0, S.pad_swap_confirm and 1 or 0,
		S.button_icons == "Xbox" and "xbox" or "ps"))
	WriteFile(f, string.format("[car]\nrow=%d\ntop=%d\npower=%d\ngrip=%d\nbrakes=%d\nsteer=%d\nweight=%d\nhorn=%d\nfixes=%s\n",
		gTune.row, gTune[1], gTune[2], gTune[3], gTune[4], gTune[5], S.st_weight and 1 or 0, S.st_horn and 1 or 0, STREET.fixes()))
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

-- ============================================================ specific unlocks
-- moves are stored as hidden "missions": the hobo's are listed in Config/cht_move.txt, the gym teacher's in cht_wrst.txt
local HOBO_MOVES = {}
for i = 1, 17 do if i < 10 then HOBO_MOVES[i] = "1_06_0" .. i else HOBO_MOVES[i] = "1_06_" .. i end end
local GYM_MOVES = {"C_Wrestling_1", "C_Wrestling_2", "C_Wrestling_3", "C_Wrestling_4", "C_Wrestling_5"}
local function isDone(m) local ok, d = try(IsMissionCompleated, m) return ok and d end
local function learned(list) for _, m in ipairs(list) do if not isDone(m) then return false end end return true end
local function freeToUnlock()
	if MissionActive() then notify("Not during missions") return false end
	return true
end
local function learnItem(label, list)
	return {label = label, value = function() if learned(list) then return "Learned" end return "Locked" end, run = function()
		if not freeToUnlock() then return end
		for _, m in ipairs(list) do if not isDone(m) then try(MissionForceCompleted, m) end end
		if learned(list) then notify("Learned: " .. label) else notify("Couldn't unlock " .. label) end
	end}
end
local function itemGive(label, id)
	return {label = label, value = function() local ok, has = try(PlayerHasWeapon, id) if ok and has then return "Owned" end return "" end,
		run = function()
			if not freeToUnlock() then return end
			local ok, has = try(PlayerHasWeapon, id)
			if not (ok and has) then try(GiveWeaponToPlayer, id, false) end
			ok, has = try(PlayerHasWeapon, id)
			if ok and has then notify("Got the " .. label) else notify("Couldn't give the " .. label) end
		end}
end
local function hatGive(label, name)
	return {label = label, value = function() local ok, has = try(ClothingPlayerOwns, name, 0) if ok and has then return "Owned" end return "" end,
		run = function()
			if not freeToUnlock() then return end
			try(ClothingGivePlayer, name, 0, false)
			local ok, has = try(ClothingPlayerOwns, name, 0)
			if ok and has then notify(label .. " is in your wardrobe") else notify("Couldn't give " .. label) end
		end}
end
local function outfitGive(label, name)
	return {label = label, run = function()
		if not freeToUnlock() then return end
		try(ClothingGivePlayerOutfit, name, true, false)
		notify(label .. " is in your wardrobe")
	end}
end

PAGES.unlocks = {title = "UNLOCKS AND MONEY", items = function()
	return {
		cycleItem("Money multiplier", "money_mult", {1, 2, 3, 5, 10}, function(v) return "x" .. v end),
		{label = "Give $100", run = function() giveMoney(10000) notify("+ $100") end},
		{label = "Give $1000", run = function() giveMoney(100000) notify("+ $1000") end},
		learnItem("Hobo fighting moves", HOBO_MOVES),
		learnItem("Gym wrestling moves", GYM_MOVES),
		itemGive("Rubber band ball", 325),
		itemGive("Skateboard", 437),
		hatGive("Pumpkin head", "SP_Pumpkin_head"),
		hatGive("Edna mask", "SP_EdnaMask"),
		outfitGive("Gnome outfit", "Gnome"),
		outfitGive("Grotto Master outfit", "Grotto Master"),
		{label = "Colour camera", run = function() try(HUDPhotographySetColourUpgrade, true) notify("Camera takes colour photos") end},
		toggleItem("Infinite sprint", "infinite_sprint", function() try(PedSetInfiniteSprint, gPlayer, S.infinite_sprint) end),
		{label = "Unlock everything", value = function()
			if UNLOCK.busy then return "Working..." end
			return onOff(UNLOCK.isOn())
		end, adjust = true, run = function() UNLOCK.toggle() end},
	}
end}

PAGES.gameplay = {title = "GAMEPLAY", items = function()
	local items = PAGES.cheats.items()
	table.insert(items, 1, toggleItem("No 2AM pass-out", "no_forced_sleep"))
	table.insert(items, 1, toggleItem("Fast trouble cooldown", "fast_heat_decay"))
	table.insert(items, 1, toggleItem("Health regen", "health_regen"))
	return items
end}
PAGES.cheats = {title = "CHEATS", items = function()
	return {
		toggleItem("Super jump", "super_jump", function() if not S.super_jump then endJump() end end),
		cycleItem("Jump height", "super_jump_ms", {300, 450, 550, 700, 900, 1200}, function(v)
			if v <= 300 then return "Low" elseif v <= 550 then return "High" elseif v <= 900 then return "Huge" end
			return "Moon"
		end),
		toggleItem("Unlimited health", "god_mode"),
		toggleItem("Unlimited ammo", "infinite_ammo"),
		toggleItem("1-hit KO", "one_hit_ko"),
		cycleItem("Auto defence", "st_guard", STREET.GUARDS, tostring),
		toggleItem("X to dodge", "st_dodge"), toggleItem("Reverse grabs of adults", "st_reverse"),
		toggleItem("Never wanted", "never_wanted", function()
			if S.never_wanted then try(PlayerSetPunishmentPoints, 0) end
		end),
		toggleItem("Infinite sprint", "infinite_sprint", function() try(PedSetInfiniteSprint, gPlayer, S.infinite_sprint) end),
		cycleItem("Money multiplier", "money_mult", {1, 2, 3, 5, 10}, function(v) return "x" .. v end),
	}
end}

-- ============================================================ street life and tuning (street.lua)
-- speed at the bottom right, with the car's condition under it
function BM.drawSpeedo()
	if gMenuOpen or PHOTO.on() or S.hud_style == "Hidden" or AreaIsLoading() or yes(GetCutsceneRunning) then return end
	local v, unit, hp = STREET.speedo()
	if not v then return end
	text(tostring(v), 0.88, 0.80, 2.2, 255, 255, 255, 235)
	text(unit, 0.935, 0.835, 0.9, 200, 210, 220, 220)
	local r, g = 120, 220
	if hp < 35 then r, g = 235, 70 elseif hp < 70 then r, g = 240, 190 end
	DrawRectangle(0.85, 0.89, 0.1, 0.008, 0, 0, 0, 150)
	DrawRectangle(0.85, 0.89, 0.1 * hp / 100, 0.008, r, g, 80, 230)
end

PAGES.street = {title = "PEOPLE AND CREW", items = function()
	return {
		{label = "Recruit (student you look at)", run = function() STREET.recruitNearest() end},
		{label = "Crew: attack my target", value = function() return STREET.crewSize() .. "/" .. STREET.MAX end, run = function() STREET.attack() end},
		{label = "Send the crew home", run = function() STREET.dismiss() end},
		{label = "Bribe (prefect or police)", run = function() STREET.bribeNearest() end},
		toggleItem("Hold D-pad Up / " .. S.st_key .. " for it", "st_talk"),
		cycleItem("Prefects and police", "st_smart", STREET.SMART, tostring),
		toggleItem("Smarter students", "st_people"),
	}
end}
local function factor(v) return string.format("%d%%", v * 100 + 0.5) end
PAGES.tuning = {title = "TUNING", items = function()
	local items = {
		{label = "Setup", value = function() local _, n = STREET.preset() return n end, adjust = true, run = function(dir)
			local i, n = STREET.preset(), table.getn(STREET.PRESETS)
			i = math.mod(i + (dir or 1) - 1 + n, n) + 1
			local p = STREET.PRESETS[i]
			storeSetting("t_top", p[2]) storeSetting("t_acc", p[3]) storeSetting("t_grip", p[4]) storeSetting("t_brake", p[5]) storeSetting("t_steer", p[6])
		end},
		cycleItem("Top speed", "t_top", STREET.STEPS, factor),
		cycleItem("Engine", "t_acc", STREET.STEPS, factor),
		cycleItem("Grip", "t_grip", STREET.STEPS, factor),
		cycleItem("Brakes", "t_brake", STREET.STEPS, factor),
		cycleItem("Steering", "t_steer", {1, 1.1, 1.2, 1.35, 0.75}, factor),
	}
	for i, c in ipairs(STREET.PAINT) do
		local n = i
		table.insert(items, {label = "Paint: " .. c[1], run = function() STREET.paint(n) end})
	end
	return items
end}

PAGES.fight = {title = "FIGHTING STYLE", items = function()
	local items = {}
	for _, n in ipairs(FIGHT.names()) do
		local name = n
		table.insert(items, {label = name, value = function() if S.fight_style == name then return "ON" end return "-" end,
			run = function() storeSetting("fight_style", name) notify("Style: " .. name) end})
	end
	table.insert(items, toggleItem("Fighter controls", "fight_advanced"))
	table.insert(items, link("Fighter controls: the list", "controls"))
	table.insert(items, cycleItem("Fight camera", "fight_camera", FIGHT.CAMERAS, tostring))
	table.insert(items, toggleItem("Health and power bars", "fight_bars"))
	table.insert(items, cycleItem("Smarter enemies", "fight_foes", FOE.LEVELS, tostring))
	table.insert(items, cycleItem("Enemy levels", "fight_levels", LEVELS.MODES, tostring))
	table.insert(items, toggleItem("Knockback", "fight_knock"))
	table.insert(items, toggleItem("Stuns", "fight_stun"))
	table.insert(items, toggleItem("Show its buttons", "fight_hints"))
	table.insert(items, toggleItem("Long lock-on", "lk_on"))
	table.insert(items, cycleItem("Lock-on button", "lk_mode", LOCK.MODES, tostring))
	table.insert(items, cycleItem("Lock on by itself", "lk_auto", LOCK.AUTO, tostring))
	table.insert(items, toggleItem("Dash attacks", "lk_dash"))
	table.insert(items, toggleItem("Combo system", "fight_combo"))
	if S.fight_auto == "Full" then S.fight_auto = "One press" end
	table.insert(items, cycleItem("Auto combo", "fight_auto", COMBAT.AUTOS, tostring))
	local st = COMBAT.find(S.fight_style)
	table.insert(items, cycleItem("Which combo", "fight_pick", COMBAT.picks(st), tostring))
	table.insert(items, toggleItem("Combo counter", "fight_counter"))
	table.insert(items, link("Combo guide", "guide"))
	table.insert(items, link("Combo practice", "train"))
	table.insert(items, {label = "Mokujin practice", run = TRAIN.mokujin})
	table.insert(items, link("Make your own style", "maker"))
	table.insert(items, link("Make your own combo", "mycombo"))
	table.insert(items, toggleItem("In missions too", "fight_missions"))
	table.insert(items, info("Tap: combo   Hold: heavy   Tap, hold: launcher   Tap, tap, hold: finisher"))
	return items
end}

PAGES.vehicles = {title = "VEHICLES", items = function()
	local items = {
		cycleItem("Speedometer", "st_speedo", STREET.UNITS, tostring),
		toggleItem("Crashes hurt", "st_crash"),
		toggleItem("Real car weight (restart)", "st_weight", function() writePadFile() end),
		cycleItem("Handling", "st_handling", STREET.HANDLING, tostring, function() writePadFile() end),
		toggleItem("Horn (L3 or H)", "st_horn", function() writePadFile() end),
		{label = "Drive nearest vehicle", run = function() driveNearest() closeMenu() end},
		toggleItem("Triangle takes any car", "tri_cars"),
		toggleItem("Get-in animation", "car_anim"),
		toggleItem("People can drag you out", "car_drag"),
		cycleItem("Car power", "car_power", {1, 1.5, 2, 3}, function(v) return "x" .. v end, function() TRI.powerT = 0 end),
		{label = "Unstick car", run = function() unstick() end},
		{label = "Get out", run = function()
			if PlayerIsInAnyVehicle() then BM_GetOut() else notify("Not in a vehicle") end
		end},
	}
	return items
end}

gScroll = 0

local function usingPad()
	local ok, pad = try(IsUsingJoystick, 0)
	return ok and pad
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
BM.push, BM.back, BM.pressed, BM.usingPad, BM.PAGES = push, back, pressed, usingPad, PAGES
BM.items = {toggle = toggleItem, cycle = cycleItem, link = link, info = info}
BM.store = function(k, v) gMirror = true S[k] = v end
LoadScript("handset.lua")
LoadScript("phone.lua")
LoadScript("pages.lua")
function BM.resetSettings()
	resetSettings()
	try(PedSetInfiniteSprint, gPlayer, S.infinite_sprint)
	applyLetterbox()
	updateFov()
	pcall(writePadFile)
end
LoadScript("options.lua")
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
	local phone = PHONE.up()
	if BM.TABS == PHONE.TABS and gMenuMode == "phone" then HAND.walk(phone and not yes(PlayerIsInAnyVehicle)) end
	if pg.custom then -- a full-screen page that handles its own input (the map)
		pg.custom()
		return
	end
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
	local jump = phone and HAND.rows or UI.ROWS
	local dx, dy = 0, 0
	if pg.grid then -- the home screen of the phone
		if repeating(BTN_UP, "UP") then dy = -1 elseif repeating(BTN_DOWN, "DOWN") then dy = 1
		elseif repeating(BTN_LEFT, "LEFT") then dx = -1 elseif repeating(BTN_RIGHT, "RIGHT") then dx = 1 end
	end
	if dx ~= 0 or dy ~= 0 then
		gCursor = math.mod(gCursor - 1 + dx + dy * pg.grid + n, n) + 1
		SoundPlay2D("ButtonUp")
	elseif repeating(BTN_UP, "UP") then
		gCursor = gCursor - 1
		if gCursor < 1 then gCursor = n end
		SoundPlay2D("ButtonUp")
	elseif repeating(BTN_DOWN, "DOWN") then
		gCursor = gCursor + 1
		if gCursor > n then gCursor = 1 end
		SoundPlay2D("ButtonDown")
	elseif gMenuMode == "phone" and pressed(BTN_L1, "Q") then
		setTab(-1)
	elseif gMenuMode == "phone" and pressed(BTN_R1, "E") then
		setTab(1)
	elseif pressed(10, "PRIOR") then
		gCursor = math.max(1, gCursor - jump)
		SoundPlay2D("ButtonUp")
	elseif pressed(12, "NEXT") then
		gCursor = math.min(n, gCursor + jump)
		SoundPlay2D("ButtonDown")
	elseif not pg.grid and pressed(BTN_RIGHT, "RIGHT") then
		-- right changes a value, or opens a link / runs an action
		if it and it.run and not it.info then
			SoundPlay2D("ButtonUp")
			it.run(1)
		end
	elseif not pg.grid and pressed(BTN_LEFT, "LEFT") then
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
		local cur = page(gStack[table.getn(gStack)].name)
		if cur.custom then return end
		items = cur.items()
		gCursor = clamp(gCursor, 1, math.max(table.getn(items), 1))
		if PHONE.up() then HAND.page(items, cur) else HAND.hide() UI.draw(items, cur.title) end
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
	local hint = "Modern Settings:  " .. S.menu_key .. "  /  hold D-pad Down"
	if S.menu_button == 2 then hint = "Modern Settings:  " .. S.menu_key .. "  /  hold D-pad Up" end
	text(hint, 0.5, 0.975, 0.6, 255, 220, 90, 230)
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
function newSave()
	PHOTO.stop()
	GARAGE.reset()
	SOCIAL.reset()
	if CIRCLE then CIRCLE.reset() end
	JOBS.reset()
	EXTRA.newSave()
	OPTIONS.newSave()
	LIFE.apply()
end
-- levels, garage, friends, activities
local function updateLife(now)
	guard("options", OPTIONS.update, now)
	guard("progress", LIFE.update, now)
	guard("friends", SOCIAL.update, now)
	guard("rivals and cliques", CIRCLE.update, now)
	guard("deliveries", JOBS.update, now)
	guard("races", EXTRA.update, now)
	guard("fight club", CLUB.update, now)
	guard("photo mode", PHOTO.update, now)
	guard("phone", PHONE.update, now)
	guard("enemy levels", LEVELS.update, now)
	guard("going steady", TOGETHER.update, now)
	guard("enemies", FOE.update, now)
	guard("stuns and knockback", COMBAT.more, now)
	guard("modern HUD", HUD.update, now, gMenuOpen and not PHONE.up() or PHOTO.on() or BM.busy ~= nil)
	guard("weapon wheel", WHEEL.update, now, BM.free() and not gMenuOpen and not BM.busy and not PHONE.busy() and not PHOTO.on() and not yes(PlayerIsInAnyVehicle)
		and not yes(IsTypingActive) and not FIGHT.lesson() and not LOCK.on() and not COMBAT.aiming())
end
local function drawLife(now)
	if not gMenuOpen then
		guard("fight club bars", CLUB.draw)
		guard("delivery clock", JOBS.draw, now)
		guard("race clock", EXTRA.draw, now)
		guard("modern HUD", HUD.draw, now)
		guard("weapon wheel", WHEEL.draw)
		guard("phone", PHONE.draw, now)
		if not PHOTO.on() then guard("combo counter", FIGHT.draw, now) guard("practice", TRAIN.draw, now) end
	end
	if PHONE.up() then guard("modern HUD", HUD.draw, now) end -- the world goes on behind the phone
	guard("photo mode", PHOTO.draw)
	guard("messages", UI.drawToasts)
end
WP.hook() -- before any mission starts, so its objectives and markers are seen
function main()
	while not SystemIsReady() do
		Wait(0)
	end
	gSave = saveTable()
	loadSettings()
	pcall(writePadFile)
	local okn, errn = pcall(NavInit)
	if not okn then PrintError("BullyModern map data: " .. tostring(errn)) end
	guard("loading the waypoint", WP.loadSave)
	guard("loading the unlocks", UNLOCK.loadSave)
	guard("loading My style", EXTRA.newSave)
	OPTIONS.newSave()
	CreateThread(NavThread)
	local lastSaveTable = gSave
	applyLetterbox()
	local holdStart = nil

	CreateDrawingThread(function()
		while true do
			gWin.beat = GetSystemTimer() -- tells the title screen's menu that a game is running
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
		if gMirror and not gMenuOpen then BM_Mirror() end
		local current = saveTable()
		if current ~= lastSaveTable then
			gSave, lastSaveTable = current, current
			loadSettings()
			guard("loading the waypoint", WP.loadSave)
			guard("loading the unlocks", UNLOCK.loadSave)
			guard("a new save", newSave)
			pcall(writePadFile)
			applyLetterbox()
		end

		if gMenuOpen then
			if gMenuMode == "phone" then updateMenu() end
		elseif inFreeRoam() and not PHOTO.on() then
			if IsKeyBeingPressed(S.menu_key) then
				openMenu("phone")
			elseif IsButtonPressed(S.menu_button, 0) and not TOGETHER.held() then
				holdStart = holdStart or now
				if now - holdStart >= S.menu_hold_ms then
					holdStart = nil
					openMenu("phone")
				end
			else
				holdStart = nil
			end
		end

		if not gMenuOpen and not PHOTO.on() and inFreeRoam() and IsKeyBeingPressed(S.fp_key) then
			setFirstPerson(not S.first_person)
		end
		if SystemIsReady() and not AreaIsLoading() then
			guard("systems", updateSystems, now)
			local okc, errc = pcall(updateCheats, now)
			if not okc then PrintError("BullyModern cheats: " .. tostring(errc)) end
			BM.sync()
			guard("fighting styles", FIGHT.update, now)
			guard("garage", GARAGE.update, now) -- before street life, which applies the tuning
			guard("street life", STREET.update, now)
			updateLife(now)
			guard("field of view", updateFov)
			guard("sticks", updateSticks)
			local okw, errw = pcall(WP.update, now)
			if okw and not PHOTO.on() then okw, errw = pcall(WP.draw, now) end
			if not okw and errw ~= gWpError then
				gWpError = errw
				PrintError("BullyModern waypoint: " .. tostring(errw))
			end
		end
		guard("targeting", FIGHT.watch, now)
		local okfp, errfp = pcall(fpUpdate)
		if not okfp then
			PrintError("BullyModern first person: " .. tostring(errfp))
			storeSetting("first_person", false)
			FPV.stop()
		end
		guard("HUD", drawHud)
		guard("speedometer", BM.drawSpeedo)
		drawLife(now)
		Wait(0)
	end
end
