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
	local d, all = LIFE.data(), LIFE.data().people
	if type(all[p[1]]) ~= "table" then all[p[1]] = {like = 5, day = 0} end
	local e = all[p[1]]
	-- Migrate the old single-steady save into the per-person relationship record.
	if d.steady == p[1] and not e.relationship then e.relationship = "steady" end
	e.jealousy = math.max(0, math.min(100, e.jealousy or 0))
	return e
end
SOCIAL.entry = entry
function SOCIAL.steady(p) return entry(p).relationship == "steady" or LIFE.data().steady == p[1] end
function SOCIAL.dating(p) local r = entry(p).relationship return r == "dating" or r == "steady" or LIFE.data().steady == p[1] end
function SOCIAL.like(p) return SOCIAL.steady(p) and 100 or entry(p).like end
function SOCIAL.status(p)
	if SOCIAL.steady(p) then return "Going steady" end
	if SOCIAL.dating(p) then return "Dating" end
	for _, s in ipairs(STEPS) do if SOCIAL.like(p) >= s[1] then return s[2] end end
end
function SOCIAL.activePartner()
	local d = LIFE.data()
	if d.steady then for _, p in ipairs(SOCIAL.PEOPLE) do if p[1] == d.steady and SOCIAL.steady(p) then return p end end end
	for _, p in ipairs(SOCIAL.PEOPLE) do if SOCIAL.steady(p) then d.steady = p[1] return p end end
	d.steady = nil
end
function SOCIAL.bonus()
	for _, p in ipairs(SOCIAL.PEOPLE) do if SOCIAL.steady(p) then return 1.1 end end
	return 1
end
function SOCIAL.isActivePartner(p) return SOCIAL.activePartner() == p end
function SOCIAL.selectPartner(p)
	if not SOCIAL.steady(p) then return false end
	LIFE.data().steady = p[1]
	return true
end
local findPerson
function SOCIAL.jealousy(p)
	local x, y = PlayerGetPosXYZ()
	local target = T.out and T.out.p == p and T.out.ped or T.visit and T.visit.p == p and T.visit.ped or findPerson and findPerson(p, x, y)
	if not target or not yes(PedIsValid, target) then return end
	for _, q in ipairs(SOCIAL.PEOPLE) do
		if q ~= p and SOCIAL.dating(q) then
			local witness = findPerson and findPerson(q, x, y)
			if witness and yes(PedCanSeeObject, witness, gPlayer, 3) and yes(PedCanSeeObject, witness, target, 3) then
				local e, before = entry(q), entry(q).jealousy or 0
				e.jealousy = math.min(100, before + 20)
				if before < 40 and e.jealousy >= 40 then
					e.like = math.max(0, e.like - 3)
					UI.toast(q[2], "I saw you with " .. p[2] .. "...", "phone")
				end
			end
		end
	end
end
local function change(p, n)
	local e, before = entry(p), SOCIAL.status(p)
	if n > 0 then
		n = n * (1 + 0.25 * LIFE.perk("charm"))
		e.jealousy = math.max(0, e.jealousy - math.max(1, math.floor(n / 2)))
	end
	if SOCIAL.steady(p) then return end
	e.like = math.max(0, math.min(100, e.like + n))
	if SOCIAL.status(p) ~= before and n > 0 then UI.toast(p[2] .. ": " .. SOCIAL.status(p), "You get on better and better", "gold") end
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
SOCIAL.today = today
function SOCIAL.did(p, what) local e = entry(p) return e.day == LIFE.data().day and e.did and e.did[what] end
function SOCIAL.text(p) -- the answer comes a little later (phone.lua)
	if not today(p, "text") then notify(p[2] .. " hasn't answered yet. Try tomorrow.") return end
	change(p, 2)
	notify("Message sent")
	PHONE.answer(p[1])
end
function SOCIAL.gift(p, g)
	if not today(p, "gift") then notify("One gift a day is enough") return end
	if not GARAGE.pay(g[2]) then entry(p).did.gift = nil return end
	LIFE.count("gifts")
	if g[1] == p[4] then change(p, 9) UI.toast(p[2], "My favourite! Thank you, Jimmy!", "phone")
	else change(p, 4) UI.toast(p[2], "Oh, thanks. That's nice of you.", "phone") end
end
function SOCIAL.askDating(p)
	local e = entry(p)
	if SOCIAL.steady(p) then UI.toast(p[2], "We're going steady. End that relationship first.", "phone") return end
	if SOCIAL.dating(p) then
		e.relationship, e.jealousy = nil, 0
		e.like = math.max(0, e.like - 8)
		notify("You and " .. p[2] .. " have broken up")
		return
	end
	if e.like < 60 then UI.toast(p[2], "Let's get to know each other a little better first.", "phone") return end
	e.relationship, e.jealousy = "dating", 0
	UI.toast("You and " .. p[2] .. " are dating", "You can build this relationship while getting to know other people too.", "gold")
end
function SOCIAL.askSteady(p)
	local e, d = entry(p), LIFE.data()
	if SOCIAL.steady(p) then
		e.relationship = nil
		e.like = 85
		if d.steady == p[1] then d.steady = nil end
		SOCIAL.activePartner()
		notify("You and " .. p[2] .. " are just friends now")
		return
	end
	if not SOCIAL.dating(p) then UI.toast(p[2], "Let's start dating first.", "phone") return end
	if e.like < 70 then UI.toast(p[2], "I like you, but let's get to know each other first.", "phone") return end
	e.relationship = "steady"
	d.steady = p[1] -- the most recently chosen steady partner is the active companion
	e.like = 100
	LIFE.earn(200)
	UI.toast("You and " .. p[2] .. " are going steady", "Your other relationships remain intact. More to do: Together, on the page", "gold")
end

-- ============================================================ dorm visits: both interiors, with a safe return to the street
local DORMS = {
	jimmy = {name = "Jimmy's dorm", area = 14, x = -502.2, y = 306.8, z = 31.5, bx = 271.1, by = -122.8, bz = 7.9},
	hers = {name = "the girls' dorm", area = 35, x = -439, y = 322.4, z = -7.9, bx = 271, by = -25.8, bz = 7.9},
}
local GIRL_MODELS = {[48] = true, [3] = true, [25] = true, [38] = true, [14] = true}
function SOCIAL.canVisitDorm(p) return p and p[6] and GIRL_MODELS[p[3]] or false end
function SOCIAL.visit() return T.visit end
local function releaseVisit(v)
	if not v then return end
	if T.holding and T.holding.ped == v.ped and SOCIAL.stopHolding then SOCIAL.stopHolding() end
	if T.visit == v then T.visit = nil end
	STREET.guest(nil)
	if yes(PedIsValid, v.ped) then
		try(PedDismissAlly, gPlayer, v.ped)
		try(PedClearObjectives, v.ped)
		try(PedMakeAmbient, v.ped)
	end
end
function SOCIAL.endVisit()
	local v = T.visit
	if not v then return end
	T.visit = nil
	closeMenu()
	CreateThread(function()
		releaseVisit(v)
		if AreaGetVisible() == v.area and not AreaIsLoading() then
			try(CameraFade, 400, 0)
			Wait(450)
			AreaTransitionXYZ(0, v.back[1], v.back[2], v.back[3])
			for i = 1, 60 do if not AreaIsLoading() then break end Wait(100) end
			try(CameraFade, 500, 1)
		end
		notify("Dorm visit ended")
	end)
end
function SOCIAL.visitDorm(p, where)
	if not SOCIAL.canVisitDorm(p) then notify("Only a girlfriend can invite you into her dorm") return end
	if not SOCIAL.dating(p) then notify("You need to be dating first") return end
	if T.visit or T.out then notify("Finish the current visit or outing first") return end
	if not BM.free() or AreaGetVisible() ~= 0 or BM.busy or yes(PlayerIsInAnyVehicle) then notify("Dorm visits are only available while free-roaming on foot") return end
	local d = DORMS[where]
	if not d then return end
	local bx, by, bz = PlayerGetPosXYZ()
	closeMenu()
	CreateThread(function()
		try(CameraFade, 400, 0)
		Wait(450)
		AreaTransitionXYZ(d.area, d.x, d.y, d.z)
		for i = 1, 60 do if not AreaIsLoading() then break end Wait(100) end
		if AreaGetVisible() ~= d.area then
			try(CameraFade, 500, 1)
			notify("Couldn't load " .. d.name)
			return
		end
		local q = SOCIAL.bringPerson(p)
		if not q then
			AreaTransitionXYZ(0, bx, by, bz)
			try(CameraFade, 500, 1)
			notify(p[2] .. " couldn't make it")
			return
		end
		try(PedSetPedToTypeAttitude, q, 13, 4)
		try(PedRecruitAlly, gPlayer, q)
		T.visit = {p = p, ped = q, area = d.area, back = {bx, by, bz}}
		STREET.guest(q)
		try(CameraFade, 500, 1)
		UI.toast(p[2], where == "jimmy" and "Welcome to my place!" or "Come on in, Jimmy.", "phone")
	end)
end
local function runVisit()
	local v = T.visit
	if v and (AreaGetVisible() ~= v.area or yes(MissionActive) or not yes(PedIsValid, v.ped)) then releaseVisit(v) end
end

-- ============================================================ bringing somebody along
findPerson = function(p, x, y)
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
local function partnerPed(p)
	if T.visit and T.visit.p == p and yes(PedIsValid, T.visit.ped) then return T.visit.ped end
	if T.out and T.out.p == p and yes(PedIsValid, T.out.ped) then return T.out.ped end
	local x, y = PlayerGetPosXYZ()
	return findPerson(p, x, y)
end
function SOCIAL.canKiss(p)
	if not SOCIAL.dating(p) then return false end
	local q = partnerPed(p)
	if not q then return false end
	local x, y = PlayerGetPosXYZ()
	local px, py = PedGetPosXYZ(q)
	return px and (px - x) * (px - x) + (py - y) * (py - y) <= 9
end
function SOCIAL.kiss(p)
	if not SOCIAL.dating(p) then notify("You need to be dating first") return end
	if T.kiss then notify("Give it a moment") return end
	local q = partnerPed(p)
	if not q then notify(p[2] .. " needs to be nearby") return end
	local x, y = PlayerGetPosXYZ()
	local px, py = PedGetPosXYZ(q)
	if not px or (px - x) * (px - x) + (py - y) * (py - y) > 9 then notify("Move closer first") return end
	if BM.busy or yes(MissionActive) or yes(PlayerIsInAnyVehicle) then notify("Not right now") return end
	if T.holding and T.holding.p == p then SOCIAL.stopHolding() end
	if SOCIAL.jealousy then SOCIAL.jealousy(p) end
	closeMenu()
	T.kiss = true
	CreateThread(function()
		try(PedSetStationary, q, false)
		try(PedStop, q)
		try(PedClearObjectives, q)
		try(PedFaceObject, gPlayer, q, 2, 1)
		try(PedFaceObject, q, gPlayer, 3, 1)
		try(PedLockTarget, q, gPlayer, 3)
		try(PedLockTarget, gPlayer, q, 3)
		try(PedSetEmotionTowardsPed, q, gPlayer, 8)
		Wait(500)
		local node = "/Global/Player/Social_Actions/MakeOut/Makeout/GrappleAttempt"
		local kiss = node .. "/Kisses"
		try(PedSetActionNode, gPlayer, node, "Act/Player.act")
		local started = false
		for i = 1, 150 do
			if yes(PedIsPlaying, gPlayer, kiss, true) then started = true break end
			Wait(20)
		end
		if started then
			for i = 1, 500 do
				if not yes(PedIsPlaying, gPlayer, kiss, true) and not yes(PedIsPlaying, q, kiss, true) then break end
				Wait(20)
			end
			change(p, 5)
			LIFE.count("kisses")
			LIFE.earn(25)
			UI.toast(p[2], "That was nice.", "gold")
		else notify(p[2] .. " isn't ready for that right now") end
		try(PedLockTarget, gPlayer, -1, 3)
		try(PedLockTarget, q, -1, 3)
		if not T.out and not T.visit and yes(PedIsValid, q) then try(PedMakeAmbient, q) try(PedWander, q, 0) end
		T.kiss = nil
	end)
end
function SOCIAL.holding() return T.holding end
function SOCIAL.stopHolding()
	local h = T.holding
	if not h then return end
	T.holding = nil
	if yes(PedIsValid, h.ped) then
		if T.out or T.visit then try(PedRecruitAlly, gPlayer, h.ped)
		else
			try(PedDismissAlly, gPlayer, h.ped)
			try(PedClearObjectives, h.ped)
			try(PedMakeAmbient, h.ped)
		end
	end
	STREET.guest(T.out and T.out.ped or T.visit and T.visit.ped or nil)
	if T.loveLoaded then try(UnLoadAnimationGroup, "NPC_Love") T.loveLoaded = nil end
end
function SOCIAL.holdHands(p)
	if T.holding and T.holding.p == p then SOCIAL.stopHolding() return end
	if not SOCIAL.dating(p) then notify("You need to be dating first") return end
	local q = partnerPed(p)
	if not q then notify(p[2] .. " needs to be nearby") return end
	local x, y = PlayerGetPosXYZ()
	local px, py = PedGetPosXYZ(q)
	if not px or (px - x) * (px - x) + (py - y) * (py - y) > 16 then notify("Move closer first") return end
	if BM.busy or yes(MissionActive) or yes(PlayerIsInAnyVehicle) then notify("Not right now") return end
	if T.holding then SOCIAL.stopHolding() end
	if not T.loveTreeLoaded then T.loveTreeLoaded = try(LoadActionTree, "Act/Conv/3_01.act") end
	local ok = try(LoadAnimationGroup, "NPC_Love")
	T.loveLoaded = ok
	try(PedStop, q)
	try(PedClearObjectives, q)
	try(PedFaceObjectNow, gPlayer, q, 2)
	try(PedFaceObjectNow, q, gPlayer, 2)
	try(PedRecruitAlly, gPlayer, q, true)
	if SOCIAL.jealousy then SOCIAL.jealousy(p) end
	T.holding = {p = p, ped = q}
	STREET.guest(q)
	UI.toast(p[2], "You take " .. p[2] .. "'s hand.", "phone")
end
local function runHolding()
	local h = T.holding
	if not h then return end
	if not yes(PedIsValid, h.ped) or yes(PedIsDead, h.ped) or yes(MissionActive) or yes(PlayerIsInAnyVehicle) then SOCIAL.stopHolding() return end
	local x, y = PlayerGetPosXYZ()
	local px, py = PedGetPosXYZ(h.ped)
	if px and (px - x) * (px - x) + (py - y) * (py - y) > 36 and GetTimer() > (h.push or 0) then
		h.push = GetTimer() + 2500
		try(PedMoveToObject, h.ped, gPlayer, 1, 1)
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
	if o and T.holding and T.holding.ped == o.ped and SOCIAL.stopHolding then SOCIAL.stopHolding() end
	T.out = nil
	if not o then return end
	STREET.guest(nil)
	if yes(PedIsValid, o.ped) then
		try(PedDismissAlly, gPlayer, o.ped)
		try(PedClearObjectives, o.ped)
		try(PedMakeAmbient, o.ped)
	end
	if WP.user and WP.user.name == o.label then WP.clear(true) end
	if good and o.mode == "race" then UI.toast(o.p[2], text, "gold")
	elseif good then
		local n = 12
		if o.place[1] == o.p[5] then n = n + 5 end
		if o.invited then n = n + 4 end
		change(o.p, n)
		LIFE.count("outings")
		LIFE.earn(o.mode and 250 or 100)
		local ok, max = try(PedGetMaxHealth, gPlayer)
		if ok and max then PlayerSetHealth(max) end
		UI.toast("A good time with " .. o.p[2], text, "gold")
		try(SoundPlayAmbientSpeechEvent, o.ped, "THANKS_JIMMY")
	else UI.toast(o.p[2], text, o.mode and "phone" or "bad") end
end
function SOCIAL.cancel()
	if T.out and T.out.mode then endOuting("See you later, Jimmy!")
	elseif T.out then change(T.out.p, -3) endOuting("Oh. Okay. Another time, then.") end
end
function SOCIAL.out() return T.out end
local function heading(o, l) -- the next place
	if WP.user and WP.user.name == o.label then WP.clear(true) end
	o.place, o.label, o.there, o.t = l, l[1] .. " with " .. o.p[2], nil, GetTimer()
	WP.set(o.label, l[2], l[3], l[4], 0)
end
function SOCIAL.goOut(p, place, invited, mode, more) -- mode: "stay", "day" with more places, "race" (together.lua)
	if entry(p).like < 10 and not invited then UI.toast(p[2], "I hardly know you.", "phone") return end
	if not canMeet() then return end
	local e = entry(p)
	if mode and mode ~= "stay" and SOCIAL.did(p, mode) then notify("Tomorrow again with " .. p[2]) return end
	if not invited and e.day == LIFE.data().day and e.did and e.did.out then notify("You already went out with " .. p[2] .. " today") return end
	closeMenu()
	CreateThread(function()
		STREET.dismiss(true)
		local q = SOCIAL.bringPerson(p)
		if not q then notify(p[2] .. " can't make it") return end
		if mode ~= "stay" then today(p, mode or "out") end
		e.att = nil
		try(PedSetPedToTypeAttitude, q, 13, 4)
		try(PedRecruitAlly, gPlayer, q)
		T.out = {p = p, ped = q, t = GetTimer(), invited = invited, mode = mode, more = more or {}}
		if SOCIAL.dating(p) and mode ~= "race" then SOCIAL.jealousy(p) end
		STREET.guest(q)
		if not place then UI.toast(p[2], "I'm with you. Where are we going?", "phone") return end
		heading(T.out, place)
		UI.toast(p[2], mode == "race" and "Race you to the " .. place[1] .. "!" or "Let's go to the " .. place[1] .. "!", "phone")
	end)
end
local function runOuting(now)
	local o = T.out
	if not o then return end
	if yes(MissionActive) then endOuting("You're busy, I see. Another time!") return end
	if not yes(PedIsValid, o.ped) then endOuting("I had to go. See you!") return end
	if yes(PedIsDead, o.ped) then change(o.p, -10) endOuting("Ouch. That was NOT fun.") return end
	if o.mode ~= "stay" and now - o.t > 900000 then change(o.p, -5) endOuting("This is taking forever. I'm going home.") return end
	if AreaGetVisible() ~= 0 then return end
	if o.mode == "race" then TOGETHER.race(o, now) return end
	local x, y, z = PlayerGetPosXYZ()
	local dx, dy = 1000, 0
	if o.place then dx, dy = x - o.place[2], y - o.place[3] end
	local px, py = PedGetPosXYZ(o.ped)
	local d = (px - x) * (px - x) + (py - y) * (py - y)
	if dx * dx + dy * dy < 200 and not yes(PlayerIsInAnyVehicle) then
		if d > 100 then
			local h = PedGetHeading(gPlayer)
			try(PedSetPosXYZ, o.ped, x + math.sin(h) * 2, y - math.cos(h) * 2, z + 0.1)
		end
		o.there = o.there or now
		if now - o.there > 4000 and o.more[1] then
			UI.toast(o.p[2], "That was fun. Now the " .. o.more[1][1] .. "!", "phone")
			heading(o, table.remove(o.more, 1))
		elseif now - o.there > 4000 then endOuting("You hung out at the " .. o.place[1] .. " and feel great", true) end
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
	if not i then notify("Too late") return end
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
		if entry(p).like >= 20 and not SOCIAL.did(p, "out") then table.insert(may, p) if SOCIAL.steady(p) then table.insert(may, p) table.insert(may, p) end end
	end
	if table.getn(may) == 0 then return end
	local p = may[math.random(table.getn(may))]
	T.inv = {p = p, place = SOCIAL.favourite(p), t = now}
	if not PHONE.invite(p[1]) then PHONE.receive(p[1], "Want to hang out at the " .. T.inv.place[1] .. "?") end -- a call or a message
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
						if SOCIAL.steady(p) then UI.toast(p[2], "Careful! It's me!", "phone")
						elseif entry(p).like > 5 then change(p, -12) UI.toast(p[2], "What was THAT for?!", "bad") end
					end
				end
			end
		end
	end
end
SOCIAL.env = {apply = function() LIFE.apply() end, partner = function() return SOCIAL.activePartner() end,
	name = function(p) return p[2] end, is = function(q, p) local ok, m = try(PedGetModelId, q) return ok and m == p[3] end, once = today, did = SOCIAL.did, out = function() return T.out end,
	places = function() return SOCIAL.places() end, favourite = function(p) return SOCIAL.favourite(p) end, pay = function(c) return GARAGE.pay(c) end, give = function(c) giveMoney(c) end, close = function() closeMenu() end,
	go = function(p, l, mode) local place = l and table.remove(l, 1) SOCIAL.goOut(p, place, true, mode, l) end, job = function(f) CreateThread(function() f(Wait) end) end,
	finish = function(o, text, good) if T.out == o then endOuting(text, good) end end, team = function(p) CLUB.team(p) end}
function SOCIAL.reset() T = {t = 0} end
function SOCIAL.update(now)
	if now < T.t and T.t - now < 2000 then return end
	T.t = now + 500
	runOuting(now)
	runRide(now)
	runVisit()
	runHolding()
	invites(now)
	quarrels(now)
end
