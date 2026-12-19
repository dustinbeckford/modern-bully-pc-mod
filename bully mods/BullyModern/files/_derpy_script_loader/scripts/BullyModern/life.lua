-- BULLY MODERN - Jimmy's progress: experience and perks, statistics, daily challenges.
-- Everything here is kept in the save (gSave.life), so it belongs to that save and is only kept when the game is saved.

LIFE = {}
local try, yes, notify = BM.try, BM.yes, BM.notify
local TOP = 50

-- ============================================================ what is stored
local FRESH = {xp = 0, perks = {}, stats = {}, cars = {}, space = 4, people = {}, club = {}, mail = {}, day = 1}
function LIFE.data()
	local t = gSave or {}
	if type(t.life) ~= "table" then t.life = {} end
	local d = t.life
	for k, v in pairs(FRESH) do
		if type(d[k]) ~= type(v) then if type(v) == "table" then d[k] = {} else d[k] = v end end
	end
	return d
end
function LIFE.stat(k) return LIFE.data().stats[k] or 0 end
function LIFE.count(k, n) local s = LIFE.data().stats s[k] = (s[k] or 0) + (n or 1) end
function LIFE.best(k, v) local s = LIFE.data().stats if v > (s[k] or 0) then s[k] = v return true end end

-- ============================================================ experience
-- level n is reached with 75 * n * (n - 1) points: 150 for the second, 100 more for the ones after that, and so on
local function need(n) return 75 * n * (n - 1) end
function LIFE.level()
	local xp, n = LIFE.data().xp, 1
	while n < TOP and xp >= need(n + 1) do n = n + 1 end
	return n, xp - need(n), need(n + 1) - need(n)
end
function LIFE.earn(points, why)
	local d = LIFE.data()
	local before = LIFE.level()
	points = points * SOCIAL.bonus() * (1 + TOGETHER.boost())
	d.xp = d.xp + math.floor(points + 0.5)
	local after = LIFE.level()
	if after > before then
		UI.toast("LEVEL " .. after, "New perk point: menu, Jimmy, Perks", "gold")
		try(SoundPlay2D, "RightAnswer")
	elseif why then UI.toast(why, "+" .. math.floor(points + 0.5) .. " XP") end
end

-- ============================================================ perks
LIFE.PERKS = {
	{"fists", "Heavy hands", 3, "Punches and kicks do 15 % more damage with every step."},
	{"heal", "Fast healer", 3, "Health comes back sooner after a fight, and faster."},
	{"lungs", "Iron lungs", 1, "Run as long as you like."},
	{"tongue", "Silver tongue", 3, "Bribes and recruits cost 20 % less with every step."},
	{"leader", "Born leader", 2, "One more crew member with every step."},
	{"hustle", "Hustler", 3, "Earn 10 % more money with every step."},
	{"wheels", "Car nut", 2, "Deliveries and papers for your cars cost half, then nothing."},
	{"charm", "Charmer", 2, "People get to like you faster."},
}
function LIFE.perk(id) return LIFE.data().perks[id] or 0 end
function LIFE.points()
	local n = LIFE.level() - 1
	for _, v in pairs(LIFE.data().perks) do n = n - v end
	return n
end
function LIFE.buy(p)
	local have = LIFE.perk(p[1])
	if have >= p[3] then notify("Already at its best") return end
	if LIFE.points() < 1 then notify("No perk points: reach the next level") return end
	LIFE.data().perks[p[1]] = have + 1
	try(SoundPlay2D, "BuyItem")
	UI.toast(p[2], "Step " .. have + 1 .. " of " .. p[3], "gold")
	LIFE.apply()
end
function LIFE.resetPerks()
	LIFE.data().perks = {}
	LIFE.apply()
	notify("All perk points are back")
end
function LIFE.damage() return 1 + 0.15 * LIFE.perk("fists") + TOGETHER.perk("hit") end
function LIFE.apply()
	STREET.MAX = 3 + LIFE.perk("leader") + TOGETHER.perk("crew")
	STREET.discount = (1 - 0.2 * LIFE.perk("tongue")) * (1 - TOGETHER.perk("bribe"))
end

-- ============================================================ daily challenges
-- {statistic, {targets}, text, text after the number, factor from statistic to what is shown}
local KINDS = {
	{"ko", {4, 7, 12}, "Knock out", " opponents", 1}, {"drive", {1500, 3000}, "Drive", " m", 1}, {"run", {1000, 2000}, "Cover", " m on foot", 1},
	{"wins", {1, 2}, "Win", " fight club bouts", 1}, {"couriers", {1, 3}, "Make", " courier deliveries", 1}, {"outings", {1}, "Go out with", " friend", 1},
	{"earned", {2000, 5000}, "Earn $", "", 100}, {"missions", {1}, "Finish", " mission", 1}, {"bribes", {1}, "Bribe", " prefect or officer", 1},
	{"gifts", {1, 2}, "Give", " gifts", 1}, {"fast", {1, 3}, "Reach 80 km/h", " times", 1},
}
local function newDay(d)
	d.chal = {}
	local used = {}
	while table.getn(d.chal) < 3 do
		local i = math.random(table.getn(KINDS))
		if not used[i] then
			used[i] = true
			local k = KINDS[i]
			table.insert(d.chal, {kind = i, goal = k[2][math.random(table.getn(k[2]))], from = LIFE.stat(k[1])})
		end
	end
end
function LIFE.challenges()
	local d, out = LIFE.data(), {}
	if type(d.chal) ~= "table" or table.getn(d.chal) ~= 3 then newDay(d) end
	for _, c in ipairs(d.chal) do
		local k = KINDS[c.kind] or KINDS[1]
		local at = math.min(c.goal, math.max(0, LIFE.stat(k[1]) - c.from))
		local text = k[3] .. " " .. c.goal / k[5] .. k[4]
		if k[1] == "earned" then text = k[3] .. c.goal / k[5] end
		table.insert(out, {text = text, at = math.floor(at / k[5]), goal = c.goal / k[5], done = c.done, part = at / c.goal, c = c})
	end
	return out
end
local function runChallenges()
	local all = true
	for _, c in ipairs(LIFE.challenges()) do
		if not c.done and c.part >= 1 then
			c.c.done = true
			giveMoney(1500)
			LIFE.earn(120)
			UI.toast("Challenge complete", c.text .. ": $15 and 120 XP", "gold")
			try(SoundPlay2D, "RightAnswer")
		end
		all = all and c.c.done
	end
	local d = LIFE.data()
	if all and not d.allDone then
		d.allDone = true
		giveMoney(5000)
		LIFE.earn(300)
		UI.toast("All of today's challenges!", "$50 and 300 XP on top", "gold")
	end
end

-- ============================================================ what Jimmy does
local W = {t = 0, hit = {}}
local function scanKnockouts()
	local x, y, z = PlayerGetPosXYZ()
	local t = {PedFindInAreaXYZ(x, y, z, 9)}
	table.remove(t, 1)
	local seen = {}
	for _, p in ipairs(t) do
		if p ~= gPlayer and yes(PedIsValid, p) then
			local ok, hp = try(PedGetHealth, p)
			local down = yes(PedIsDead, p) or (ok and hp and hp <= 0)
			if not down then
				seen[p] = "up"
			elseif W.hit[p] == "up" then -- he was standing a moment ago
				local okw, who = try(PedGetWhoHitMeLast, p)
				if okw and who == gPlayer then
					LIFE.count("ko")
					LIFE.earn(10)
				end
				seen[p] = "down"
			else seen[p] = W.hit[p] end
		end
	end
	W.hit = seen
end
function LIFE.update(now)
	if now < W.t then W = {t = 0, hit = {}} end -- another save
	if now - W.t < 250 then return end
	local dt = now - W.t
	W.t = now
	local d = LIFE.data()
	if W.data ~= d then W.data, W.x, W.money, W.missions = d, nil, nil, nil LIFE.apply() end
	if dt < 1500 then LIFE.count("time", dt / 1000) end
	local x, y = PlayerGetPosXYZ()
	local area = AreaGetVisible()
	if W.x and W.area == area and dt < 1500 then
		local m = math.sqrt((x - W.x) * (x - W.x) + (y - W.y) * (y - W.y))
		if m < dt * 0.05 then -- anything faster than 180 km/h was a jump by the game
			if PlayerIsInAnyVehicle() then
				LIFE.count("drive", m)
				local v = STREET.speed
				if v < 150 then LIFE.best("topspeed", math.floor(v)) end
				if v > 80 and not W.fast then W.fast = true LIFE.count("fast") elseif v < 50 then W.fast = false end
			else LIFE.count("run", m) end
		end
	end
	W.x, W.y, W.area = x, y, area
	local money = PlayerGetMoney() or 0
	if W.money and money > W.money and money - W.money < 500000 then LIFE.count("earned", money - W.money) end
	if W.money and money < W.money then LIFE.count("spent", W.money - money) end
	W.money = money
	local ok, n = try(GetTotalMissionSuccessCount)
	if ok and type(n) == "number" then
		if W.missions and n > W.missions and n - W.missions < 4 then LIFE.count("missions") LIFE.earn(150, "Mission passed") end
		W.missions = n
	end
	local h = ClockGet() or 0
	if W.hour and W.hour >= 18 and h < 12 then -- past midnight
		d.day, d.allDone = d.day + 1, nil
		newDay(d)
		UI.toast("New daily challenges", "Menu, Activities, Challenges")
	end
	W.hour = h
	scanKnockouts()
	runChallenges()
	if LIFE.perk("lungs") > 0 and not S.infinite_sprint and now - (W.lungs or 0) > 4000 then
		W.lungs = now
		try(PedSetInfiniteSprint, gPlayer, true)
	end
end
