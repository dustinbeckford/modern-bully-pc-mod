-- BULLY MODERN - combo practice: an empty warehouse, an opponent who can take anything, and a list of combos to learn.
-- Jimmy's moves report what landed (combat.lua, E.landed); a combo is done when its blows land in the right order.

TRAIN = {behave = "Stand still"}
local try, yes, notify = BM.try, BM.yes, BM.notify
TRAIN.BEHAVE = {"Stand still", "Fight back", "Mokujin"} -- Mokujin: fights with the moves of another fighter every round (level.lua)
local CAST = {99, 85, 146, 17} -- Mokujin: whose own moves foe.lua knows; the next one if it doesn't

function TRAIN.how(id) return COMBAT.how(COMBAT.find(S.fight_style), id) end
function TRAIN.list() return COMBAT.list(COMBAT.find(S.fight_style)) end
local function key(t) return S.fight_style .. "/" .. t[1] end
local function cleared()
	local d = LIFE.data()
	if type(d.trials) ~= "table" then d.trials = {} end
	return d.trials
end
function TRAIN.done(t) return cleared()[key(t)] end
function TRAIN.count()
	local n, l = 0, TRAIN.list()
	for _, t in ipairs(l) do if TRAIN.done(t) then n = n + 1 end end
	return n, table.getn(l)
end

local T = {}
function TRAIN.on() return T.on end
function TRAIN.partner() return T.on and T.ped or nil end
function TRAIN.free() return T.on and T.n == 0 end -- no list: auto combo may be used as well
local function steps(t) local s = {} for i = 2, table.getn(t) do table.insert(s, t[i]) end return s end
function TRAIN.pick(n)
	local l = TRAIN.list()
	local all = table.getn(l)
	if n < 0 then n = all elseif n > all then n = 0 end
	T.n, T.trial, T.at, T.ok, T.demo, T.fail = n, l[n], 0, nil, nil, nil
	if T.trial then T.steps = steps(T.trial) end
	COMBAT.stop()
end
local function beside() -- both back to their places, face to face
	local r = CLUB.RING
	PlayerSetPosXYZ(r.x, r.y, r.z)
	try(PedSetPosXYZ, T.ped, r.x + 1.3, r.y, r.z)
	try(PedFaceObjectNow, gPlayer, T.ped, 2)
	try(PedFaceObjectNow, T.ped, gPlayer, 3)
end
function TRAIN.demonstrate()
	if not T.on or not T.trial then return end
	TRAIN.pick(T.n)
	beside()
	T.demo = GetTimer() + 500
	T.showing = true
end
-- from combat.lua: a blow landed
function TRAIN.landed(id)
	if not T.on or not T.trial or T.ok then return end
	T.fail = nil
	if T.steps[T.at + 1] == id then T.at = T.at + 1
	elseif T.steps[1] == id then T.at = 1
	else
		if T.at > 0 then T.fail = GetTimer() end
		T.at = 0
	end
	if T.at < table.getn(T.steps) then return end
	T.ok = GetTimer()
	if T.showing then return end
	try(SoundPlay2D, "RightAnswer")
	local c = cleared()
	if not c[key(T.trial)] then
		c[key(T.trial)] = true
		LIFE.earn(15)
		local n, all = TRAIN.count()
		if n == all then UI.toast("All combos learned", S.fight_style, "gold") LIFE.earn(150) end
	end
end
function TRAIN.ended() -- the combo is over
	if not T.on or not T.trial or T.ok then return end
	if T.at > 0 then T.fail = GetTimer() end
	T.at = 0
	if T.showing then T.showing = nil end
end

local function beginMoku()
	T.came, T.known = GetTimer(), nil
	MOKUJIN.start({ped = function() return T.ped end, again = beside, shout = function(a, b, ms) FIGHT.shout(a, b, ms) end})
end
local function calm(p)
	if TRAIN.behave == "Mokujin" then
		if not MOKUJIN.on() then T.still = nil TRAIN.pick(0) beginMoku() end
		return
	elseif MOKUJIN.on() then
		MOKUJIN.stop()
		T.still = nil
		try(PedSetMinHealth, p, 0)
		try(PedSetMaxHealth, p, 5000)
		try(PedSetHealth, p, 5000)
	end
	local still = TRAIN.behave ~= "Fight back"
	if T.still == still then return end
	T.still = still
	try(PedIgnoreStimuli, p, still)
	try(PedSetStationary, p, still)
	if still then try(PedClearObjectives, p) else try(PedSetPedToTypeAttitude, p, 13, 0) try(PedAttack, p, gPlayer, 3) end
end
local function bring()
	local r = CLUB.RING
	T.ped = CLUB.pedAt(CAST[T.cast or 1], r.x + 1.3, r.y)
	if not T.ped then return false end
	try(PedClearAllWeapons, T.ped)
	try(PedSetMaxHealth, T.ped, 5000)
	try(PedSetHealth, T.ped, 5000)
	T.still = nil
	return true
end
local function far(p)
	local ok, a, b = try(PedGetPosXYZ, p)
	local x, y = PlayerGetPosXYZ()
	return not ok or not a or (a - x) * (a - x) + (b - y) * (b - y) > 36
end
function TRAIN.start(n)
	if (n or 0) > 0 and TRAIN.behave == "Mokujin" then TRAIN.behave = "Stand still" end -- a combo to learn needs somebody who stands still
	if T.on then TRAIN.pick(n or 0) closeMenu() return end
	if table.getn(TRAIN.list()) == 0 then notify("Choose another fighting style first") return end
	CLUB.run(function()
		PlayerSetPosXYZ(CLUB.RING.x, CLUB.RING.y, CLUB.RING.z)
		try(PedSetWeapon, gPlayer, -1, 0)
		if not bring() then notify("Nobody to practise with") return end
		T.on, T.style, T.adv = true, S.fight_style, S.fight_advanced
		TRAIN.pick(n or 0)
		beside()
		try(PedSetMinHealth, gPlayer, 12)
		local slow = 0
		while T.on and not CLUB.quitting() and AreaGetVisible() == 54 do
			Wait(0)
			CLUB.alive()
			local now = GetTimer()
			if now > slow then
				slow = now + 400
				if not yes(PedIsValid, T.ped) or yes(PedIsDead, T.ped) then
					CLUB.remove(T.ped)
					if not bring() then break end
				end
				calm(T.ped)
				if MOKUJIN.on() then
					if (PlayerGetPunishmentPoints() or 0) > 0 then PlayerSetPunishmentPoints(0) end
					if far(T.ped) and not gMenuOpen then beside() end
					if STREET.treeOf(T.ped, now) then T.known = true
					elseif not T.known and now - T.came > 6000 and CAST[(T.cast or 1) + 1] then -- nobody knows his moves: somebody else
						T.cast = (T.cast or 1) + 1
						MOKUJIN.stop()
						CLUB.remove(T.ped)
						if not bring() then break end
					end
				elseif not COMBAT.combo() then
					try(PedSetHealth, T.ped, 5000)
					local ok, max = try(PedGetMaxHealth, gPlayer)
					if ok and max then PlayerSetHealth(max) end
					if (PlayerGetPunishmentPoints() or 0) > 0 then PlayerSetPunishmentPoints(0) end
					if far(T.ped) and not gMenuOpen then beside() end
				end
			end
			if not gMenuOpen then MOKUJIN.update(now) end
			if T.demo and now > T.demo and not gMenuOpen then
				T.demo = nil
				COMBAT.play(T.steps)
			end
			if T.ok and now - T.ok > 1700 then
				if T.showing then T.showing = nil TRAIN.pick(T.n) elseif T.n < table.getn(TRAIN.list()) then TRAIN.pick(T.n + 1) else TRAIN.pick(0) end
			end
			if not gMenuOpen then
				if T.style ~= S.fight_style or T.adv ~= S.fight_advanced then T.style, T.adv = S.fight_style, S.fight_advanced if T.trial then TRAIN.pick(1) end end
				local l, r = BM.pressed(0, "LEFT"), BM.pressed(1, "RIGHT")
				if COMBAT.aiming() then l, r = nil, nil end -- there they change the targeting
				if MOKUJIN.on() then if l or r then MOKUJIN.skip() end
				elseif l then TRAIN.pick(T.n - 1) elseif r then TRAIN.pick(T.n + 1) elseif BM.pressed(2, "UP") and not (COMBAT.aiming() and FIGHT.guarding()) then TRAIN.demonstrate() end
			end
		end
		MOKUJIN.stop()
		CLUB.remove(T.ped)
		COMBAT.stop()
		T = {}
	end, true)
end
function TRAIN.stop() T.on = nil closeMenu() end
function TRAIN.reset() MOKUJIN.stop() T = {} end
function TRAIN.mokujin() TRAIN.behave = "Mokujin" TRAIN.start(0) end

function TRAIN.draw(now)
	if not T.on then return end
	local ar, ag, ab = UI.accent()
	local x, y, w = 0.715, 0.2, 0.245
	local n = 0
	if T.trial then n = table.getn(T.steps) end
	local row = 0.036
	local h = 0.085 + n * row
	if not T.trial then h = 0.125 end
	DrawRectangle(x, y, w, h, 10, 12, 18, 205)
	DrawRectangle(x, y, w, 0.003, ar, ag, ab, 255)
	local pad = BM.usingPad()
	local all = table.getn(TRAIN.list())
	if MOKUJIN.on() then
		local won, lost, r = MOKUJIN.score()
		UI.text("MOKUJIN", x + 0.012, y + 0.014, 1.1, "L", ar, ag, ab)
		UI.text(won .. " : " .. lost, x + w - 0.012, y + 0.014, 1.1, "R", 255, 255, 255)
		UI.text("Round " .. r .. ", fights like " .. MOKUJIN.who(), x + 0.012, y + 0.052, 0.8, "L", 225, 228, 235, 255, w - 0.024)
		UI.text(pad and "D-pad left / right: another fighter" or "Left / right arrow: another fighter", x + 0.012, y + 0.092, 0.75, "L", 180, 186, 198)
		if S.fight_bars and not gMenuOpen then
			local max = BM.num(PedGetMaxHealth, gPlayer) or 200
			UI.fightBars(((PlayerGetHealth() or 0) - 12) / math.max(1, max - 12), {{part = MOKUJIN.health() / 100, name = "Mokujin"}})
		end
		return
	elseif not T.trial then
		UI.text("FREE PRACTICE", x + 0.012, y + 0.014, 1.1, "L", ar, ag, ab)
		UI.text("Try whatever you like.", x + 0.012, y + 0.052, 0.8, "L", 225, 228, 235)
		UI.text(pad and "D-pad right: the first of " .. all .. " combos" or "Right arrow: the first of " .. all .. " combos", x + 0.012, y + 0.082, 0.8, "L", 180, 186, 198, 255, w - 0.024)
	else
		UI.text(T.trial[1], x + 0.012, y + 0.014, 1.1, "L", ar, ag, ab, 255, w - 0.07)
		UI.text(T.n .. " / " .. all, x + w - 0.012, y + 0.018, 0.8, "R", 180, 186, 198)
		for i, id in ipairs(T.steps) do
			local how, name = TRAIN.how(id)
			local at = y + 0.058 + (i - 1) * row
			local r, g, b = 180, 186, 198
			if i <= T.at then r, g, b = 110, 225, 130
			elseif i == T.at + 1 then
				r, g, b = 255, 255, 255
				DrawRectangle(x + 0.006, at - 0.004, w - 0.012, row - 0.004, 255, 255, 255, 28)
			end
			UI.text(how, x + 0.012, at, 0.85, "L", r, g, b, 255, 0.115)
			UI.text(name, x + w - 0.012, at, 0.72, "R", r, g, b, 255, 0.108)
		end
		if T.ok and not T.showing then UI.text("DONE!", 0.5, 0.24, 3, "C", 110, 225, 130)
		elseif T.showing then UI.text("WATCH", 0.5, 0.24, 2, "C", ar, ag, ab)
		elseif T.fail and now - T.fail < 1200 then UI.text("Again!", 0.5, 0.24, 2, "C", 255, 120, 100) end
		if TRAIN.done(T.trial) then UI.text("Learned", x + w - 0.012, y + h - 0.024, 0.65, "R", 110, 225, 130) end
	end
	if S.fight_advanced then UI.text(pad and "L2: lock on" or "Target button: lock on", x + w, y + h + 0.036, 0.75, "R", ar, ag, ab) end
	UI.text(pad and "D-pad  left / right: combo    up: show me    hold down: menu" or "Arrows  left / right: combo    up: show me    " .. S.menu_key .. ": menu", x + w, y + h + 0.01, 0.7, "R", 200, 206, 216)
end
