-- BULLY MODERN - things to do: the fight club in the warehouse, courier deliveries, and playing missions again.

CLUB = {}
JOBS = {}
REPLAY = {}
local try, yes, notify = BM.try, BM.yes, BM.notify

-- ============================================================ fight club
-- The door is the warehouse in the docks (interior 54). Fists only, no prefects, no police, and nobody gets expelled:
-- Jimmy's health is kept just above a knock-out, and that counts as a lost fight.
local DOOR = {"The Warehouse (fight club)", 195, -342.2, 2.1}
CLUB.DOOR = DOOR
local RING = {x = -625, y = -158, z = 0.2}
-- opponents: {model, name, factor on his own health}
CLUB.LADDER = {
	{title = "Rookie", prize = 1000, {72, "Ivan", 1}},
	{title = "Brawler", prize = 1500, {99, "Davis", 1.1}},
	{title = "Bruiser", prize = 2000, {22, "Hal", 1.1}},
	{title = "Contender", prize = 2500, {16, "Luis", 1.2}},
	{title = "Double trouble", prize = 3500, {31, "Tad", 1}, {34, "Justin", 1}},
	{title = "Heavy", prize = 4000, {29, "Norton", 1.3}},
	{title = "Outlaw", prize = 5000, {41, "Jerry", 1.2}, {43, "Leon", 1}},
	{title = "Contender for the belt", prize = 6500, {33, "Bif", 1.6}},
	{title = "Three on one", prize = 8000, {12, "Damon", 1}, {18, "Bo", 1}, {13, "Kirby", 1}},
	{title = "Champion", prize = 15000, {75, "Russell", 0.6}},
}
local CROWD = {73, 70, 139, 142, 71, 102, 147}
local EXTRAS = {{99, "Davis"}, {145, "Ethan"}, {146, "Wade"}, {28, "Ricky"}, {24, "Lefty"}, {45, "Henry"}, {42, "Otto"}, {15, "Dan"}, {17, "Casey"}, {32, "Chad"}, {35, "Bryce"}}
local C = {}
function CLUB.rank() return LIFE.data().club.rank or 0 end
function CLUB.title() local r = CLUB.LADDER[CLUB.rank()] return r and r.title or "Unknown" end
function CLUB.on() return C.on end

local function pedAt(m, x, y)
	try(PedRequestModel, m)
	for i = 1, 25 do
		local ok, p = try(PedCreateXYZ, m, x, y, RING.z)
		if ok and p and p ~= -1 and yes(PedIsValid, p) then return p end
		Wait(80)
	end
end
local function remove(p) if p and yes(PedIsValid, p) then try(PedDelete, p) end end
local function say(big, small, ms)
	C.beat = GetTimer()
	C.say = {big = big, small = small, t = GetTimer() + (ms or 1500)}
end
local function waitSay(big, small, ms) say(big, small, ms) Wait(ms) end

local function crowd()
	C.crowd = {}
	for i = 1, 7 do
		local a = i / 7 * 6.283
		local x, y = RING.x + math.cos(a) * 7, RING.y + math.sin(a) * 7
		local p = pedAt(CROWD[i], x, y)
		if p then
			table.insert(C.crowd, p)
			try(PedIgnoreStimuli, p, true)
			try(PedSetStationary, p, true)
			try(PedFaceHeading, p, math.mod(math.deg(a) + 90 + 720, 360), 0)
			try(PedSetCheering, p, true)
		end
	end
end
local function place()
	PlayerSetPosXYZ(RING.x, RING.y, RING.z)
	try(PedSetWeapon, gPlayer, -1, 0)
end
-- one fight; true when he wins
local function bout(title, foes, mate) -- mate = who fights on his side
	place()
	local okm, max = try(PedGetMaxHealth, gPlayer)
	PlayerSetHealth(okm and max or 200)
	try(PedSetMinHealth, gPlayer, 12)
	if mate then
		mate = pedAt(mate[3], RING.x - 0.5, RING.y + 1.8)
		C.mate, STREET.partner = mate, mate
		if mate then try(PedSetPedToTypeAttitude, mate, 13, 4) try(PedSetMinHealth, mate, 20) try(PedSetStationary, mate, true) end
	end
	C.foes = {}
	for i, f in ipairs(foes) do
		local p = pedAt(f[1], RING.x + 3.5, RING.y + (i - 1) * 1.6)
		if p then
			try(PedClearAllWeapons, p)
			local okh, hp = try(PedGetMaxHealth, p)
			hp = math.floor((okh and hp or 100) * (f[3] or 1))
			try(PedSetMaxHealth, p, hp)
			try(PedSetHealth, p, hp)
			try(PedSetPedToTypeAttitude, p, 13, 0)
			try(PedSetStationary, p, true)
			table.insert(C.foes, {ped = p, name = f[2], max = hp, hp = hp})
		end
	end
	if table.getn(C.foes) == 0 then say("No opponent showed up", "", 2000) Wait(2000) return nil end
	PlayerSetControl(0)
	C.hold = true
	waitSay("JIMMY  VS  " .. (C.foes[2] and table.getn(C.foes) .. " FIGHTERS" or string.upper(C.foes[1].name)), title, 1600)
	for n = 3, 1, -1 do waitSay(tostring(n), title, 800) end
	say("FIGHT!", "", 900)
	C.hold = nil
	PlayerSetControl(1)
	if mate then try(PedSetStationary, mate, false) end
	for _, f in ipairs(C.foes) do try(PedSetStationary, f.ped, false) try(PedAttack, f.ped, gPlayer, 3) end
	local start, push = GetTimer(), 0
	C.fighting = true
	local won
	while won == nil do
		Wait(0)
		local now = GetTimer()
		C.beat = now
		if AreaGetVisible() ~= 54 or C.quit then won = false break end
		local up = 0
		for _, f in ipairs(C.foes) do
			local ok, hp = try(PedGetHealth, f.ped)
			if not yes(PedIsValid, f.ped) or yes(PedIsDead, f.ped) or not ok or not hp or hp <= 0 then f.hp = 0 else f.hp = hp up = up + 1 end
		end
		if up == 0 then won = true
		elseif (PlayerGetHealth() or 0) <= 14 then won = false
		elseif now - start > 300000 then won = false end
		if now > push then
			push = now + 2500
			if (PlayerGetPunishmentPoints() or 0) > 0 then PlayerSetPunishmentPoints(0) end
			for _, f in ipairs(C.foes) do
				if f.hp > 0 then
					if not yes(PedIsInCombat, f.ped) then try(PedAttack, f.ped, gPlayer, 3) end
					if mate and not yes(PedIsInCombat, mate) then try(PedAttack, mate, f.ped, 3) end
				end
			end
		end
	end
	C.fighting = nil
	C.time = math.floor((GetTimer() - start) / 1000)
	Wait(won and 1200 or 200)
	for _, f in ipairs(C.foes) do remove(f.ped) end
	C.foes = nil
	return won
end

local function enter(quiet)
	C.back, C.beat = {x = DOOR[2], y = DOOR[3], z = DOOR[4]}, GetTimer()
	local x, y, z = PlayerGetPosXYZ()
	if AreaGetVisible() == 0 then C.back = {x = x, y = y, z = z} end
	STREET.dismiss(true)
	BM.busy = "the fight club"
	AreaTransitionXYZ(54, RING.x, RING.y, RING.z)
	for i = 1, 60 do if not AreaIsLoading() and AreaGetVisible() == 54 then break end Wait(100) end
	PlayerSetControl(1)
	try(CameraFade, 300, 1)
	if not quiet then crowd() end
end
local function leave()
	for _, p in ipairs(C.crowd or {}) do remove(p) end
	for _, f in ipairs(C.foes or {}) do remove(f.ped) end
	remove(C.mate)
	STREET.partner = nil
	try(PedSetMinHealth, gPlayer, 0)
	local okm, max = try(PedGetMaxHealth, gPlayer)
	PlayerSetHealth(okm and max or 200)
	PlayerSetPunishmentPoints(0)
	BM.busy = nil
	if AreaGetVisible() == 54 then AreaTransitionXYZ(0, C.back.x, C.back.y, C.back.z) end
	for i = 1, 60 do if not AreaIsLoading() then break end Wait(100) end
	PlayerSetControl(1)
	try(CameraFade, 300, 1)
	C = {}
end
local function run(f, quiet)
	if C.on then notify("You're in there already") return end
	if not BM.free() or yes(PlayerIsInAnyVehicle) then notify("Only on foot and outside of missions") return end
	closeMenu()
	C = {on = true}
	CreateThread(function()
		-- whatever goes wrong in there, he always gets out again (Wait is not possible inside pcall)
		enter(quiet)
		f()
		leave()
	end)
end
local function result(won, prize, xp)
	if won then
		giveMoney(prize)
		LIFE.count("wins")
		LIFE.earn(xp)
		try(SoundPlay2D, "RightAnswer")
		waitSay("WINNER", "$" .. prize / 100 .. "   " .. xp .. " XP   " .. C.time .. " s", 2800)
	else
		LIFE.count("losses")
		try(SoundPlay2D, "WrongAnswer")
		waitSay("KNOCKED OUT", "Better luck next time", 2800)
	end
end
function CLUB.ladder(i)
	local r = CLUB.LADDER[i]
	if not r then return end
	if i > CLUB.rank() + 1 then notify("Win the fights before it first") return end
	run(function()
		local won = bout(r.title, r)
		if won == nil then return end
		local prize = r.prize
		if i <= CLUB.rank() then prize = math.floor(prize / 4) end
		result(won, prize, 60 + i * 20)
		if won and i == CLUB.rank() + 1 then
			LIFE.data().club.rank = i
			if i == table.getn(CLUB.LADDER) then UI.toast("FIGHT CLUB CHAMPION", "Nobody in Bullworth hits harder", "gold")
			else UI.toast("New rank: " .. r.title, "Next: " .. CLUB.LADDER[i + 1].title, "gold") end
		end
	end)
end
function CLUB.team(p) -- together.lua: the two of them against three
	run(function()
		SOCIAL.today(p, "team")
		local foes, at = {}, math.random(table.getn(EXTRAS))
		for i = 1, 3 do local e = EXTRAS[math.mod(at + i * 3, table.getn(EXTRAS)) + 1] table.insert(foes, {e[1], e[2], 1}) end
		local won = bout("Jimmy and " .. p[2], foes, p)
		if won ~= nil then result(won, 1500, 120) end
	end)
end
function CLUB.survival()
	run(function()
		local wave, earned = 0, 0
		while true do
			local foes = {}
			for k = 1, math.min(4, 1 + math.floor(wave / 2)) do
				local e = EXTRAS[math.random(table.getn(EXTRAS))]
				table.insert(foes, {e[1], e[2], 0.6 + wave * 0.08})
			end
			if not bout("Wave " .. wave + 1, foes) then break end
			wave = wave + 1
			earned = earned + 300 + wave * 200
		end
		local best = LIFE.best("waves", wave)
		giveMoney(earned)
		LIFE.earn(25 * wave)
		if wave > 0 then LIFE.count("wins") end
		waitSay(wave .. " waves", "$" .. earned / 100 .. (best and "   New record!" or "   Record: " .. LIFE.stat("waves")), 3000)
	end)
end
CLUB.STAKES = {0, 500, 2000, 5000, 10000}
function CLUB.bet() -- one fight against somebody, for money
	local stake = LIFE.data().club.stake or 500
	if (PlayerGetMoney() or 0) < stake then notify("You don't have $" .. stake / 100) return end
	run(function()
		if stake > 0 then try(PlayerAddMoney, -stake, false) end
		local e = EXTRAS[math.random(table.getn(EXTRAS))]
		local won = bout(e[2] .. "  -  stake $" .. stake / 100, {{e[1], e[2], 1 + stake / 10000}})
		if won == nil then giveMoney(stake) return end
		result(won, stake * 2, 40 + stake / 200)
	end)
end
function CLUB.quit() C.quit = true end
function CLUB.hold() return C.hold end -- before the bell
function CLUB.foes() return C.foes ~= nil end -- a fight is on: the club shows the bars itself
function CLUB.next() -- who is next, and for how much; nothing when he is the champion
	local r = CLUB.LADDER[CLUB.rank() + 1]
	if not r then return nil end
	local who = r[1][2]
	for i = 2, table.getn(r) do who = who .. ", " .. r[i][2] end
	return who, "$" .. r.prize / 100
end
function CLUB.fight() CLUB.ladder(math.min(CLUB.rank() + 1, table.getn(CLUB.LADDER))) end
-- for the combo practice in the same room (train.lua)
CLUB.RING, CLUB.run, CLUB.pedAt, CLUB.remove = RING, run, pedAt, remove
function CLUB.alive() C.beat = GetTimer() end
function CLUB.quitting() return C.quit end
function CLUB.update(now) -- if the fight stopped for some reason (another save, an error), he gets out all the same
	if C.on then
		if C.back and now - (C.beat or now) > 45000 then
			C.beat = now
			notify("The fight was called off")
			TRAIN.reset()
			CreateThread(leave)
		end
	elseif AreaGetVisible() == 0 and not yes(PlayerIsInAnyVehicle) and BM.free() and not gMenuOpen and not PHOTO.on() then
		local x, y = PlayerGetPosXYZ()
		if (x - DOOR[2]) * (x - DOOR[2]) + (y - DOOR[3]) * (y - DOOR[3]) < 16 then UI.prompt("FIGHT CLUB   -   menu, Activities") end
	end
end

function CLUB.draw()
	if C.say and GetTimer() < C.say.t then
		UI.text(C.say.big, 0.5, 0.3, 4, "C", 255, 255, 255)
		if C.say.small ~= "" then UI.text(C.say.small, 0.5, 0.42, 1.5, "C", UI.accent()) end
	end
	if not C.fighting or not C.foes then return end
	local okm, max = try(PedGetMaxHealth, gPlayer)
	max = okm and max or 200
	local foes = {}
	for _, f in ipairs(C.foes) do table.insert(foes, {part = f.hp / f.max, name = f.name}) end
	UI.fightBars((PlayerGetHealth() - 12) / math.max(1, max - 12), foes)
end

-- ============================================================ courier deliveries
local J = {}
function JOBS.active() return J.to end
function JOBS.start(factor) -- factor: pays more (a job offered on the phone)
	if J.to then notify("Deliver the one you have first") return end
	if RACE.on() then notify("Finish the race first") return end
	if not BM.free() or AreaGetVisible() ~= 0 then notify("Only outdoors, when nothing else is going on") return end
	local x, y = PlayerGetPosXYZ()
	local may = {}
	for _, l in ipairs(SOCIAL.places()) do
		local d = math.sqrt((l[2] - x) * (l[2] - x) + (l[3] - y) * (l[3] - y))
		if d > 140 and d < 650 then table.insert(may, {l, d}) end
	end
	if table.getn(may) == 0 then notify("No orders around here") return end
	local m = may[math.random(table.getn(may))]
	local n = J.streak or 0
	-- the way is about 1.4 times as long as the straight line; every delivery in a row leaves a little less time
	local sec = math.floor(m[2] * 1.4 / 7.5 * math.max(0.7, 1 - n * 0.04) + 15)
	J = {to = m[1], streak = n, ends = GetTimer() + sec * 1000, pay = math.floor((300 + m[2] * 2 + n * 150) * (factor or 1))}
	WP.set("Delivery: " .. m[1][1], m[1][2], m[1][3], m[1][4], 0)
	closeMenu()
	UI.toast("Package for: " .. m[1][1], sec .. " seconds, $" .. string.format("%.2f", J.pay / 100))
end
local function endJob(ok, text)
	if WP.user and J.to and WP.user.name == "Delivery: " .. J.to[1] then WP.clear(true) end
	if ok then
		giveMoney(J.pay)
		LIFE.count("couriers")
		LIFE.earn(50 + J.streak * 10)
		UI.toast("Delivered! Streak " .. J.streak + 1, "$" .. string.format("%.2f", J.pay / 100) .. "  -  another one is waiting", "gold")
		LIFE.best("streak", J.streak + 1)
		J = {streak = J.streak + 1}
	else
		UI.toast("Delivery failed", text, "bad")
		J = {}
	end
end
function JOBS.cancel() if J.to then endJob(false, "You gave it up") end end
function JOBS.reset() J = {} end
function JOBS.update(now)
	if not J.to then return end
	if yes(MissionActive) then endJob(false, "A mission started") return end
	local x, y = PlayerGetPosXYZ()
	if now > J.ends then endJob(false, "Too late")
	elseif AreaGetVisible() == 0 and (x - J.to[2]) * (x - J.to[2]) + (y - J.to[3]) * (y - J.to[3]) < 100 then endJob(true) end
end
function JOBS.draw(now)
	if not J.to then return end
	local s = math.max(0, math.floor((J.ends - now) / 1000))
	local r, g, b = 255, 255, 255
	if s < 15 then r, g, b = 255, 90, 80 end
	UI.text(string.format("%d:%02d", math.floor(s / 60), math.mod(s, 60)), 0.5, 0.05, 2.2, "C", r, g, b)
	UI.text(J.to[1], 0.5, 0.11, 0.95, "C", 220, 220, 225)
end

-- ============================================================ missions again
-- code, chapter. The titles are the game's own texts. Missions that only lead from one chapter to the next are left out.
REPLAY.CHAPTERS = {
	{"Chapter 1", {"1_02B", "1_03", "1_04", "1_05", "1_07", "1_08", "1_09", "1_10", "1_G1", "1_S01", "1_11x1", "1_11x2", "1_B"}},
	{"Chapter 2", {"2_01", "2_02", "2_03", "2_04", "2_05", "2_06", "2_07", "2_08", "2_G2", "2_S02", "2_S04", "2_S05", "2_S05B", "2_S06", "2_S07", "2_09", "2_B"}},
	{"Chapter 3", {"3_01", "3_01A", "3_01C", "3_01D", "3_02", "3_03", "3_04", "3_05", "3_06", "3_G3", "3_R07", "3_S03", "3_S10", "3_S11", "3_XM", "3_B"}},
	{"Chapter 4", {"4_01", "4_02", "4_03", "4_04", "4_05", "4_06", "4_G4", "4_S11", "4_S12", "4_B1", "4_B2"}},
	{"Chapter 5", {"5_01", "5_02", "5_03", "5_04", "5_05", "5_06", "5_09", "5_G5", "5_B"}},
	{"Finale", {"6_02", "6_03", "6_B"}},
}
function REPLAY.title(code)
	local ok, t = try(GetLocalizedText, code .. "_TITLE")
	if ok and type(t) == "string" and t ~= "" then return (string.gsub(t, "~[^~]*~", "")) end
	return code
end
function REPLAY.done(code) return yes(IsMissionCompleated, code) end
function REPLAY.start(code)
	if not BM.free() or BM.busy then notify("Finish what you're doing first") return end
	if yes(PlayerIsInAnyVehicle) then notify("Get out of the vehicle first") return end
	if REPLAY.asked ~= code or GetTimer() - (REPLAY.askedT or 0) > 6000 then
		REPLAY.asked, REPLAY.askedT = code, GetTimer()
		UI.toast("Have you saved your game?", "Select it again to start the mission")
		return
	end
	REPLAY.asked = nil
	closeMenu()
	SOCIAL.cancel()
	JOBS.cancel()
	if RACE.on() then RACE.stop() end
	STREET.dismiss(true)
	CreateThread(function()
		Wait(300)
		local ok, err = try(ForceStartMission, code)
		if not ok then notify("This one can't be started") PrintError("BullyModern replay " .. code .. ": " .. tostring(err)) return end
		LIFE.count("replays")
	end)
end
