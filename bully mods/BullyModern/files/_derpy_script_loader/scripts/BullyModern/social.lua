-- BULLY MODERN - friends: contacts with a friendship bar, going out together, gifts, calling for help, and
-- going steady with somebody who likes Jimmy a lot. It is about spending time together; nothing more than that.

SOCIAL = {}
local try, yes, notify = BM.try, BM.yes, BM.notify
local T = {t = 0}
-- id, name, model, what they like as a gift, favourite place (landmark), likes Jimmy "that way"
SOCIAL.PEOPLE = {
	{"petey", "Petey", 134, "Comic", "Comic Shop"}, {"russell", "Russell", 75, "Soda", "Gym & Pool"},
	{"zoe", "Zoe", 48, "Flowers", "Carnival", true}, {"beatrice", "Beatrice", 3, "Book", "Library", true},
	{"lola", "Lola", 25, "Chocolates", "Bike Shop", true}, {"pinky", "Pinky", 38, "Chocolates", "Town Square", true},
	{"mandy", "Mandy", 14, "Flowers", "Football Field", true}, {"gord", "Gord", 30, "Chocolates", "Clothing Store", true},
	{"kirby", "Kirby", 13, "Soda", "Football Field", true}, {"cornelius", "Cornelius", 9, "Book", "Library", true},
	{"vance", "Vance", 27, "Soda", "Bike Shop", true}, {"trent", "Trent", 85, "Soda", "Boys' Dorm", true},
	{"algie", "Algie", 4, "Comic", "Comic Shop"}, {"casey", "Casey", 17, "Soda", "Gym & Pool"},
	{"norton", "Norton", 29, "Soda", "Auto Shop"}, {"omar", "Omar", 47, "Book", "Train Station"},
}
SOCIAL.GIFTS = {{"Flowers", 500}, {"Chocolates", 600}, {"Comic", 400}, {"Book", 400}, {"Soda", 150}}
local STEPS = {{85, "Best friend"}, {60, "Close friend"}, {30, "Friend"}, {10, "Acquaintance"}, {0, "Stranger"}}

local function entry(p)
	local all = LIFE.data().people
	if type(all[p[1]]) ~= "table" then all[p[1]] = {like = 5, day = 0} end
	return all[p[1]]
end
SOCIAL.entry = entry
function SOCIAL.like(p) return entry(p).like end
function SOCIAL.steady(p) return LIFE.data().steady == p[1] end
function SOCIAL.status(p)
	if SOCIAL.steady(p) then return "Going steady" end
	for _, s in ipairs(STEPS) do if entry(p).like >= s[1] then return s[2] end end
end
function SOCIAL.bonus() if LIFE.data().steady then return 1.1 end return 1 end
local function change(p, n)
	local e, before = entry(p), SOCIAL.status(p)
	if n > 0 then n = n * (1 + 0.25 * LIFE.perk("charm")) end
	e.like = math.max(0, math.min(100, e.like + n))
	if n < 0 and SOCIAL.steady(p) and e.like < 40 then
		LIFE.data().steady = nil
		UI.toast(p[2] .. " broke up with you", "Make up for it", "bad")
	elseif SOCIAL.status(p) ~= before and n > 0 then UI.toast(p[2] .. ": " .. SOCIAL.status(p), "You get on better and better", "gold") end
end
SOCIAL.change = change

-- once a day each
local function today(p, what)
	local e, d = entry(p), LIFE.data().day
	if e.day ~= d then e.day, e.did = d, {} end
	e.did = e.did or {}
	if e.did[what] then return false end
	e.did[what] = true
	return true
end
local CHAT = {"Hey! Nothing much going on here.", "Did you see what happened in class?", "Stay out of trouble, Hopkins.", "We should do something soon!",
	"Gary is up to something again, I'm telling you.", "Crabblesnitch was looking for you.", "The food today... don't ask.", "Thanks for writing. Made my day."}
function SOCIAL.text(p)
	if not today(p, "text") then notify(p[2] .. " hasn't answered yet. Try tomorrow.") return end
	change(p, 2)
	UI.toast(p[2], CHAT[math.random(table.getn(CHAT))], "phone")
end
function SOCIAL.gift(p, g)
	if not today(p, "gift") then notify("One gift a day is enough") return end
	if not GARAGE.pay(g[2]) then entry(p).did.gift = nil return end
	LIFE.count("gifts")
	if g[1] == p[4] then change(p, 9) UI.toast(p[2], "My favourite! Thank you, Jimmy!", "phone")
	else change(p, 4) UI.toast(p[2], "Oh, thanks. That's nice of you.", "phone") end
end
function SOCIAL.askSteady(p)
	if SOCIAL.steady(p) then
		LIFE.data().steady = nil
		change(p, -15)
		notify("You and " .. p[2] .. " are just friends now")
		return
	end
	if entry(p).like < 70 then UI.toast(p[2], "I like you, but let's get to know each other first.", "phone") return end
	local old = LIFE.data().steady
	for _, q in ipairs(SOCIAL.PEOPLE) do if q[1] == old then entry(q).like = math.max(0, entry(q).like - 30) end end
	LIFE.data().steady = p[1]
	LIFE.earn(200)
	UI.toast("You and " .. p[2] .. " are going steady", "10 % more XP, and more messages", "gold")
end

-- ============================================================ bringing somebody along
local function findPerson(p, x, y)
	local found, best
	pcall(function()
		for q in AllPeds() do
			if q ~= gPlayer and PedIsValid(q) and not PedIsDead(q) and PedGetModelId(q) == p[3] then
				local qx, qy = PedGetPosXYZ(q)
				local d = (qx - x) * (qx - x) + (qy - y) * (qy - y)
				if d < 3600 and (not best or d < best) then found, best = q, d end
			end
		end
	end)
	return found
end
function SOCIAL.bringPerson(p) -- in a thread: the person walks up to him; returns the ped and whether he was made just now
	local x, y, z = PlayerGetPosXYZ()
	local ped = findPerson(p, x, y)
	if ped then return ped, false end
	try(PedRequestModel, p[3])
	local h = PedGetHeading(gPlayer)
	for i = 1, 30 do
		Wait(100)
		local ok, q = try(PedCreateXYZ, p[3], x + math.sin(h) * 2.5, y - math.cos(h) * 2.5, z + 0.1)
		if ok and q and q ~= -1 and yes(PedIsValid, q) then return q, true end
	end
end
local function canMeet()
	if not BM.free() or AreaGetVisible() ~= 0 then notify("Only outdoors, when nothing else is going on") return false end
	if T.out then notify("You're already out with " .. T.out.p[2]) return false end
	if BM.busy then notify("Not right now") return false end
	return true
end
function SOCIAL.help(p)
	if entry(p).like < 30 then UI.toast(p[2], "Why would I help you?", "phone") return end
	if not canMeet() then return end
	if not today(p, "help") then notify(p[2] .. " already helped you today") return end
	closeMenu()
	CreateThread(function()
		local q = SOCIAL.bringPerson(p)
		if not q or not STREET.join(q, p[2]) then notify(p[2] .. " can't make it") return end
		UI.toast(p[2], "I've got your back.", "phone")
	end)
end

-- ============================================================ going out
local function endOuting(text, good)
	local o = T.out
	T.out = nil
	if not o then return end
	STREET.guest(nil)
	if yes(PedIsValid, o.ped) then
		try(PedDismissAlly, gPlayer, o.ped)
		try(PedClearObjectives, o.ped)
		try(PedMakeAmbient, o.ped)
	end
	if WP.user and WP.user.name == o.label then WP.clear(true) end
	if good then
		local n = 12
		if o.place[1] == o.p[5] then n = n + 5 end
		if o.invited then n = n + 4 end
		change(o.p, n)
		LIFE.count("outings")
		LIFE.earn(100)
		local ok, max = try(PedGetMaxHealth, gPlayer)
		if ok and max then PlayerSetHealth(max) end
		UI.toast("A good time with " .. o.p[2], text, "gold")
		try(SoundPlayAmbientSpeechEvent, o.ped, "THANKS_JIMMY")
	else UI.toast(o.p[2], text, "bad") end
end
function SOCIAL.cancel()
	if T.out then change(T.out.p, -3) endOuting("Oh. Okay. Another time, then.") end
end
function SOCIAL.out() return T.out end
function SOCIAL.goOut(p, place, invited)
	if entry(p).like < 10 and not invited then UI.toast(p[2], "I hardly know you.", "phone") return end
	if not canMeet() then return end
	local e = entry(p)
	if not invited and e.day == LIFE.data().day and e.did and e.did.out then notify("You already went out with " .. p[2] .. " today") return end
	closeMenu()
	CreateThread(function()
		STREET.dismiss(true)
		local q = SOCIAL.bringPerson(p)
		if not q then notify(p[2] .. " can't make it") return end
		today(p, "out")
		e.att = nil
		try(PedSetPedToTypeAttitude, q, 13, 4)
		try(PedRecruitAlly, gPlayer, q)
		local label = place[1] .. " with " .. p[2]
		T.out = {p = p, ped = q, place = place, label = label, t = GetTimer(), invited = invited}
		STREET.guest(q)
		WP.set(label, place[2], place[3], place[4], 0)
		UI.toast(p[2], "Let's go to the " .. place[1] .. "!", "phone")
	end)
end
local function runOuting(now)
	local o = T.out
	if not o then return end
	if yes(MissionActive) then endOuting("You're busy, I see. Another time!") return end
	if not yes(PedIsValid, o.ped) then endOuting("I had to go. See you!") return end
	if yes(PedIsDead, o.ped) then change(o.p, -10) endOuting("Ouch. That was NOT fun.") return end
	if now - o.t > 900000 then change(o.p, -5) endOuting("This is taking forever. I'm going home.") return end
	if AreaGetVisible() ~= 0 then return end
	local x, y, z = PlayerGetPosXYZ()
	local dx, dy = x - o.place[2], y - o.place[3]
	local px, py = PedGetPosXYZ(o.ped)
	local d = (px - x) * (px - x) + (py - y) * (py - y)
	if dx * dx + dy * dy < 200 and not yes(PlayerIsInAnyVehicle) then
		if d > 100 then
			local h = PedGetHeading(gPlayer)
			try(PedSetPosXYZ, o.ped, x + math.sin(h) * 2, y - math.cos(h) * 2, z + 0.1)
		end
		o.there = o.there or now
		if now - o.there > 4000 then endOuting("You hung out at the " .. o.place[1] .. " and feel great", true) end
		return
	end
	o.there = nil
	-- somebody who falls behind hurries up; somebody lost (he drove) catches up
	if yes(PlayerIsInAnyVehicle) then return end
	if d > 1600 then
		local h = PedGetHeading(gPlayer)
		try(PedSetPosXYZ, o.ped, x + math.sin(h) * 3, y - math.cos(h) * 3, z + 0.1)
	elseif d > 64 and now > (o.push or 0) then
		o.push = now + 3000
		try(PedMoveToObject, o.ped, gPlayer, 2, 2)
	end
end

-- ============================================================ riding along: they sit down next to Jimmy, and talk on the way
local RIDE = {"Nice car! Is it yours?", "Shotgun!", "Keep your eyes on the road, Hopkins.", "Can we put some music on?", "Slow down, will you?",
	"Beats walking.", "Whatever you did at school today, I don't want to know.", "Turn left. No, the other left!", "Don't let the prefects see us.",
	"We should do this more often."}
function SOCIAL.rode(ped)
	local ok, m = try(PedGetModelId, ped)
	for _, p in ipairs(SOCIAL.PEOPLE) do
		if ok and p[3] == m then
			T.ride = {p = p, ped = ped, t = GetTimer() + 6000, way = 0}
			if today(p, "ride") then change(p, 3) end
			return
		end
	end
end
local function runRide(now)
	local r = T.ride
	if not r then return end
	if not STREET.rides(r.ped) then T.ride = nil return end
	r.way = r.way + STREET.speed / 3.6 * 0.5
	if now > r.t and r.way > 80 then
		r.t, r.way = now + math.random(35000, 60000), 0
		local n = math.random(table.getn(RIDE))
		if n == T.said then n = math.mod(n, table.getn(RIDE)) + 1 end
		T.said = n
		UI.toast(r.p[2], RIDE[n], "phone")
	end
end

-- ============================================================ messages that come by themselves
local PLACES
function SOCIAL.places()
	if PLACES then return PLACES end
	PLACES = {}
	for _, g in ipairs(LANDMARKS) do for _, l in ipairs(g.list) do table.insert(PLACES, l) end end
	return PLACES
end
function SOCIAL.favourite(p)
	for _, l in ipairs(SOCIAL.places()) do if l[1] == p[5] then return l end end
	for _, l in ipairs(SOCIAL.places()) do if string.find(l[1], p[5], 1, true) then return l end end
	return SOCIAL.places()[1]
end
function SOCIAL.invite() return T.inv end
function SOCIAL.accept()
	local i = T.inv
	if not i then return end
	T.inv = nil
	SOCIAL.goOut(i.p, i.place, true)
end
local function invites(now)
	if T.inv and now - T.inv.t > 240000 then T.inv = nil end
	T.nextInv = T.nextInv or now + 240000
	if now < T.nextInv or T.inv or T.out or not BM.free() then return end
	T.nextInv = now + math.random(360000, 720000)
	local may = {}
	for _, p in ipairs(SOCIAL.PEOPLE) do
		if entry(p).like >= 20 then table.insert(may, p) if SOCIAL.steady(p) then table.insert(may, p) table.insert(may, p) end end
	end
	if table.getn(may) == 0 then return end
	local p = may[math.random(table.getn(may))]
	T.inv = {p = p, place = SOCIAL.favourite(p), t = now}
	UI.toast(p[2], "Want to hang out at the " .. T.inv.place[1] .. "? (menu, Friends)", "phone")
	try(SoundPlay2D, "ButtonUp")
end

-- hitting a friend costs friendship
local function quarrels(now)
	local x, y, z = PlayerGetPosXYZ()
	local t = {PedFindInAreaXYZ(x, y, z, 5)}
	table.remove(t, 1)
	for _, q in ipairs(t) do
		if q ~= gPlayer and yes(PedIsValid, q) then
			local ok, who = try(PedGetWhoHitMeLast, q)
			local okm, m = try(PedGetModelId, q)
			if ok and who == gPlayer and okm then
				T.hits = T.hits or {}
				local okh, hp = try(PedGetHealth, q)
				for _, p in ipairs(SOCIAL.PEOPLE) do
					if p[3] == m and okh and hp and now > (T.hits[p[1]] or 0) and not BM.busy then
						T.hits[p[1]] = now + 60000
						if entry(p).like > 5 then change(p, -12) UI.toast(p[2], "What was THAT for?!", "bad") end
					end
				end
			end
		end
	end
end
function SOCIAL.reset() T = {t = 0} end
function SOCIAL.update(now)
	if now < T.t and T.t - now < 2000 then return end
	T.t = now + 500
	runOuting(now)
	runRide(now)
	invites(now)
	quarrels(now)
end
