-- BULLY MODERN - Jimmy's phone: a short press of D-pad up opens it. Messages, contacts, jobs, garage, map and camera, and calls that
-- come while he walks around. How it looks is in handset.lua. D-pad up = answer, yes. D-pad
-- down = ignore, no. Neither is held, so both keep their other meaning. Messages are kept in the save (LIFE.data().mail, the newest first).
PHONE = {CALLS = {"Off", "Now and then", "Often"}}
local try, yes, num, notify = BM.try, BM.yes, BM.num, BM.notify
local UP, DOWN, TAP, MOST = 2, 3, 350, 24
local EVERY = {["Now and then"] = {480000, 840000}, Often = {150000, 300000}}
local OTHERS = {courier = "Courier office", club = "Fight club", nobody = "Unknown number"}
local ANSWERS = {"Hey! Nothing much going on here.", "Did you see what happened in class?", "Stay out of trouble, Hopkins.", "We should do something soon!",
	"Gary is up to something again, I'm telling you.", "Crabblesnitch was looking for you.", "The food today... don't ask.", "Thanks for writing. Made my day."}
local CHAT = {"Prefects at the gate. Take the long way round.", "Somebody put a stink bomb in my locker. Was that you?", "Did you do the homework? Asking for a friend.",
	"I found a shortcut to town. I'll show you some time.", "Don't go near the cafeteria today. Trust me.", "Burton made us run laps for an hour. I hate him.",
	"Heard you were in a fight again. Did you win?", "Is there really a monster in the basement?"}
local HELLO = {"Jimmy! What's up?", "Oh, hey Hopkins.", "Hello? Ah, it's you!", "Make it quick, I'm in the library."}
local STORY = {"I was just thinking how boring it is here today.", "You won't believe who fell into the pool today.", "They're serving the green stuff for dinner again.",
	"Somebody let the rats out in the lab. Everyone was on the tables!", "I got detention. For laughing. Can you believe it?", "I saw a prefect trip over his own feet. Best day ever."}

local WRITES = {"Hey, what's up?", "Anything going on today?", "Bored. You?", "Still alive over there?", "Did I miss anything?", "Let's do something soon."}

local Q = {at = {}, queue = {}}
local C -- the call: who, name, phase (dial, ring, talk, ask), lines, i = line, t = since, ask, yes, no, missed
local function any(list) return list[math.random(table.getn(list))] end
local function person(id) for n, p in ipairs(SOCIAL.PEOPLE) do if p[1] == id then return p, n end end end
local function nameOf(id) -- and a number for the colour of the picture
	local p, n = person(id)
	return p and p[2] or OTHERS[id] or "Unknown number", n
end
PHONE.nameOf = nameOf

-- ============================================================ messages
local function mail() return LIFE.data().mail end
function PHONE.unread() local n = 0 for _, m in ipairs(mail()) do if m.new then n = n + 1 end end return n end
function PHONE.newest() for _, m in ipairs(mail()) do if m.new then return m end end end
function PHONE.thread(who) -- everything to and from one person
	local t = {}
	for _, m in ipairs(mail()) do if m.who == who then table.insert(t, m) end end
	return t
end
local function keep(m)
	local l = mail()
	table.insert(l, 1, m)
	while table.getn(l) > MOST do table.remove(l) end
end
function PHONE.receive(who, text)
	local open = Q.look == who and PHONE.up() and gStack[table.getn(gStack)].name == "p_message"
	keep({who = who, text = text, new = not open or nil})
	UI.toast(nameOf(who), text, "phone")
	try(SoundPlay2D, "NavUp")
end
function PHONE.answer(who)
	keep({who = who, text = any(WRITES), me = true})
	table.insert(Q.queue, {who = who, text = any(ANSWERS), t = GetTimer() + math.random(3000, 7000)})
end

-- ============================================================ calls
function PHONE.busy() return C ~= nil end
local function hangUp(line)
	if line then UI.toast(C.name, line, "phone") end
	C = nil
end
local function lost() -- nobody picked up
	local c = C
	C = nil
	if c.phase == "ring" and c.missed then PHONE.receive(c.who, c.missed) end
end
local function phase(p, now) C.phase, C.t = p, now end
local function runCall(now, up, down)
	local age = now - C.t
	if C.phase == "ring" then
		if now > (C.bell or 0) then -- two short rings, then a pause
			C.rings = (C.rings or 0) + 1
			if math.mod(C.rings, 2) == 1 then C.bell = now + 180 else C.bell = now + 1300 end
			try(SoundPlay2D, "ButtonUp")
		end
		if up then try(SoundPlay2D, "ButtonDown") phase("talk", now)
		elseif down or age > 14000 then lost() end
	elseif C.phase == "dial" then
		if down then C = nil elseif age > 2500 then phase("talk", now) end
	elseif C.phase == "talk" then
		if age > 3600 or up and age > 300 then
			C.i = C.i + 1
			if C.lines[C.i] then phase("talk", now) elseif C.ask then phase("ask", now) else hangUp() end
		end
	elseif up then
		local f = C.yes
		hangUp()
		f()
	elseif down or age > 14000 then hangUp(C.no or "Okay. Another time, then.") end
end
local function begin(c, now)
	c.i, c.t, c.phase, c.name = 1, now, c.phase or "ring", nameOf(c.who)
	C = c
end
function PHONE.draw(now)
	if PHOTO.on() then HAND.hide() else HAND.draw(C, now) end
end
function PHONE.up() -- the phone itself is to be seen, not the big map opened from it
	if not gMenuOpen or gMenuMode ~= "phone" or BM.TABS ~= PHONE.TABS then return false end
	local top = gStack[table.getn(gStack)]
	return top ~= nil and not BM.PAGES[top.name].custom
end
-- from social.lua when somebody wants to hang out; false: not now, send a message instead
function PHONE.invite(who)
	local i = SOCIAL.invite()
	if S.calls == "Off" or not i or not PHONE.calm(GetTimer()) or math.random(2) == 1 then return false end
	local ask = "Want to hang out at the " .. i.place[1] .. "?"
	begin({who = who, lines = {any(HELLO)}, ask = ask, yes = SOCIAL.accept, missed = ask}, GetTimer())
	return true
end
function PHONE.call(p) -- Jimmy calls somebody
	if C then notify("You're on the phone already") return end
	if not BM.free() or BM.busy then notify("Not right now") return end
	if SOCIAL.busy(p) then return end -- a rival, or in class or out with friends: no answer
	closeMenu()
	local c = {who = p[1], phase = "dial"}
	if SOCIAL.today(p, "call") then
		if SOCIAL.like(p) < 10 then c.lines = {"Hopkins? Who gave you this number?", "Well... see you around, I guess."}
		else c.lines = {any(HELLO), any(STORY)} end
		SOCIAL.change(p, 2)
		if SOCIAL.like(p) >= 10 and not SOCIAL.did(p, "out") and not SOCIAL.out() then
			local place = SOCIAL.favourite(p)
			c.ask, c.yes = "Meet at the " .. place[1] .. "?", function() SOCIAL.goOut(p, place) end
		end
	else c.lines = {"We talked already today, Jimmy. See you!"} end
	begin(c, GetTimer())
end
local function somebody(now) -- a call, or a message, out of the blue
	local may, friends = {}, {}
	if not JOBS.active() then table.insert(may, function()
		begin({who = "courier", lines = {"Courier office. Half of our people are ill."}, ask = "One package, double pay. Are you in?", yes = function() JOBS.start(2) end,
			no = "Pity. We'll ask somebody else.", missed = "We tried to call you. There is a package waiting."}, now)
	end) end
	local foe, prize = CLUB.next()
	if foe and not yes(PlayerIsInAnyVehicle) then table.insert(may, function()
		begin({who = "club", lines = {"You know who this is.", "The warehouse is full tonight, and they want to see you."}, ask = foe .. ", for " .. prize .. ". Coming?", yes = CLUB.fight,
			no = "Thought so. Chicken.", missed = "You didn't pick up. Scared? The warehouse is open."}, now)
	end) end
	for _, p in ipairs(SOCIAL.PEOPLE) do if SOCIAL.like(p) >= 20 then table.insert(friends, p) end end -- those who like him enough to get in touch
	if friends[1] then
		local p = any(friends)
		table.insert(may, function() begin({who = p[1], lines = {any(HELLO), any(STORY), "Anyway, got to go. Bye!"}, missed = "You missed my call."}, now) end)
		table.insert(may, function() PHONE.receive(p[1], any(CHAT)) end)
	end
	if math.random(4) == 1 then table.insert(may, function()
		begin({who = "nobody", lines = {"Good day, sir. Is your refrigerator running?", "Then you'd better go and catch it!", "(Somebody laughs. The line goes dead.)"}}, now)
	end) end
	if may[1] then any(may)() end
end

-- ============================================================ every frame
-- trying on clothes, at the barber or at a shop's counter: the game uses the D-pad there. It sets these two itself
local function browsing()
	if AreaGetVisible() == 0 then return false end
	if type(shared) == "table" and (shared.playerShopping or shared.PlayerInClothingManager) then return true end
	return yes(PedIsPlaying, gPlayer, "/Global/Ambient/MissionSpec/Clothing", true)
end
local function mayUse() return BM.free() and not BM.busy and not browsing() end -- indoors too; not in missions, classes and games
local function quietHere() return AreaGetVisible() == 0 and mayUse() end -- others only call outdoors: what they ask for starts there
function PHONE.calm(now)
	return not C and not gMenuOpen and not PHOTO.on() and quietHere() and not LOCK.kept() and now - (Q.hurt or -99999) > 15000 and not RACE.on() and not SOCIAL.out()
end
local function tap(b, now, off) -- pressed and let go again quickly
	if off then Q.at[b] = BM.down(b) and -1 or nil return false end
	if BM.down(b) then Q.at[b] = Q.at[b] or now return false end
	local t = Q.at[b]
	Q.at[b] = nil
	return t and t >= 0 and now - t < TAP
end
local function plan(now)
	local e = EVERY[S.calls] or EVERY["Now and then"]
	Q.every, Q.next = S.calls, now + math.random(e[1], e[2])
end
function PHONE.open(name) BM.openPhone(name) end
function PHONE.update(now)
	if Q.data ~= LIFE.data() or Q.last and now < Q.last - 1000 then Q, C = {at = {}, queue = {}, data = LIFE.data()}, nil end -- another save
	Q.last = now
	local hp = PlayerGetHealth() or 0
	if hp < (Q.hp or 0) then
		Q.hurt = now
		if PHONE.up() then closeMenu() end -- somebody hits him: put it away
	end
	Q.hp = hp
	local m = Q.queue[1]
	if m and now >= m.t and not C then table.remove(Q.queue, 1) PHONE.receive(m.who, m.text) end
	-- a trigger held: he is aiming, and up and down may be the zoom
	local off = gMenuOpen or PHOTO.on() or yes(IsTypingActive) or BM.down(10) or BM.down(11) or BM.down(12) or BM.down(13)
	local u, d = tap(UP, now, off), tap(DOWN, now, off)
	if C then
		if gMenuOpen or yes(MissionActive) or BM.busy or browsing() then lost() else runCall(now, u, d) end
		return
	end
	if u and S.phone and mayUse() and not LOCK.kept() then PHONE.open() return end
	if S.calls == "Off" then Q.next = nil return end
	if not Q.next or Q.every ~= S.calls then plan(now) end
	if now < Q.next then return end
	if PHONE.calm(now) then plan(now) somebody(now) else Q.next = now + 20000 end
end

-- ============================================================ its pages (the others are the ones of the menu)
local P = BM.PAGES
local toggle, cycle, link, info = BM.items.toggle, BM.items.cycle, BM.items.link, BM.items.info
P.p_home = {title = "HOME", grid = 3, items = function()
	local function app(label, icon, page, r, g, b, badge) return {label = label, icon = icon, colour = {r, g, b}, badge = badge, run = function() BM.push(page) end} end
	return {app("Messages", "msg", "p_inbox", 52, 199, 89, PHONE.unread), app("Contacts", "people", "t_friends", 142, 148, 166, function() return SOCIAL.invite() and 1 or 0 end),
		app("Map", "map", "t_map", 60, 140, 250), app("Jobs", "jobs", "t_act", 246, 156, 50), app("Garage", "garage", "t_garage", 232, 72, 84),
		app("Fighting", "fight", "fight", 150, 92, 232), app("Camera", "camera", "p_camera", 84, 90, 106), app("Jimmy", "jimmy", "t_jimmy", 244, 190, 48),
		app("Settings", "gear", "p_options", 112, 120, 136)}
end}
P.p_inbox = {title = "MESSAGES", items = function() -- one line for everybody who wrote
	local items, seen = {}, {}
	for _, e in ipairs(mail()) do
		local m = e
		if not seen[m.who] then
			local it = {label = nameOf(m.who) .. "  >", who = m.who, sub = HAND.begins((m.me and "You: " or "") .. m.text, 34), run = function()
				Q.look = m.who
				for _, o in ipairs(PHONE.thread(m.who)) do o.new = nil end
				BM.push("p_message")
			end}
			seen[m.who] = it
			table.insert(items, it)
		end
		if m.new then seen[m.who].new = true end
	end
	if not items[1] then return {info("No messages yet")} end
	table.insert(items, {label = "Delete all", sub = "Empties the inbox", run = function() LIFE.data().mail = {} end})
	return items
end}
P.p_message = {title = "MESSAGE", chat = function() return Q.look end, items = function()
	local who = Q.look
	if not who then return {info("Deleted")} end
	local items, p, n = {}, person(who)
	local inv = SOCIAL.invite()
	local function add(label, f) table.insert(items, {label = label, run = f}) end
	if p and inv and inv.p == p then add("Accept", SOCIAL.accept) end
	if p then
		add("Write back", function() SOCIAL.text(p) end)
		add("Call " .. p[2], function() PHONE.call(p) end)
		add("More about " .. p[2] .. "  >", function() BM.push("person" .. n) end)
	elseif who == "courier" then add("Take a package", function() JOBS.start() end)
	elseif who == "club" then add("Go and fight", CLUB.fight) end
	add("Delete", function()
		local l = mail()
		for i = table.getn(l), 1, -1 do if l[i].who == who then table.remove(l, i) end end
		Q.look = nil
		BM.back()
	end)
	return items
end}
P.p_camera = {title = "CAMERA", items = function()
	return {{label = "First person", value = function() return S.first_person and "On" or "Off" end, run = function() BM.setFirstPerson(not S.first_person) end},
		cycle("First person FOV", "fp_fov", {70, 75, 80, 85, 90, 95, 100, 110}, tostring), toggle("First person: hide body", "fp_hide_body"),
		cycle("First person: head movement", "fp_head", FPV.HEADS, tostring), {label = "Photo mode", run = PHOTO.start}}
end}
P.p_options = {title = "SETTINGS", items = function()
	return {toggle("Short D-pad Up opens it", "phone"), cycle("Calls", "calls", PHONE.CALLS, tostring),
		cycle("Wallpaper", "phone_wall", HAND.WALLS, tostring), cycle("Menu colour", "ui_accent", BM.names(UI.ACCENTS), tostring),
		{label = "Ring me now", desc = "Somebody gets in touch at once. Only outdoors, and not while something else is going on.", run = function()
			closeMenu()
			if S.calls == "Off" then notify("Calls are off") return end
			Q.every, Q.next, Q.hurt = S.calls, GetTimer() + 1500, nil
		end}}
end}
PHONE.TABS = {{"HOME", "p_home"}} -- one "tab": L1 / R1 go back to the home screen
