-- BULLY MODERN - fighting styles: the moves and how they are done. The same file runs on the PC and on the PS Vita
-- (Lua 5.0, no text functions). Nothing in here waits; what differs between the two comes in through COMBAT.start(env):
-- me() can() attack() onGround(p) normal() notify(s) missions() = true while the game's own mission runs.
-- Tap attack for a combo, hold it for a heavy move. The game's own punch winds up while the button is held, so the
-- new move starts when it is let go (or has been held long enough).
COMBAT = {}
-- Fighting styles, made of the game's own fighters' moves (nothing from another mod). "Brawler" is what Jimmy starts with.
-- groups: the animations to load. Moves are {action tree, node, ms until the next move may follow}; nodes are below
-- Offense/ unless the fourth value is "/". light = one per tap, the last of them ends the combo; heavy = hold the button;
-- ground = target is lying down; reach = how close (metres) the taps have to be to hit: Jimmy steps in first.
-- special = moves that need the stick as well, see COMBAT.update; a fifth value there is the ms until the blow lands.
-- Most fighter moves wait for an "ActionRequest" that only computer-controlled fighters get, and never start for Jimmy.
-- All moves here were played, timed and seen to hit someone (standing moves) in the PC game; the Vita has the same fighter files.
COMBAT.STYLES = {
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
	-- Kazuya Mishima's way of fighting, with inputs and strength after his moves in Smash Bros. Ultimate (startup, damage
	-- and what the electric does); the movements are the closest ones Bully's own fighters have.
	{name = "Mishima (Kazuya)", groups = {"Boxing", "P_Striker", "Nemesis", "G_Striker"}, reach = 1.2,
		light = {{"BoxingPlayer", "EvadeBank/Evades/EvadeAttacks/LeftCharge", 330, "/"}, {"BoxingPlayer", "EvadeBank/Evades/EvadeAttacks/RightCharge", 360, "/"},
			{"BoxingPlayer", "Attacks/BoxingAttacks/LightAttacks/Right2/Release/Unblockable/Heavy1", 760, "/"}},
		heavy = {"BoxingPlayer", "Attacks/BoxingAttacks/LightAttacks/Right4/Release/Unblockable/Heavy1", 1000, "/", 420, act = "crumple", hurt = 8},
		ground = {"G_Striker_A", "GroundAttack/GroundPunch", 1150},
		special = {
			wind = {"P_Striker_A", "Short/Strikes/HeavyAttacks/UpperCut", 700, nil, 260, act = "launch", hurt = 9},
			electric = {"P_Striker_A", "Short/Strikes/HeavyAttacks/UpperCut", 600, nil, 260, act = "launch", hurt = 13, spark = true, say = "Electric Wind God Fist"},
			demon = {"G_Melee_A", "Short/Strikes/HeavyAttacks/MidKick", 560, nil, 300, act = "trip", hurt = 5, follow = "hook"},
			hook = {"BoxingPlayer", "Attacks/BoxingAttacks/LightAttacks/Right2/Release/Unblockable/Heavy1", 760, "/", 300, act = "fall", hurt = 10},
			sweep = {"G_Melee_A", "Short/Strikes/HeavyAttacks/MidKick", 720, nil, 300, act = "trip", hurt = 6},
			tomb = {"P_Striker_A", "Short/Strikes/HeavyAttacks/UpperCut", 800, nil, 260, act = "launch", hurt = 11},
			splits = {"G_Striker_A", "Medium/Strikes/HeavyAttack/KickThrust", 1100, nil, 420, act = "fall", hurt = 11},
			tornado = {"Nemesis", "Medium/Strikes/HeavyAttacks/JackieKick", 950, nil, 400, act = "fall", hurt = 9},
			air = {{"BoxingPlayer", "EvadeBank/Evades/EvadeAttacks/LeftCharge", 330, "/", 160, act = "launch", hurt = 2},
				{"BoxingPlayer", "EvadeBank/Evades/EvadeAttacks/RightCharge", 360, "/", 160, act = "launch", hurt = 2},
				{"Nemesis", "Medium/Strikes/HeavyAttacks/JackieKick", 950, nil, 330, act = "fall", hurt = 7}}}},
	{name = "Jimmy (original)"},
}

local E
local HOLD_MS = 300
local FAR, STEP_MS = 3, 170 -- how far away (metres) an opponent may be, and how long Jimmy takes to step in
local F = {step = 0, next = 0, last = 0, stickT = 0}
local HIT = "/Global/HitTree"
local REACT = {launch = "/Standing/Melee/Generic/Float/HEADUPPERCUT/front/Front_Float", trip = "/Standing/Melee/Generic/Leg/LEG_FRONT_L_FALL/front/front",
	fall = "/Standing/Melee/Generic/KNOCKDOWN/FRONTKNOCKDOWNHARD/front/front", crumple = "/Standing/Melee/Generic/Stunned/BODYSTUN/Stun/StunCycle/Stunned"}

local function try(f, ...)
	if type(f) ~= "function" then return false end
	return pcall(f, unpack(arg))
end
local function yes(f, ...)
	local ok, v = try(f, unpack(arg))
	return ok and v and v ~= 0
end
local function num(f, ...)
	local ok, v = try(f, unpack(arg))
	if ok and type(v) == "number" then return v end
end
local function plays(p, tree) return yes(PedIsPlaying, p, tree, true) end
local function distance(p)
	local ok, px, py, pz = try(PedGetPosXYZ, p)
	if not ok or not px then return 1000 end
	local x, y, z = PlayerGetPosXYZ()
	if z and pz and math.abs(pz - z) > 1.5 then return 1000 end
	return math.sqrt((px - x) * (px - x) + (py - y) * (py - y))
end
local function opponent()
	local p = num(PedGetTargetPed, E.me())
	if not p or p < 0 or p == E.me() or not yes(PedIsValid, p) or yes(PedIsDead, p) or yes(PedIsInAnyVehicle, p) then return nil end
	if distance(p) < FAR then return p end
end

-- stick: F.flick = when it was pushed out of the middle (not towards Jimmy), F.sy F.sx = where it is. Up is positive.
local function readStick(now)
	local x, y = num(GetStickValue, 16, 0) or 0, num(GetStickValue, 17, 0) or 0
	local out = x * x + y * y
	if out < 0.09 then F.centre = true
	elseif out > 0.3 and F.centre then
		F.centre = nil
		if y > -0.5 then F.flick = now end
	end
	F.sx, F.sy = x, y
end
-- which move of a style with special moves; nil = the normal combo
local function special(sp, press, heavy)
	local a = press.flick
	if a and press.t - a < 400 then -- a crouch dash
		if heavy then return sp.demon end
		if press.t - a <= 100 then return sp.electric end -- just in time
		return sp.wind
	end
	if press.y < -0.6 then
		if heavy then return sp.tomb end
		return sp.sweep
	end
	if heavy then
		if press.y > 0.6 then return sp.splits end
		if math.abs(press.x) > 0.6 then return sp.tornado end
	end
end
local function choose(st, p, now, heavy, press)
	local sp = st.special
	local air = F.air
	if air and (air.p ~= p or now > air.till) then air, F.air = nil, nil end
	if sp and air then -- still in the air after a launcher: up to three more blows
		air.n = air.n + 1
		F.step = 0
		return sp.air[air.n] or sp.air[3], true
	end
	if E.onGround(p) then F.step = 0 return st.ground end
	local mv = sp and special(sp, press, heavy)
	if mv then F.step = 0 return mv end
	if heavy then F.step = 0 return st.heavy end
	if now > F.last + 1300 or F.step >= table.getn(st.light) then F.step = 0 end
	F.step = F.step + 1
	return st.light[F.step]
end
local function node(mv) try(PedSetActionNode, E.me(), "/Global/" .. mv[1] .. (mv[4] or "/Offense/") .. mv[2], "Act/Anim/" .. mv[1] .. ".act") end
local function go(now)
	local s = F.start
	local mv = s.mv
	node(mv)
	F.start = nil
	F.last, F.next, F.tree, F.stuck = now, now + mv[3], mv[1], now + mv[3] + 1500
	F.check = {mv = mv, t = now + 70, n = 0}
	if mv.act then
		F.blow = {mv = mv, p = s.p, air = s.air, from = now + 80, t = now + mv[5], was = plays(s.p, HIT)}
		if mv.spark then F.hp, F.hpT = num(PlayerGetHealth), now + mv[5] end
	end
end
-- false = not now (the press stays in the queue for a moment)
local function strike(now, q)
	local p = opponent()
	if not p then F.step = 0 return true end -- nobody there: the game's own punch goes on
	if not E.can() then return false end
	local mv, air = choose(F.style, p, now, q.heavy, q)
	if not mv then return true end -- the game's own move goes on
	F.start = {mv = mv, p = p, air = air, t = now + STEP_MS, last = now}
	try(PedFaceObjectNow, E.me(), p, 2)
	return true
end
-- towards the opponent until the move can reach: locked on, Jimmy keeps a distance from which the moves hit nothing
local function stepIn(now)
	local s = F.start
	local want = F.style.reach or 1.4
	local d = distance(s.p)
	if not yes(PedIsValid, s.p) or d > FAR + 1 then F.start = nil return end
	if d <= want + 0.05 or now >= s.t or not E.can() then return go(now) end
	local part = math.min(d - want, 9 * (now - s.last) / 1000) / d
	s.last = now
	if part <= 0 then return end
	local ok, px, py = try(PedGetPosXYZ, s.p)
	if not ok or not px then return go(now) end
	local x, y, z = PlayerGetPosXYZ()
	try(PlayerSetPosSimple, x + (px - x) * part, y + (py - y) * part, z)
end
local function hurt(p, n)
	local hp, max = num(PlayerGetHealth), num(PedGetMaxHealth, E.me())
	if hp and max and hp < max * 0.3 then n = n * 1.5 end -- rage
	try(PedApplyDamage, p, n)
end
local function land(now)
	local b = F.blow
	local p, mv = b.p, b.mv
	F.blow = nil
	if not yes(PedIsValid, p) or yes(PedIsDead, p) or distance(p) > 2 or plays(E.me(), HIT) then return end
	if plays(p, HIT .. "/Standing/BlockHits") and not mv.spark then return end -- blocked; the electric goes through
	if mv.spark then
		local ok, x, y, z = try(PedGetPosXYZ, p)
		if ok and x then try(EffectCreate, "ElectricalSpark01", x, y, z + 1.1) try(EffectCreate, "ElectricalSpark01", x, y, z + 1.5) end
		try(SoundPlay2D, "ElectricSparks")
		if E.notify then E.notify(mv.say) end
	end
	hurt(p, mv.hurt)
	-- in missions people only react the way the game wants it: some of the bosses wait for certain hits
	if E.missions() or yes(PedIsDead, p) or (num(PedGetHealth, p) or 1) <= 0 then return end
	try(PedSetActionNode, p, HIT .. REACT[mv.act], "Act/HitTree.act")
	if mv.act == "launch" then
		local n = 0
		if b.air and F.air then n = F.air.n end
		F.air = {p = p, n = n, till = now + 1000}
	else F.air = nil end
	if mv.follow then F.start = {mv = F.style.special[mv.follow], p = p, t = now + 350, last = now, wait = now + 250} F.next = now + 900 end
end

function COMBAT.start(env) E = env end
function COMBAT.tree() return F.stuck and F.tree end -- the fighter whose move Jimmy is in right now
function COMBAT.find(name) for i, st in ipairs(COMBAT.STYLES) do if st.name == name then return st, i end end end
function COMBAT.use(st) F.style, F.step, F.queued, F.start, F.blow, F.air, F.check = st, 0, nil, nil, nil, nil, nil end
-- every frame; off = a menu is open or so
function COMBAT.update(now, off)
	if F.stuck and now > F.stuck then -- a move that never ended by itself
		F.stuck = nil
		if plays(E.me(), "/Global/" .. F.tree) then E.normal() end
	end
	if off or not F.style or not F.style.light then F.down, F.queued, F.start, F.blow, F.hp = nil, nil, nil, nil, nil return end
	readStick(now)
	if F.hp then -- the electric cannot be hit before it lands
		local hp = num(PlayerGetHealth)
		if hp and hp > 0 and hp < F.hp then try(PlayerSetHealth, F.hp) end
		if now > F.hpT then F.hp = nil end
	end
	if F.check and now >= F.check.t then -- locked on, the game's own punch may push the move aside: do it again
		local c = F.check
		if c.n >= 2 or plays(E.me(), "/Global/" .. c.mv[1]) or plays(E.me(), HIT) then F.check = nil
		else
			c.n, c.t = c.n + 1, now + 70
			node(c.mv)
			if F.blow then F.blow.t = F.blow.t + 70 end
		end
	end
	local b = F.blow
	if b and now >= b.from then
		local react = plays(b.p, HIT)
		if not react then b.was = false end
		if now >= b.t or (react and not b.was) then land(now) end
	end
	if E.attack() then
		if not F.down then F.down, F.used, F.press = now, false, {t = now, x = F.sx, y = F.sy, flick = F.flick} F.flick = nil end
		if not F.used and now - F.down >= HOLD_MS then F.used, F.queued = true, F.press F.queued.heavy, F.queued.at = true, now end
	elseif F.down then
		if not F.used then F.queued = F.press F.queued.at = now end
		F.down = nil
	end
	if F.start then
		if not F.start.wait or now >= F.start.wait then stepIn(now) end
	elseif F.queued and now >= F.next then
		-- a press from longer ago is forgotten
		if now - F.queued.at >= 500 or strike(now, F.queued) then F.queued = nil end
	end
end
