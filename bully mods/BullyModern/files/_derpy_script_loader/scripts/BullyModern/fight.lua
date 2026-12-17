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
		for _, g in ipairs(st.groups) do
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
local function canFight()
	if not F.ready or yes(PlayerIsInAnyVehicle) or yes(MinigameIsActive) then return false end
	if yes(MissionActive) and (not S.fight_missions or lesson()) then return false end
	local ok, w = try(PedGetWeapon, gPlayer)
	if not ok or w ~= -1 then return false end
	return not onGround(gPlayer) and not yes(PedIsPlaying, gPlayer, "/Global/HitTree", true) and not yes(PedIsPlaying, gPlayer, GRAB, true)
		and (COMBAT.tree() == "BoxingPlayer" or not yes(PedIsPlaying, gPlayer, "/Global/BoxingPlayer", true)) and not yes(PedIsPlaying, gPlayer, "/Global/WrestlingACT", true)
end
COMBAT.start({me = function() return gPlayer end, can = canFight, onGround = onGround, normal = normal, notify = notify,
	attack = function() return yes(IsButtonPressed, ATTACK, 0) end, missions = function() return yes(MissionActive) end})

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
	COMBAT.update(now, gMenuOpen or BM.busy or yes(IsGamePaused))
end
