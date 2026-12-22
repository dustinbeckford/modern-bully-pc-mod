-- BULLY MODERN - the people around Jimmy: who is a rival, what the cliques think of him, who greets him when they meet,
-- and when somebody has time. Friendship itself is in social.lua, the messages in phone.lua. Lua 5.0, nothing waits.
-- It is about friends and quarrels at school; going steady stays as innocent as in social.lua.
CIRCLE = {}
local try, yes, num = BM.try, BM.yes, BM.num
local T = {t = 0, seen = {}, greet = {}, taunt = {}}
local JIMMY = 13

-- the game's own cliques, and who of Jimmy's contacts belongs to which (6 = no clique)
CIRCLE.CLIQUES = {{1, "Nerds"}, {2, "Jocks"}, {3, "Townies"}, {4, "Greasers"}, {5, "Preppies"}, {11, "Bullies"}}
local CLIQUE = {petey = 6, russell = 11, zoe = 3, beatrice = 1, lola = 4, pinky = 5, mandy = 2, gord = 5, kirby = 2, cornelius = 1,
	vance = 4, trent = 11, algie = 1, casey = 2, norton = 4, omar = 3}
local BANDS = {{75, "Respected"}, {55, "Liked"}, {40, "Neutral"}, {20, "Disliked"}, {0, "Hated"}}
function CIRCLE.cliqueOf(p) return CLIQUE[p[1]] or 6 end
function CIRCLE.cliqueName(f) for _, c in ipairs(CIRCLE.CLIQUES) do if c[1] == f then return c[2] end end return "No clique" end
function CIRCLE.respect(f) return math.max(0, math.min(100, num(GetFactionRespect, f) or 50)) end
function CIRCLE.band(r) for _, b in ipairs(BANDS) do if r >= b[1] then return b[2] end end return BANDS[table.getn(BANDS)][2] end
local function nudge(f, n)
	if f == 6 then return end
	try(SetFactionRespect, f, math.max(0, math.min(100, CIRCLE.respect(f) + n)))
end
-- how fast somebody warms to Jimmy: a quarter slower when his clique hates him, a quarter faster when it respects him
function CIRCLE.warmth(p)
	local f = CIRCLE.cliqueOf(p)
	if f == 6 then return 1 end
	return 0.75 + CIRCLE.respect(f) / 200
end

local function any(t) return t[math.random(table.getn(t))] end
local function say(p, text, kind) UI.toast(p[2], text, kind or "phone") end
local function index(p) for n, q in ipairs(SOCIAL.PEOPLE) do if q == p then return n end end return 1 end
local function on() return BM.S.circle_rivals ~= false end

-- ============================================================ time: class, and an hour or so with their own friends
local function clock() local h, m = ClockGet() return (h or 12) + (m or 0) / 60 end
local function inClass(t) return (t >= 9 and t < 11.5) or (t >= 13 and t < 15.5) end
CIRCLE.inClass = function() return inClass(clock()) end
-- nil = free; else what they say, and a short word for the menu
function CIRCLE.away(p)
	local t = clock()
	if CIRCLE.cliqueOf(p) ~= 3 and inClass(t) then return "I'm in class right now. Text you after!", "In class" end -- townies don't go to school
	local seed = math.mod((LIFE.data().day or 0) * 7 + index(p) * 13, 11)
	if seed >= 8 then return end -- a free day
	local from = 15.5 + math.mod(seed, 5)
	local long = SOCIAL.steady(p) and 1 or 1.5
	if t >= from and t < from + long then return "I'm out with my friends right now. Later, okay?", "With friends" end
end

-- ============================================================ rivals
local function entry(p) return SOCIAL.entry(p) end
function CIRCLE.rival(p) return entry(p).rival == true end
local function makeRival(p)
	local e = entry(p)
	if e.rival or SOCIAL.steady(p) then return end
	e.rival, e.hits = true, 0
	nudge(CIRCLE.cliqueOf(p), -5)
	LIFE.count("rivals")
	UI.toast(p[2] .. " is your rival now", "A present can still make it right", "bad")
end
-- social.lua: Jimmy hit a friend
function CIRCLE.hit(p)
	local e = entry(p)
	e.hits = (e.hits or 0) + 1
	if on() and e.like <= 10 and e.hits >= 3 then makeRival(p) end
end
-- what a rival says instead of yes; nil when he isn't one
function CIRCLE.refuse(p)
	if not CIRCLE.rival(p) then return end
	return any({"Get lost, Hopkins.", "After what you did? No way.", "Talk to me when you've said sorry. With a present."})
end
local function peace(p)
	local e = entry(p)
	e.rival, e.hits = nil, 0
	nudge(CIRCLE.cliqueOf(p), 3)
	UI.toast(p[2], "Okay. We're good again.", "gold")
end
-- social.lua, after a good outing
function CIRCLE.outing(p) nudge(CIRCLE.cliqueOf(p), 2) end

-- ============================================================ meeting them around school and town
local STEADY_HI = {"Hey, you! I was hoping I'd run into you.", "There you are! Walk with me for a bit?", "Hi, Jimmy! Don't forget, we're hanging out soon.",
	"Everybody's looking at us. Let them look.", "I saved you a seat at lunch. Where were you?", "You look like you got into trouble again."}
local FRIEND_HI = {"Hey, Jimmy!", "What's up, Hopkins?", "Oh, hi! Good to see you.", "Jimmy! Over here!", "Staying out of trouble?"}
local RIVAL_HI = {"Well, look who it is.", "You've got some nerve showing your face here.", "Keep walking, Hopkins.", "You and me. Right now."}
local function free() return BM.free() and not BM.busy and not yes(MissionActive) end
local function meet(now, q, p)
	local e, id = entry(p), p[1]
	local out = SOCIAL.out()
	if out and out.ped == q then return end
	if SOCIAL.steady(p) then
		-- always on Jimmy's side, whatever the clique thinks of him right now
		try(PedSetPedToTypeAttitude, q, JIMMY, 4)
		if num(PedGetTargetPed, q) == gPlayer and yes(PedIsInCombat, q) then try(PedClearObjectives, q) end
		if now > (T.greet[id] or 0) then
			T.greet[id] = now + 240000
			say(p, any(STEADY_HI))
		end
	elseif CIRCLE.rival(p) then
		if not on() or now < (T.taunt[id] or 0) or yes(PlayerIsInAnyVehicle) then return end
		T.taunt[id] = now + 480000
		say(p, any(RIVAL_HI), "bad")
		if math.random(100) <= 50 then
			try(PedSetPedToTypeAttitude, q, JIMMY, 0)
			try(PedAttack, q, gPlayer, 3)
		end
	elseif e.like >= 30 then
		try(PedSetPedToTypeAttitude, q, JIMMY, 4)
		if now > (T.greet[id] or 0) then
			T.greet[id] = now + 600000
			say(p, any(FRIEND_HI))
			if SOCIAL.today(p, "met") then SOCIAL.change(p, 1) end -- seeing each other counts too, once a day
		end
	end
end
local function scan(now)
	if not free() then return end
	local x, y, z = PlayerGetPosXYZ()
	local t = {PedFindInAreaXYZ(x, y, z, 7)}
	table.remove(t, 1)
	for _, q in ipairs(t) do
		if q ~= gPlayer and yes(PedIsValid, q) and not yes(PedIsDead, q) then
			local m = num(PedGetModelId, q)
			for _, p in ipairs(SOCIAL.PEOPLE) do if p[3] == m then meet(now, q, p) break end end
		end
	end
end

-- ============================================================ messages: the steady one's mornings and evenings, rivals, the cliques
local MORNING = {"Morning! See you at school.", "Good luck in class today!", "Breakfast was gross. Lunch together?", "Don't be late for class, okay?"}
local NIGHT = {"Night, Jimmy. Today was fun.", "Sleep well. See you tomorrow!", "Thanks for today. Really.", "Don't stay up too late!"}
local TAUNT = {"Watch your back, Hopkins.", "Everybody knows what you did.", "Don't think I forgot.", "You'd better stay out of my way."}
local function partner() return SOCIAL.env.partner() end
local function texts(now)
	if not free() then return end
	local t = clock()
	local p = partner()
	if p then
		if t >= 7 and t < 9 and SOCIAL.today(p, "morning") then PHONE.receive(p[1], any(MORNING)) return end
		if t >= 21 and t < 23 and SOCIAL.today(p, "night") then PHONE.receive(p[1], any(NIGHT)) return end
	end
	if on() and now > (T.nextTaunt or 0) then
		T.nextTaunt = now + math.random(300000, 600000)
		for _, q in ipairs(SOCIAL.PEOPLE) do
			if CIRCLE.rival(q) and math.random(100) <= 30 and SOCIAL.today(q, "taunt") then PHONE.receive(q[1], any(TAUNT)) return end
		end
	end
end
-- the cliques: a word from somebody in it when their opinion of Jimmy moves a step
local function cliques()
	local d = LIFE.data()
	if type(d.bands) ~= "table" then d.bands = {} end
	for _, c in ipairs(CIRCLE.CLIQUES) do
		local b = CIRCLE.band(CIRCLE.respect(c[1]))
		local was = d.bands[c[1]]
		d.bands[c[1]] = b
		if was and was ~= b and free() then
			local from = "nobody"
			for _, p in ipairs(SOCIAL.PEOPLE) do if CLIQUE[p[1]] == c[1] and entry(p).like >= 10 and not CIRCLE.rival(p) then from = p[1] break end end
			PHONE.receive(from, "Word is, the " .. c[2] .. " think you're " .. string.lower(b) .. " now.")
			return
		end
	end
end

function CIRCLE.reset() T = {t = 0, seen = {}, greet = {}, taunt = {}} end
function CIRCLE.update(now)
	if now < T.t and T.t - now < 2000 then return end
	T.t = now + 1000
	scan(now)
	for _, p in ipairs(SOCIAL.PEOPLE) do if CIRCLE.rival(p) and entry(p).like >= 25 then peace(p) end end
	if now > (T.msgT or 0) then
		T.msgT = now + 10000
		texts(now)
		cliques()
	end
end
