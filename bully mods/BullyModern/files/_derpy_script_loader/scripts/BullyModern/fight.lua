-- BULLY MODERN - fighting styles
-- Jimmy keeps his own moves; only his punches at a target are replaced, by moves of the game's other fighters.
-- Tap attack for a combo, hold it for a heavy move. The game's own punch winds up while the button is held, so the
-- new move starts when it is let go (or has been held long enough).

local try, notify = BM.try, BM.notify
local yes, within, onGround, normal, GRAB = BM.yes, BM.within, BM.onGround, BM.normal, BM.GRAB

-- Fighting styles, made of the game's own fighters' moves (nothing from another mod). "Brawler" is what Jimmy starts with.
-- groups: the animations to load. Moves are {action tree, node, ms until the next move may follow}; nodes are below
-- Offense/ unless the fourth value is "/". light = one per tap, the last of them ends the combo; heavy = hold the button;
-- ground = target is lying down; reach = the taps only hit this close (metres), further away Jimmy's own punch goes on.
-- Most fighter moves wait for an "ActionRequest" that only computer-controlled fighters get, and never start for Jimmy.
-- All moves here were played, timed and seen to hit someone (standing moves) in the PC game; the Vita has the same fighter files.
local STYLES = {
	{name = "Brawler", groups = {"G_Striker", "Russell"},
		light = {{"G_Melee_A", "Short/Strikes/LightAttacks/RightHook", 510}, {"BOSS_Russell", "Short/Strikes/LightAttacks/OverHand", 510},
			{"G_Ranged_A", "Medium/Strikes/HeavyAttacks/HeavyKnee", 1000}},
		heavy = {"G_Striker_A", "Medium/Strikes/HeavyAttack/KickThrust", 1100}, ground = {"G_Striker_A", "GroundAttack/GroundPunch", 1150}},
	{name = "Boxer (Derby)", groups = {"Boxing"}, reach = 1.2,
		light = {{"BoxingPlayer", "EvadeBank/Evades/EvadeAttacks/LeftCharge", 450, "/"}, {"BoxingPlayer", "EvadeBank/Evades/EvadeAttacks/RightCharge", 460, "/"},
			{"BoxingPlayer", "Attacks/BoxingAttacks/LightAttacks/Right2/Release/Unblockable/Heavy1", 760, "/"}},
		heavy = {"BoxingPlayer", "EvadeBank/Evades/EvadeAttacks/BackCharge", 860, "/"}},
	{name = "Greaser (Johnny)", groups = {"G_Striker"},
		light = {{"G_Melee_A", "Short/Strikes/LightAttacks/RightHook", 510}, {"G_Melee_A", "Short/Strikes/HeavyAttacks/MidKick", 720},
			{"G_Striker_A", "Medium/Strikes/HeavyAttack/KickThrust", 1100}},
		heavy = {"G_Ranged_A", "Medium/Strikes/HeavyAttacks/HeavyKnee", 1000}, ground = {"G_Striker_A", "GroundAttack/GroundPunch", 1150}},
	{name = "Bully (Russell)", groups = {"B_Striker", "Russell"},
		light = {{"B_Striker_A", "Short/Strikes/LightAttacks/WindMill_R", 500}, {"B_Striker_A", "Short/Strikes/HeavyAttacks/SwingPunch/SwingPunch_R", 480},
			{"BOSS_Russell", "Short/Strikes/HeavyAttacks/HammerStrike_L", 950}},
		heavy = {"BOSS_Russell", "Short/Strikes/Unblockable/DoubleAxeHandle", 1340}, ground = {"BOSS_Russell", "GroundAttack/GroundStomp1", 900}},
	{name = "Jock", groups = {"B_Striker", "Russell"},
		light = {{"BOSS_Russell", "Short/Strikes/LightAttacks/OverHand", 510}, {"B_Striker_A", "Short/Strikes/HeavyAttacks/GutKick/GutKick_R", 670},
			{"BOSS_Darby", "RunningAttacks/HeavyAttacks", 1050}},
		heavy = {"Russell_102", "Short/Medium/RisingAttacks", 1250}, ground = {"BOSS_Russell", "GroundAttack/GroundStomp1", 900}},
	{name = "Dropout", groups = {"B_Striker", "G_Striker"}, reach = 1.2,
		light = {{"CV_Male_A", "Short/LightAttacks/SloppyJab", 360}, {"B_Striker_A", "Short/Strikes/HeavyAttacks/SwingPunch/SwingPunch_R", 480},
			{"B_Striker_A", "Short/Strikes/HeavyAttacks/GutKick/GutKick_R", 1040}},
		heavy = {"G_Striker_A", "Medium/Strikes/HeavyAttack/KickThrust", 1100}, ground = {"G_Striker_A", "GroundAttack/GroundPunch", 1150}},
	{name = "Gary", groups = {"Nemesis"}, reach = 1.2,
		light = {{"Nemesis", "Short/Strikes/HeavyAttacks/HeavyPunch1/Release", 320}, {"Nemesis", "Short/Strikes/HeavyAttacks/HeavyPunch2/Release", 330},
			{"Nemesis", "Medium/Strikes/LightAttacks/OverHandR/HeavyAttacks/Knee/Release", 800}},
		heavy = {"Nemesis", "Medium/Strikes/HeavyAttacks/JackieKick", 950},
		ground = {"Nemesis", "GroundAttacks/GroundAttacks/LightAttacks/GroundStomp", 880}},
	{name = "Jimmy (original)"},
}

FIGHT = {}
local F = {step = 0, next = 0, last = 0}
local ATTACK, HOLD_MS = 6, 300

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
	F.ready, F.style, F.step, F.queued = false, st, 0, nil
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
local function canFight()
	if not F.ready or yes(PlayerIsInAnyVehicle) or yes(MinigameIsActive) then return false end
	if yes(MissionActive) and (not S.fight_missions or lesson()) then return false end
	local ok, w = try(PedGetWeapon, gPlayer)
	if not ok or w ~= -1 then return false end
	return not onGround(gPlayer) and not yes(PedIsPlaying, gPlayer, "/Global/HitTree", true) and not yes(PedIsPlaying, gPlayer, GRAB, true)
		and not yes(PedIsPlaying, gPlayer, "/Global/BoxingPlayer", true) and not yes(PedIsPlaying, gPlayer, "/Global/WrestlingACT", true)
end
local function opponent()
	local ok, p = try(PedGetTargetPed, gPlayer)
	if not ok or type(p) ~= "number" or p < 0 or p == gPlayer or not yes(PedIsValid, p) or yes(PedIsDead, p) or yes(PedIsInAnyVehicle, p) then return nil end
	local x, y = PlayerGetPosXYZ()
	if within(p, 2.3, x, y) then return p end
end
local function strike(now, heavy)
	local st, p = F.style, opponent()
	if not p or not canFight() then F.step = 0 return end -- the game's own punch goes on
	local mv
	if onGround(p) then
		mv, F.step = st.ground, 0
	elseif heavy then
		mv, F.step = st.heavy, 0
	else
		if st.reach then
			local x, y = PlayerGetPosXYZ()
			if not within(p, st.reach, x, y) then F.step = 0 return end
		end
		if now - F.last > 1300 or F.step >= table.getn(st.light) then F.step = 0 end
		F.step = F.step + 1
		mv = st.light[F.step]
	end
	if not mv then return end
	try(PedSetActionNode, gPlayer, "/Global/" .. mv[1] .. (mv[4] or "/Offense/") .. mv[2], "Act/Anim/" .. mv[1] .. ".act")
	F.last, F.next, F.tree, F.stuck = now, now + mv[3], mv[1], now + mv[3] + 1500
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
	if F.stuck and now > F.stuck then -- a move that never ended by itself
		F.stuck = nil
		if yes(PedIsPlaying, gPlayer, "/Global/" .. F.tree, true) then normal() end
	end
	if gMenuOpen or not st.light or yes(IsGamePaused) then F.down, F.queued = nil, nil return end
	if yes(IsButtonPressed, ATTACK, 0) then
		if not F.down then F.down, F.used = now, false end
		if not F.used and now - F.down >= HOLD_MS then F.used, F.queued, F.queuedT = true, "heavy", now end
	elseif F.down then
		if not F.used then F.queued, F.queuedT = "light", now end
		F.down = nil
	end
	if F.queued and now >= F.next then
		local kind = F.queued
		F.queued = nil
		if now - F.queuedT < 500 then strike(now, kind == "heavy") end -- a press from longer ago is forgotten
	end
end
