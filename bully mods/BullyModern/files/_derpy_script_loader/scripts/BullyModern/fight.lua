-- BULLY MODERN - fighting styles
-- Jimmy keeps his own moves; only his punches at a target are replaced, by moves of the game's other fighters.
-- The styles and how the moves are done: combat.lua, the same file as on the Vita.

local try, notify = BM.try, BM.notify
local yes, within, onGround, normal, GRAB = BM.yes, BM.within, BM.onGround, BM.normal, BM.GRAB

local STYLES = COMBAT.STYLES
FIGHT = {}
local F = {}
local ATTACK = 6

function FIGHT.names()
	local t = {}
	for _, st in ipairs(STYLES) do table.insert(t, st.name) end
	return t
end
local function current()
	if F.style and F.style.name == S.fight_style then return F.style end
	-- by the first word: a name from config.txt may come without the rest
	local _, _, word = string.find(S.fight_style, "^%s*(%a+)")
	local found = STYLES[1]
	for _, st in ipairs(STYLES) do if word and string.find(st.name, "^" .. word) then found = st end end
	S.fight_style = found.name
	return found
end
-- in its own thread: the game stops for a moment for a group that is not in memory yet
-- (it keeps at most 16 groups for one script; repeats do not count)
local function loadStyle(st)
	F.ready, F.style = false, st
	COMBAT.use(st)
	if not st.light then return end
	CreateThread(function()
		local groups = {}
		for _, g in ipairs(st.groups) do table.insert(groups, g) end
		for _, g in ipairs(COMBAT.GROUPS) do table.insert(groups, g) end
		for _, g in ipairs(groups) do
			if F.style ~= st then return end
			try(LoadAnimationGroup, g)
			Wait(50)
		end
		if F.style == st then F.ready = true end
	end)
end
-- lessons wait for Jimmy's own moves: the first fights of the game, the hobo's and the wrestling class
local LESSONS = {"1_02", "C_Wrestling_1", "C_Wrestling_2", "C_Wrestling_3", "C_Wrestling_4", "C_Wrestling_5"}
for i = 1, 17 do table.insert(LESSONS, (i < 10 and "1_06_0" or "1_06_") .. i) end
local function lesson()
	for _, m in ipairs(LESSONS) do if yes(MissionActiveSpecific, m) then return true end end
	return false
end
FIGHT.lesson = lesson
local function allowed()
	if not F.ready or yes(PlayerIsInAnyVehicle) or yes(MinigameIsActive) then return false end
	if yes(MissionActive) and (not S.fight_missions or lesson()) then return false end
	local ok, w = try(PedGetWeapon, gPlayer)
	return ok and w == -1
end
local function canFight()
	if not allowed() then return false end
	return not onGround(gPlayer) and not yes(PedIsPlaying, gPlayer, "/Global/HitTree", true) and not yes(PedIsPlaying, gPlayer, GRAB, true)
		and (COMBAT.tree() == "BoxingPlayer" or not yes(PedIsPlaying, gPlayer, "/Global/BoxingPlayer", true)) and not yes(PedIsPlaying, gPlayer, "/Global/WrestlingACT", true)
end
-- advanced targeting. Some missions and classes take the buttons away themselves; those keep the game's own controls
local OWN_LOCK = {"1_02B", "1_09", "1_E01", "3_01D", "4_06"}
local TARGET = 10
local function aim()
	if S.lk_on then if not LOCK.on() then return false end elseif not yes(IsButtonPressed, TARGET, 0) then return false end
	if not allowed() then return false end
	local ok, p = try(PedGetTargetPed, gPlayer)
	if not ok or type(p) ~= "number" or p < 0 or p == gPlayer or not yes(PedIsValid, p) or yes(PedIsDead, p) then return false end
	if yes(PedIsPlaying, gPlayer, "/Global/Actions/Grapples", true) then return false end -- held or holding: the game needs the buttons
	if yes(MissionActive) then -- people to talk to stay people to talk to
		for _, m in ipairs(OWN_LOCK) do if yes(MissionActiveSpecific, m) then return false end end
		if not yes(PedIsInCombat, p) and not yes(PedIsInCombat, gPlayer) then return false end
	end
	return true
end
-- lock-on (lock.lua): with any weapon, and in missions too, except in the ones with buttons of their own
LOCK.start({S = S, me = function() return gPlayer end, mine = function(p) return STREET.mine(p) end,
	hold = function() return yes(IsButtonPressed, TARGET, 0) end, click = function() return yes(IsButtonPressed, 15, 0) or yes(IsKeyPressed, "TAB") end,
	bare = function() local ok, w = try(PedGetWeapon, gPlayer) return ok and w == -1 end,
	can = function()
		if yes(PlayerIsInAnyVehicle) or yes(MinigameIsActive) or lesson() then return false end
		if yes(MissionActive) then for _, m in ipairs(OWN_LOCK) do if yes(MissionActiveSpecific, m) then return false end end end
		return not yes(PedIsPlaying, gPlayer, "/Global/Actions/Grapples", true)
	end})
local function flickAside(now) -- the right stick, while advanced targeting doesn't need it
	if not LOCK.target() or COMBAT.advanced() then F.centre = nil return end
	local ok, x = try(GetStickValue, 18, 0)
	if not ok or type(x) ~= "number" then return end
	if math.abs(x) < 0.35 then F.centre = true
	elseif math.abs(x) > 0.7 and F.centre then
		F.centre = nil
		if x > 0 then LOCK.flick(1) else LOCK.flick(-1) end
	end
end
local function drawLock()
	local m, hp, n = LOCK.info()
	if not m or PHOTO.on() then return end
	local r, g, b = UI.accent()
	local text = "LOCKED ON    " .. m .. " m"
	if LOCK.kept() then text = text .. "    press again to let go" end
	if n > 1 then text = text .. "    " .. n .. " opponents" end
	UI.text(text, 0.5, 0.052, 0.9, "C", r, g, b)
	UI.bar(0.42, 0.084, 0.16, 0.007, hp / 100, r, g, b)
end
local KEYS = {[0] = "LEFT", [1] = "RIGHT"}
COMBAT.start({aside = function(way) return LOCK.flick(way == "rl" and 1 or -1, true) end, aim = aim, advanced = function() return S.fight_advanced end, named = function() return S.fight_advanced end,
	switch = function()
		BM.store("fight_advanced", not S.fight_advanced)
		F.hintT = GetTimer()
		try(SoundPlay2D, "ButtonUp")
	end,
	button = function(id) return yes(IsButtonPressed, id, 0) or KEYS[id] and yes(IsKeyPressed, KEYS[id]) or false end,
	lock = function(on) -- everything but Square, Triangle, Circle, Cross, D-pad left/right and the right stick
		if on then try(PlayerLockButtonInputsExcept, true, 2, 3, 4, 5, 10, 11, 12, 13, 14, 15, 16, 17, 24) else try(PlayerLockButtonInputsExcept, false) end
	end,
	threat = function(now) return S.st_guard == "Off" and S.st_dodge and STREET.threat(now) end,
	me = function() return gPlayer end, can = canFight, onGround = onGround, normal = normal, notify = notify,
	attack = function() return yes(IsButtonPressed, ATTACK, 0) end, missions = function() return yes(MissionActive) end,
	flow = function() return S.fight_combo or TRAIN.on() end,
	auto = function()
		if TRAIN.on() and not TRAIN.free() then return "Off" end -- there he has to do it himself
		return S.fight_auto
	end,
	pick = function() return S.fight_pick end,
	dash = function() if S.lk_dash and LOCK.target() then return 7 end end,
	partner = function() return TRAIN.partner() end, landed = function(id) TRAIN.landed(id) end,
	comboEnd = function(n, dmg)
		FIGHT.last = {n = n, dmg = dmg, t = GetTimer()}
		TRAIN.ended()
		if n < 4 or gSave == nil or TRAIN.on() then return end
		local old = LIFE.stat("combo")
		LIFE.earn(math.min(n, 30) * 2)
		if LIFE.best("combo", n) and old > 0 then UI.toast("NEW BEST COMBO", n .. " hits, " .. dmg .. " damage", "gold") end
	end})

-- the counter: at the left, above the minimap
local RANKS = {{3, "Nice"}, {5, "Great"}, {8, "Brutal"}, {12, "Savage"}, {16, "Unstoppable"}}
local function drawAim(now)
	if not COMBAT.aiming() then F.aimT = nil return end
	F.aimT = F.aimT or now
	if now - (F.hintT or 0) > 2500 and not S.fight_hints then return end
	local adv = S.fight_advanced
	local r, g, b = UI.accent()
	local title, line = "VANILLA TARGETING", "D-pad left / right: advanced targeting"
	if adv then
		title, line = "ADVANCED TARGETING", "Square light    Triangle heavy    Circle special    X jump    Right stick: flick for specials    D-pad left / right: vanilla"
		if not BM.usingPad() then line = "Arrow left / right: vanilla targeting" end
	elseif not BM.usingPad() then line = "Arrow left / right: advanced targeting" end
	if S.button_icons == "Xbox" and adv and BM.usingPad() then line = "X light    Y heavy    B special    A jump    Right stick: flick for specials    D-pad left / right: vanilla" end
	UI.text(title, 0.5, 0.895, 0.9, "C", r, g, b)
	UI.text(line, 0.5, 0.927, 0.75, "C", 225, 228, 235)
end
function FIGHT.draw(now)
	drawAim(now)
	drawLock()
	if not S.fight_counter then return end
	local c, ms = COMBAT.combo()
	local left = 1
	if c then left = 1 - (now - c.t) / ms
	else
		c = FIGHT.last -- stays for a moment
		if not c or now - c.t > 900 then return end
		left = 0
	end
	if c.n < 2 then return end
	local a = 255
	if left == 0 then a = math.floor(255 * (1 - (now - c.t) / 900)) end
	local r, g, b = UI.accent()
	local size = 2.6
	if left > 0 and now - c.t < 120 then size = 3.1 end -- jumps with every hit
	local x = 0.077
	if c.n > 9 then x = 0.102 end
	UI.text(tostring(c.n), 0.045, 0.36, size, "L", r, g, b, a)
	UI.text("HITS", x, 0.372, 1, "L", 255, 255, 255, a)
	UI.text(c.dmg >= 1 and math.floor(c.dmg) .. " damage" or "", x, 0.402, 0.8, "L", 200, 206, 216, a)
	local word
	for _, k in ipairs(RANKS) do if c.n >= k[1] then word = k[2] end end
	if c.label and now - c.labelT < 900 then word = c.label end
	if word then UI.text(word, 0.045, 0.445, 1.2, "L", r, g, b, a) end
	if left > 0 then UI.bar(0.045, 0.485, 0.11, 0.004, left, r, g, b) end
end

-- the closet in the dorm or a hideout: its marker is the point CM_Corona of the interior that is loaded
local function closetPoint() return GetPointList(POINTLIST._CM_CORONA) end
local function atCloset()
	if AreaGetVisible() == 0 or yes(MissionActive) then return false end
	local ok, x, y, z = pcall(closetPoint)
	if not ok or type(x) ~= "number" or type(y) ~= "number" then return false end
	local px, py, pz = PlayerGetPosXYZ()
	return (px - x) * (px - x) + (py - y) * (py - y) < 4 and math.abs(pz - (z or pz)) < 3
end

function FIGHT.update(now)
	if gSave == nil then return end
	local st = current()
	-- at the start, after a change, and after a pause (loading) in which the game may have dropped the animations
	if st ~= F.style or not F.seen or now - F.seen > 3000 then loadStyle(st) end
	F.seen = now
	if now >= (F.lookT or 0) then
		F.lookT = now + 500
		local at = atCloset()
		if at and not FIGHT.closet and not gMenuOpen then notify("Phone menu here: change fighting style") end
		FIGHT.closet = at
	end
	local off = gMenuOpen or PHOTO.on() or yes(IsGamePaused)
	LOCK.update(now, off)
	if not off then flickAside(now) end
	COMBAT.update(now, off)
	FIGHT.beat = now
end
-- whatever happens, the buttons never stay taken: no update for a moment (loading, an error) gives them back
function FIGHT.watch(now) if FIGHT.beat and (now - FIGHT.beat > 300 or now < FIGHT.beat) then FIGHT.beat = nil COMBAT.release() LOCK.release() end end
