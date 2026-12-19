-- BULLY MODERN - the tabs of the menu, the pages of the new systems, and what every entry means.
-- The older pages (travel, waypoint, graphics, controller ...) are in main.lua.

local P = BM.PAGES
local toggle, cycle, link, info = BM.items.toggle, BM.items.cycle, BM.items.link, BM.items.info
local push, notify = BM.push, BM.notify
local function dollars(c) return "$" .. string.format("%.2f", c / 100) end
local function whole(k) return math.floor(LIFE.stat(k)) end
local function dist(m)
	if m >= 1000 then return string.format("%.1f km", m / 1000) end
	return math.floor(m) .. " m"
end

BM.TABS = {{"MAP", "t_map"}, {"FRIENDS", "t_friends"}, {"ACTIVITIES", "t_act"}, {"GARAGE", "t_garage"}, {"JIMMY", "t_jimmy"},
	{"WORLD", "t_world"}, {"CHEATS", "t_cheats"}, {"SETTINGS", "t_settings"}}
BM.MAIN = BM.TABS -- the phone has others (phone.lua)

-- ============================================================ map
P.t_map = {title = "MAP", items = function()
	local items = {{label = "Open the map  >", run = function() WP.openMap() end}, link("Waypoint", "waypoint"), link("Fast travel", "travel"),
		link("Available missions", "wpmissions"), link("Current objective", "objective"), link("Guidance options", "wpoptions")}
	if WP.user then
		table.insert(items, 2, {label = "Clear waypoint", desc = "Takes the marker off the map.", value = function() return WP.user and WP.user.name or "" end, run = function() WP.clear() end})
	end
	return items
end}

-- ============================================================ friends
P.t_friends = {title = "FRIENDS", items = function()
	local items = {}
	local i, o = SOCIAL.invite(), SOCIAL.out()
	if i then
		table.insert(items, {label = i.p[2] .. " wants to hang out", value = function() return "Accept" end, run = SOCIAL.accept,
			desc = "At the " .. i.place[1] .. ". Invitations go away after a few minutes."})
	end
	if o then
		table.insert(items, {label = "Say goodbye to " .. o.p[2], run = SOCIAL.cancel,
			desc = "You're on the way to the " .. o.place[1] .. ". Leaving early is not very nice."})
	end
	if BM.TABS == BM.MAIN then
		table.insert(items, {label = "Jimmy's phone  >", run = function() PHONE.open() end, value = function() local n = PHONE.unread() return n > 0 and n .. " new" or "" end})
	end
	table.insert(items, link("People and crew", "street"))
	for n, p in ipairs(SOCIAL.PEOPLE) do
		local who, page = p, "person" .. n
		table.insert(items, {label = who[2] .. "  >", who = who[1], value = function() return SOCIAL.status(who) end, part = SOCIAL.like(who) / 100, run = function() push(page) end,
			desc = "Friends come along, help in fights and write to you by themselves.", side = function()
				return {{"Friendship", math.floor(SOCIAL.like(who)) .. " %", SOCIAL.like(who) / 100}, {"Likes", who[4]}, {"Favourite place", SOCIAL.favourite(who)[1]}}
			end})
	end
	return items
end}
for n, p in ipairs(SOCIAL.PEOPLE) do
	local who, num = p, n
	local function bar()
		return {{"Friendship", math.floor(SOCIAL.like(who)) .. " %", SOCIAL.like(who) / 100}, {"Status", SOCIAL.status(who)}, {"Likes", who[4]},
			{"Favourite place", SOCIAL.favourite(who)[1]}}
	end
	P["person" .. n] = {title = string.upper(who[2]), who = who[1], items = function()
		local items = {
			{label = "Send a message", run = function() SOCIAL.text(who) end, side = bar, desc = "Once a day. Keeps the friendship going. The answer comes a little later."},
			{label = "Call", run = function() PHONE.call(who) end, side = bar, desc = "Talk for a moment, and meet if you like. Counts once a day."},
			{label = "Give a present  >", run = function() push("gift" .. num) end, side = bar, desc = "One a day. The right one counts twice."},
			{label = "Hang out  >", run = function() push("out" .. num) end, side = bar, desc = "Pick a place and go there together. Once a day; needs an acquaintance (10 %)."},
			{label = "Ask for help", run = function() SOCIAL.help(who) end, side = bar, desc = "Joins your crew for free, once a day. Needs a friend (30 %)."},
		}
		if who[6] then
			if not SOCIAL.dating(who) then
				table.insert(items, {label = "Ask to start dating", run = function() SOCIAL.askDating(who) end, side = bar,
					desc = "Needs 60 % friendship. You can date more than one person."})
			elseif SOCIAL.steady(who) then
				if not SOCIAL.isActivePartner(who) then table.insert(items, {label = "Make active companion", run = function() SOCIAL.selectPartner(who) end, side = bar, desc = "Choose who accompanies Jimmy and supplies the Together perks."}) end
				table.insert(items, {label = "Break up", run = function() SOCIAL.askSteady(who) end, side = bar, desc = "End this relationship. Other relationships are unaffected."})
				table.insert(items, 1, {label = "Together  >", run = function() push("together") end, side = bar, desc = "Things for the two of you: stay together, a day out, a race, homework, the fight club as a team."})
			else
				table.insert(items, {label = "Break up", run = function() SOCIAL.askDating(who) end, side = bar, desc = "End this dating relationship. Other relationships are unaffected."})
				table.insert(items, {label = "Ask to go steady", run = function() SOCIAL.askSteady(who) end, side = bar,
					desc = "Needs 70 % friendship. Makes this girlfriend your active companion. " .. who[2] .. ": " .. TOGETHER.about(who)})
			end
		end
		if SOCIAL.dating(who) then
			table.insert(items, {label = "Kiss", run = function() SOCIAL.kiss(who) end, side = bar, desc = "Share a kiss when you're close enough."})
			local held = SOCIAL.holding()
			table.insert(items, {label = held and held.p == who and "Let go" or "Hold hands", run = function() if held and held.p == who then SOCIAL.stopHolding() else SOCIAL.holdHands(who) end end, side = bar, desc = "Walk together hand-in-hand."})
		end
		if SOCIAL.canVisitDorm(who) and SOCIAL.dating(who) then
			table.insert(items, {label = "Invite to Jimmy's dorm", run = function() SOCIAL.visitDorm(who, "jimmy") end, side = bar, desc = "Invite her to spend time in Jimmy's dorm."})
			table.insert(items, {label = "Visit her dorm", run = function() SOCIAL.visitDorm(who, "hers") end, side = bar, desc = "Visit her in the girls' dorm."})
		end
		if SOCIAL.visit() then table.insert(items, 1, {label = "End dorm visit", run = SOCIAL.endVisit, side = bar, desc = "Say goodbye and return outside."}) end
		return items
	end}
	P["gift" .. n] = {title = "A PRESENT FOR " .. string.upper(who[2]), items = function()
		local items = {}
		for _, g in ipairs(SOCIAL.GIFTS) do
			local gift = g
			table.insert(items, {label = gift[1], value = function() return dollars(gift[2]) end, run = function() SOCIAL.gift(who, gift) end, side = bar})
		end
		return items
	end}
	P["out" .. n] = {title = "HANG OUT WITH " .. string.upper(who[2]), items = function()
		local items, fav = {}, SOCIAL.favourite(who)
		local function add(l)
			local e = {label = l[1], run = function() SOCIAL.goOut(who, l) end, side = bar, desc = "It's marked on your map. Walk there together, or drive."}
			if l == fav then e.value = function() return "Favourite" end end
			table.insert(items, e)
		end
		add(fav)
		for _, l in ipairs(SOCIAL.places()) do if l ~= fav then add(l) end end
		return items
	end}
end

P.together = {title = "TOGETHER", items = function()
	local p, items = SOCIAL.env.partner(), {}
	if not p then return {info("You aren't going steady with anybody", function() return "" end)} end
	if SOCIAL.out() then table.insert(items, {label = "Say goodbye to " .. SOCIAL.out().p[2], run = SOCIAL.cancel}) end
	for _, t in ipairs(TOGETHER.items(p)) do table.insert(items, {label = t[1], run = t[2], value = t[3], desc = t[4]}) end
	return items
end}

-- ============================================================ activities
local function challengeSide()
	local t = {}
	for _, c in ipairs(LIFE.challenges()) do table.insert(t, {c.text, c.done and "Done" or c.at .. " / " .. c.goal, c.part}) end
	return t
end
P.t_act = {title = "ACTIVITIES", items = function()
	local items = {}
	if TRAIN.on() then
		table.insert(items, {label = "Leave the practice", run = TRAIN.stop, desc = "Back to where you came from."})
	elseif CLUB.on() then
		table.insert(items, {label = "Give up this fight", run = function() CLUB.quit() closeMenu() end, desc = "It counts as lost."})
	end
	if JOBS.active() then table.insert(items, {label = "Give up the delivery", run = JOBS.cancel, desc = "Your streak starts over."}) end
	local all = table.getn(CLUB.LADDER)
	table.insert(items, {label = "Fight club  >", value = CLUB.title, run = function() push("club") end, side = function()
		return {{"Rank", CLUB.rank() .. " / " .. all, CLUB.rank() / all}, {"Won", whole("wins")}, {"Lost", whole("losses")}, {"Longest survival", whole("waves") .. " waves"}}
	end})
	table.insert(items, link("Combo guide", "guide"))
	table.insert(items, {label = "Combo practice  >", run = function() push("train") end, value = function() local n, t = TRAIN.count() return n .. " / " .. t end})
	table.insert(items, {label = "Courier delivery", run = function() JOBS.start() end, side = function()
		return {{"Delivered", whole("couriers")}, {"Best streak", whole("streak")}}
	end})
	table.insert(items, {label = "Today's challenges  >", run = function() push("chal") end, side = challengeSide})
	table.insert(items, link("Races and drifting", "races"))
	table.insert(items, link("Replay missions", "replay"))
	table.insert(items, {label = "Photo mode", run = PHOTO.start})
	return items
end}
P.club = {title = "FIGHT CLUB", items = function()
	local items, have = {}, CLUB.rank()
	for n, r in ipairs(CLUB.LADDER) do
		local i, rank = n, r
		local state, prize = "Locked", rank.prize
		if i <= have then state, prize = "Won", rank.prize / 4 elseif i == have + 1 then state = "Next" end
		table.insert(items, {label = i .. ".  " .. rank.title, dim = i > have + 1, value = function() return state end, run = function() CLUB.ladder(i) end,
			desc = "Fists only, no prefects, no police, nobody gets expelled.", side = function()
				local t = {}
				for _, f in ipairs(rank) do table.insert(t, {"Opponent", f[2]}) end
				table.insert(t, {"Prize", dollars(prize)})
				table.insert(t, {"XP", 60 + i * 20})
				return t
			end})
	end
	table.insert(items, {label = "Survival", run = CLUB.survival, value = function() return whole("waves") .. " waves" end})
	table.insert(items, {label = "Fight for money", run = CLUB.bet})
	table.insert(items, {label = "Stake", value = function() return dollars(LIFE.data().club.stake or 500) end, adjust = true, run = function(d)
		local c = LIFE.data().club
		c.stake = BM.cycle(CLUB.STAKES, c.stake or 500, d)
	end})
	table.insert(items, {label = "Waypoint to the warehouse", run = function()
		local d = CLUB.DOOR
		WP.set(d[1], d[2], d[3], d[4], 0)
		closeMenu()
	end})
	return items
end}
-- every combo of the style that is on, with what to press
P.guide = {title = "COMBO GUIDE", items = function()
	local st = COMBAT.find(S.fight_style)
	local items = {{label = "Style", value = function() return S.fight_style end, run = function() push("fight") end, desc = "Every style has its own moves. Choose another one here and look again."}}
	if not st or not st.light then
		table.insert(items, info("Jimmy's original moves have no combos"))
		return items
	end
	table.insert(items, {label = "How to read this", run = function() end, desc = (S.fight_advanced and "Fighter controls: these work while you are locked on. Every press counts at once, nothing has to be held. Right stick up = the same as Up + Circle, down = Back + Circle, left = Side + Circle. " or "") .. "Tap = press attack briefly. Hold = keep it down for a moment. Flick = push the left stick up or sideways and let go. Back, up, side = keep the stick there. The next hit may follow as soon as the last one lands."})
	for n, t in ipairs(COMBAT.list(st)) do
		local i, tr = n, t
		local line, does = COMBAT.explain(st, tr)
		table.insert(items, {label = tr[1], value = function() return line end, run = function() TRAIN.start(i) end, desc = does .. " Select: practise it.", side = function()
			local s = {}
			for k = 2, table.getn(tr) do
				local how, name = COMBAT.how(st, tr[k])
				table.insert(s, {name, how})
			end
			return s
		end})
	end
	table.insert(items, {label = "Counter", value = function() return "X, then tap" end, run = function() end, desc = "Dodge a blow with X, then attack at once: stuns them. Needs \"X to dodge\" and auto defence off."})
	table.insert(items, {label = "Against grabs", value = function() return "X" end, run = function() end, desc = "X when somebody reaches for you dodges it. Just too late? X in the first moment of the hold breaks you free. Not from prefects and police: they hold on."})
	return items
end}
-- what every button does with the fighter controls; R1 and R2 are the same here
P.controls = {title = "FIGHTER CONTROLS", items = function()
	local b, items = UI.btn, {}
	local sq, tr, ci, cr, gu = b("square"), b("triangle"), b("circle"), b("cross"), b("guard")
	local function row(name, how, d) table.insert(items, {label = name, value = function() return how end, desc = d, run = function() end}) end
	row("Light attack", sq, "Three in a row make the basic combo. Lock on first: tap " .. b("lock") .. ", or just hit somebody who is after you.")
	row("Heavy attack", tr, "After light hits it launches, finishes or stuns.")
	row("Specials", ci, "With the stick forward, back or sideways it is another one. The style decides which.")
	row("Side, back, forward", "Stick + " .. sq, "At the start of a combo: side hook, sweep, or a lunge from farther away. Tekken fighters start their own strings like this.")
	row("Kicks and uppercut", "Stick + " .. tr, "Forward and sideways are kicks, for Tekken fighters the start of a string; back is an uppercut. For Kazuya back is the unblockable: slow, but no guard stops it.")
	row("Out of a dash", "Forward x2, button", "A running punch or knee. Tekken fighters: light is the Wind God Fist (at once: electric), special their low, heavy the 10-hit combo.")
	row("10-hit combo", "Dash, " .. tr, "Tekken fighters. Then one press of any button for each of the other nine blows.")
	row("Captain Falcon", sq .. ", " .. tr, "While they are in the air: light is an up air, up to four, heavy the knee. Press it right after a hit, or it is a weak one.")
	row("Somebody else", "Stick at him", "Attack with the stick towards a second enemy: hits him, and the lock stays.")
	row("Guard", "hold " .. gu, "R1 or R2. Blows hardly hurt, and Jimmy stays on his feet. Grabs go through a guard: step away from those.")
	row("Parry", gu .. " just in time", "Guard right before the blow lands: they stumble, power goes up, and your next hit is a counter.")
	row("Throw", gu .. " + " .. sq, "Goes through a guard and puts them on the floor.")
	row("Power move", gu .. " + " .. ci, "One bar: the special of that direction, much harder, and nothing stops it.")
	row("Super", gu .. " + " .. tr, "Three bars: a whole combo. Only one bar when they have a fifth of their health left.")
	row("Breaker", gu .. " + " .. cr, "One bar, while somebody is hitting you: throws him off.")
	row("Rage", gu .. " + " .. tr, "With a quarter of his health left Jimmy hits harder, and one super is free.")
	row("Substitution", gu .. " just too late", "Right after a blow lands Jimmy changes places with them and stands behind them, unhurt. Four times; one comes back every seven seconds. Not in missions.")
	row("Charge power", gu .. " + " .. b("up"), "Hold both: the meter fills, but there is no guard.")
	row("Team-up", gu .. " + D-pad Down", "With whoever you go steady with next to you: both of you at once. Every 25 seconds. Arrow down on the keyboard.")
	row("Three ways to end", "Stick + third " .. sq, "Forward sends them flying, back launches them, sideways stuns them.")
	row("Dash in", "Forward twice", "Runs up to them, also from farther away.")
	row("Dodge back", "Back twice", "Nothing hits Jimmy at the start of it.")
	row("Sidestep", "Left or right twice", "Round them, out of the way of a straight blow.")
	row("Jump", cr, "Light or heavy in the air attacks. Just as a blow comes it dodges it.")
	row("Next opponent", "Click " .. (BM.usingPad() and "right stick" or "Tab"), "The next one round. Without the fighter controls a flick of the right stick does it too.")
	return items
end}
P.train = {title = "COMBO PRACTICE", items = function()
	local items = {}
	if TRAIN.on() then table.insert(items, {label = "Leave the practice", run = TRAIN.stop, desc = "Back to where you came from."}) end
	table.insert(items, {label = "Free practice", run = function() TRAIN.start(0) end, desc = "No list, just an opponent who can take anything. The auto combo works here too."})
	table.insert(items, {label = "Mokujin", run = TRAIN.mokujin, value = function() return MOKUJIN.on() and MOKUJIN.who() or "" end, desc = "An opponent who fights back, with the moves of another fighter every round."})
	table.insert(items, {label = "Opponent", value = function() return TRAIN.behave end, adjust = true, run = function(d) TRAIN.behave = BM.cycle(TRAIN.BEHAVE, TRAIN.behave, d) end,
		desc = "Stands still, fights back, or Mokujin: fights like somebody else every round."})
	table.insert(items, link("Fighting style", "fight"))
	for n, t in ipairs(TRAIN.list()) do
		local i, tr = n, t
		table.insert(items, {label = i .. ".  " .. tr[1], value = function() return TRAIN.done(tr) and "Learned" or "-" end, run = function() TRAIN.start(i) end,
			desc = "Land the hits in this order. In there, D-pad up (or the up arrow) shows you how. 15 XP the first time.", side = function()
				local s = {}
				for k = 2, math.min(table.getn(tr), 10) do table.insert(s, {"Hit " .. k - 1, (TRAIN.how(tr[k]))}) end
				return s
			end})
	end
	return items
end}
P.chal = {title = "TODAY'S CHALLENGES", items = function()
	local items = {}
	for _, c in ipairs(LIFE.challenges()) do
		local ch = c
		table.insert(items, {label = ch.text, value = function() return ch.done and "Done" or ch.at .. " / " .. ch.goal end, part = ch.part, run = function() end,
			desc = "$15 and 120 XP. All three together bring $50 and 300 XP more. New ones come after midnight."})
	end
	return items
end}
P.replay = {title = "REPLAY MISSIONS", items = function()
	local items = {}
	for n, c in ipairs(REPLAY.CHAPTERS) do
		local page, done, all = "replay" .. n, 0, table.getn(c[2])
		for _, code in ipairs(c[2]) do if REPLAY.done(code) then done = done + 1 end end
		local count = done
		table.insert(items, {label = c[1] .. "  >", value = function() return count .. " / " .. all end, run = function() push(page) end, part = count / all,
			desc = "Every mission you finished can be played again. Save your game first: the mission runs for real, with the Jimmy you have now."})
	end
	return items
end}
for n, c in ipairs(REPLAY.CHAPTERS) do
	local ch = c
	P["replay" .. n] = {title = string.upper(ch[1]), items = function()
		local items = {}
		for _, m in ipairs(ch[2]) do
			local code = m
			if REPLAY.done(code) then
				table.insert(items, {label = REPLAY.title(code), run = function() REPLAY.start(code) end, desc = "Save your game first. Select it twice to start."})
			end
		end
		if not items[1] then table.insert(items, info("Nothing finished in this chapter yet")) end
		return items
	end}
end

P.races = {title = "RACES AND DRIFTING", items = EXTRA.races}
P.maker = {title = "MY STYLE", items = EXTRA.style}
P.mycombo = {title = "MY COMBO", items = EXTRA.combo}

-- ============================================================ garage
P.t_garage = {title = "GARAGE", items = function()
	local items = {}
	local here, veh = GARAGE.current()
	if veh and not here then
		table.insert(items, {label = "Make this vehicle mine", value = function() return dollars(GARAGE.fee(2000)) end, run = GARAGE.register})
	end
	local x, y = PlayerGetPosXYZ()
	for n, c in ipairs(GARAGE.list()) do
		local car, page = c, "car" .. n
		table.insert(items, {label = car.name .. "  >", run = function() push(page) end, value = function()
			if car == here then return "You're in it" end
			return dist(math.sqrt((car.x - x) * (car.x - x) + (car.y - y) * (car.y - y)))
		end, desc = "One of your vehicles. It waits where you left it, also after loading your game."})
	end
	if not GARAGE.list()[1] then table.insert(items, info("You don't own a vehicle yet")) end
	table.insert(items, link("Buy a vehicle", "buy"))
	table.insert(items, {label = "Rent two more spaces", value = function() return table.getn(GARAGE.list()) .. " / " .. GARAGE.space() end, run = GARAGE.rent,
		desc = "$100 once. Up to twelve vehicles."})
	table.insert(items, link("Tuning and paint", "tuning"))
	table.insert(items, link("Races and drifting", "races"))
	table.insert(items, link("Vehicle options", "vehicles"))
	table.insert(items, link("Spawn a car", "spawn"))
	return items
end}
for n = 1, 12 do
	local i = n
	P["car" .. n] = {title = "MY VEHICLE", items = function()
		local c = GARAGE.list()[i]
		if not c then return {info("It's gone")} end
		return {
			{label = "Bring it here", value = function() return dollars(GARAGE.fee(500)) end, run = function() GARAGE.bring(c) end, desc = "The " .. c.name .. " is put next to you."},
			{label = "Waypoint to it", run = function() WP.set(c.name, c.x, c.y, c.z, 0) closeMenu() end, desc = "Shows the way to where you parked it."},
			{label = "Sell it", value = function() return dollars(GARAGE.worth(c)) end, run = function() if GARAGE.sell(c) then BM.back() end end, desc = "It's gone for good."},
		}
	end}
end
P.buy = {title = "BUY A VEHICLE", items = function()
	local items, have = {}, PlayerGetMoney() or 0
	for _, m in ipairs(GARAGE.MODELS) do
		local mo = m
		if mo[3] then
			table.insert(items, {label = mo[2], value = function() return "$" .. mo[3] end, dim = have < mo[3] * 100, run = function() GARAGE.buy(mo) end,
				desc = "Delivered right to you, and yours from then on."})
		end
	end
	return items
end}
P.spawn = {title = "SPAWN A CAR", items = function()
	local items = {}
	for _, c in ipairs(CARS) do
		local car = c
		table.insert(items, {label = car[1], run = function() spawnCar(car) closeMenu() end,
			desc = "Cheat: free, and you sit in it at once. It isn't kept; make it yours if you want that."})
	end
	return items
end}

-- ============================================================ Jimmy
P.t_jimmy = {title = "JIMMY", items = function()
	local n, into, need = LIFE.level()
	return {
		{label = "Perks  >", value = function() return LIFE.points() .. " points" end, run = function() push("perks") end, side = function()
			return {{"Level " .. n, into .. " / " .. need .. " XP", need > 0 and into / need or 1}}
		end},
		link("Statistics", "stats"), link("Weapons", "weapons"), link("Fighting style", "fight"), link("Unlocks and money", "unlocks"),
	}
end}
P.perks = {title = "PERKS", items = function()
	local items = {}
	for _, p in ipairs(LIFE.PERKS) do
		local perk, have = p, LIFE.perk(p[1])
		table.insert(items, {label = perk[2], value = function() return have .. " / " .. perk[3] end, part = have / perk[3], run = function() LIFE.buy(perk) end,
			desc = perk[4], side = function() return {{"Step", have .. " / " .. perk[3], have / perk[3]}, {"Points left", LIFE.points()}} end})
	end
	table.insert(items, {label = "Take all points back", run = LIFE.resetPerks, desc = "Free. Spend them again as you like."})
	return items
end}
P.stats = {title = "STATISTICS", items = function()
	local st = LIFE.stat
	local function row(label, v) return info(label, function() return tostring(v) end) end
	local t = st("time")
	return {
		row("Played with this mod", string.format("%d h %02d min", math.floor(t / 3600), math.floor(math.mod(t, 3600) / 60))),
		row("Knocked out", whole("ko")), row("Best combo", whole("combo") .. " hits"), row("Missions passed", whole("missions")), row("Missions replayed", whole("replays")), row("Races finished", whole("races")), row("Best drift", whole("drift") .. " points"),
		row("Fight club won / lost", whole("wins") .. " / " .. whole("losses")), row("Deliveries", whole("couriers")),
		row("Times out with friends", whole("outings")), row("Presents", whole("gifts")), row("Bribes", whole("bribes")),
		row("On foot", dist(st("run"))), row("On wheels", dist(st("drive"))), row("Top speed", whole("topspeed") .. " km/h"),
		row("Earned / spent", dollars(st("earned")) .. " / " .. dollars(st("spent"))),
	}
end}

-- ============================================================ world, cheats, settings
P.t_world = {title = "WORLD", items = function()
	return {link("Time", "time"),
		{label = "Next weather", run = function()
			BM.weather = math.mod((BM.weather or 0) + 1, 6)
			if BM.try(WeatherSet, BM.weather) then notify("Weather " .. BM.weather + 1 .. " of 6") end
		end},
		cycle("Prefects and police", "st_smart", STREET.SMART, tostring), toggle("Smarter students", "st_people"), toggle("Crashes hurt", "st_crash"),
		toggle("People can drag you out", "car_drag"), toggle("Friends ride along", "st_ride"), toggle("Dorm rooms open", "st_dorm"), toggle("No 2AM pass-out", "no_forced_sleep"), toggle("Health regen", "health_regen"),
		toggle("Fast trouble cooldown", "fast_heat_decay")}
end}
P.t_cheats = {title = "CHEATS", items = P.cheats.items}
P.t_settings = {title = "SETTINGS", items = function()
	return {link("Graphics", "graphics"), link("Controller", "controller"), link("Guidance options", "wpoptions"),
		cycle("Menu colour", "ui_accent", BM.names(UI.ACCENTS), tostring), cycle("Menu font", "ui_font", UI.FONTS, tostring),
		{label = "First person", value = function() return S.first_person and "On" or "Off" end, run = function() BM.setFirstPerson(not S.first_person) end},
		cycle("Speedometer", "st_speedo", STREET.UNITS, tostring),
		cycle("HUD", "hud_style", HUD.STYLES, tostring), toggle("Weapon wheel", "wheel"), link("Phone options", "p_options")}
end}

-- ============================================================ what the entries mean
BM.DESC = {
	["Wallpaper"] = "The picture behind the apps. Colour: the colour of the menu.",
	["Open the map"] = "The whole town. Move the cross, put a waypoint anywhere.",
	["Waypoint"] = "Choose where you want to go; the way is shown on the small map.",
	["Fast travel"] = "Places, your own pins and your waypoint.",
	["Available missions"] = "Everything you can start now, with the way there.",
	["Current objective"] = "What to do in the mission that is running.",
	["Objective"] = "What to do in the mission that is running.",
	["Guidance options"] = "Small map, directions, explained objectives, units.",
	["People and crew"] = "Recruit students, send them into a fight, bribe prefects and officers.",
	["Fight club"] = "The warehouse in Blue Skies. Ten ranks up to the champion, survival waves and fights for money.",
	["Survival"] = "One wave after the other, more and tougher every time. Your money grows until you drop.",
	["Fight for money"] = "A random opponent. Win twice your stake, or lose it. The higher it is, the tougher they are.",
	["Stake"] = "What you put in when you fight for money.",
	["Waypoint to the warehouse"] = "You can also start the fights from this menu, wherever you are.",
	["Courier delivery"] = "Bring a package across town in time. Every delivery in a row pays more and leaves less time.",
	["Today's challenges"] = "Three a day, for money and XP.",
	["Races and drifting"] = "Seven courses against the clock, with a car or a bike, and points for driving sideways.",
	["Drift points"] = "Counts points whenever a car slides. Longer drifts count up to five times as much; a crash loses them.",
	["Make your own style"] = "Choose every punch, kick and special yourself. It is in the list as My style.",
	["Make your own combo"] = "Up to eight steps, for the style you have on. One press can do it all.",
	["My style"] = "The style you put together yourself, under Make your own style.",
	["Replay missions"] = "Play finished missions again. Save your game first.",
	["Photo mode"] = "Fly the camera around Jimmy, with zoom, time of day, weather and colour looks.",
	["Make this vehicle mine"] = "Pays for the papers. From then on it stays where you leave it, keeps its paint and its tuning, and comes back when you load your game.",
	["Buy a vehicle"] = "Bikes, scooters, karts and cars, delivered to you.",
	["Tuning and paint"] = "Engine, grip, brakes, steering and colour. Every vehicle of yours keeps its own.",
	["Vehicle options"] = "Getting in and out, speedometer, crashes, weight.",
	["Spawn a car"] = "Cheat: any car, right now.",
	["Perks"] = "Every level brings a point. XP comes from missions, fights, deliveries, challenges and friends.",
	["Statistics"] = "What you did so far.",
	["Weapons"] = "Take any weapon, fill up the ammo.",
	["Fighting style"] = "Fight like the boxers, the greasers, Russell, Gary and others.",
	["Unlocks and money"] = "Moves, clothes, items, money.",
	["Time"] = "Skip hours or stop the clock.",
	["Next weather"] = "Goes through the game's weather.",
	["Prefects and police"] = "Smart: they tell each other where they saw you and block better. Hard: faster, and they search longer.",
	["Smarter students"] = "Friends step in, beaten ones run, gang members block.",
	["Crashes hurt"] = "Hitting a wall costs health; people you hit fall.",
	["People can drag you out"] = "Whoever is after you pulls you out of a car that stands still.",
	["No 2AM pass-out"] = "Stay up all night.",
	["Health regen"] = "Health comes back slowly when you are left alone.",
	["Fast trouble cooldown"] = "Trouble goes down faster when nobody is after you.",
	["Super jump"] = "Jump over fences and onto roofs.",
	["Jump height"] = "For the super jump.",
	["Unlimited health"] = "Nothing hurts Jimmy.",
	["Unlimited ammo"] = "Every weapon fills itself up.",
	["1-hit KO"] = "One hit is enough.",
	["Auto defence"] = "Jimmy dodges or parries punches by himself. Attackers with a weapon in their hands are not noticed.",
	["Jin Kazama"] = "Flick the stick, then attack: Wind Hook Fist, electric in the same instant. Stick back + attack: sweep. Hold attack: Suigetsu Strike. Hold with the stick for more; see Combo practice.",
	["Heihachi Mishima"] = "Flick the stick, then attack: Wind God Fist, electric in the same instant. Stick back + attack: sweep. Hold attack: Demon Breath. Hold with the stick for more; see Combo practice.",
	["Ryu"] = "Flick the stick, then attack: Hadouken, from a distance too. Flick and hold: Shoryuken. Stick back + attack: sweep. Hold attack: Focus Attack. Hold with the stick for more; see Combo practice.",
	["Captain Falcon"] = "Flick the stick, then attack: Raptor Boost. Flick and hold: Falcon Kick. Stick back + attack: sweep. Hold attack: FALCON PUNCH. Hold with the stick for more; see Combo practice.",
	["Mario"] = "Flick the stick, then attack: Fireball, from a distance too. Flick and hold: Super Jump Punch. Stick back + attack: Down Tilt. Hold attack: Forward Smash. With advanced targeting the right stick does the smash attacks; see Combo practice.",
	["Combo system"] = "Tap, hold: launcher, then hit them in the air. Tap, tap, hold: finisher. Three taps, hold: stuns them. Attack right after a dodge with X: counter.",
	["Fighter controls"] = "While you are locked on: light, heavy, special, jump, guard, throws and a power meter. D-pad left or right switches it during a fight.",
	["Fighter controls: the list"] = "Every button of the fighter controls, and what it does.",
	["Fight camera"] = "Shows the fight from the side, like a fighting game. Fight club: only there.",
	["Health and power bars"] = "Both fighters' health at the top, Jimmy's power, and K.O.",
	["Smarter enemies"] = "They dodge an attack you keep repeating, hit back, and every clique fights its own way. Only with the fighter controls, not in missions.",
	["Knockback"] = "Heavy blows send them sliding. Into a wall it hurts again and leaves them dazed.",
	["Stuns"] = "Moves that stun in the fighters' own games leave them dazed and open for a moment: Demon God Fist, Suigetsu Strike, Focus Attack, stun enders, counters. Ryu also fills a stun meter: too many blows in a row and they are dizzy. Not in missions.",
	["Lock on by itself"] = "When I attack: hitting somebody who is after Jimmy locks on to him. Always: as soon as somebody close is. It lets go after the fight. Tap the target button to stop it.",
	["HUD"] = "Modern: slim health and power bars, stars for trouble, money, weapon, and the strong moves of a fight. It takes the place of the game's map, clock, money and weapon too. In missions you see the game's own.",
	["Clock and money"] = "Off: no clock and no money at the top right.",
	["HUD part test"] = "For finding a piece of the game's HUD that stays on the screen with the modern HUD: each number hides one more part. Step through until it goes, and note the number. Starts at Off every time.",
	["Weapon wheel"] = "Hold D-pad left (left arrow) on foot, pick with the right stick or the mouse, let go. A quick tap goes back to the weapon before.",
	["Jimmy's phone"] = "Messages, contacts, jobs, garage, map and camera. Outdoors a short press of D-pad up opens it.",
	["Phone options"] = "Calls, and how the phone opens.",
	["Short D-pad Up opens it"] = "Outdoors and outside of missions. Holding it still recruits and bribes. Off: open the phone from the menu, Friends.",
	["Calls"] = "How often somebody calls. Off: friends send messages instead.",
	["Paul Phoenix"] = "Deathfist, Phoenix Smasher, and his own 10-hit combo out of a dash.",
	["King"] = "Throws that go through a guard, Shining Wizard, and his own 10-hit combo out of a dash.",
	["Lock-on button"] = "Tap or hold: tap the targeting button to stay locked on and tap again to let go, or hold it. Hold: only while you hold it. Press: every press switches it.",
	["Dash attacks"] = "Locked on, an attack from up to 7 metres away makes Jimmy rush at that opponent first.",
	["Long lock-on"] = "Jimmy stays on that opponent up to 25 metres away. Right stick left or right: the next one on that side (close up it is a special move). Click the right stick (Tab): the next one round.",
	["Show its buttons"] = "With the classic HUD: the buttons at the bottom of the screen while you are locked on.",
	["Auto combo"] = "One press: a single tap of attack does the whole combo. Tap: every tap does its next move. Stick back stops it.",
	["Which combo"] = "What the auto combo does. Best: the right one for your style. A style without the one you picked does its best one.",
	["Reverse grabs of adults"] = "Prefects, police or teachers grab you? X right then turns it around and puts them on the floor, before you are busted.",
	["Friends ride along"] = "Your crew, and the friend you are out with, get into the car with you. Stop for a moment so they can.",
	["Dorm rooms open"] = "Opens the rooms downstairs in the boys' dorm.",
	["Combo practice"] = "An empty warehouse, an opponent who can take anything, and all combos of your style step by step.",
	["Combo counter"] = "Hits, damage and rank on the left of the screen.",
	["X to dodge"] = "With auto defence off: press X just as a punch, kick or grab comes. Already grabbed? X at once breaks free.",
	["Combo guide"] = "Every combo of your fighting style, what to press and what it does.",
	["Mishima (Kazuya)"] = "Flick the stick, then attack: Wind God Fist. Attack in the same instant: electric. Stick back + attack: sweep. Hold attack for heavies, with the stick for others.",
	["Never wanted"] = "Trouble stays at zero.",
	["Infinite sprint"] = "Run as long as you like.",
	["Graphics"] = "Field of view, window, first person, HUD.",
	["Controller"] = "Sensitivity, sticks, vibration, light bar, icons.",
	["Gameplay"] = "Cheats and rules.",
	["Menu colour"] = "For the menu, the messages and the bars.",
	["Menu font"] = "Pick what you can read best.",
	["First person"] = "See the world through Jimmy's eyes.",
	["Speedometer"] = "Speed and condition of what you drive.",
	["Recruit (student you look at)"] = "Friends come for free, others want money. Same as holding D-pad Up.",
	["Crew: attack my target"] = "Lock on to somebody first.",
	["Send the crew home"] = "They go back to what they were doing.",
	["Bribe (prefect or police)"] = "They look the other way for 45 seconds. It gets more expensive every time, and they can refuse.",
	["Drive nearest vehicle"] = "Takes whatever is close.",
	["Triangle takes any car"] = "The same button gets you in and out, and throws the driver out.",
	["Get-in animation"] = "Off: straight into the seat.",
	["Car power"] = "Simple extra acceleration. The tuning page does it better.",
	["Unstick car"] = "Lifts the car you sit in.",
	["Real car weight (restart)"] = "Cars in this game weigh less than two mopeds. This makes collisions believable.",
	["Setup"] = "Ready-made tunings.",
	["Money multiplier"] = "Everything you earn is multiplied.",
	["Field of view"] = "How much you see. Higher is wider.",
	["Display mode"] = "Window, borderless or full screen.",
	["Unlock everything"] = "All clothes and weapons. Switch it off and they go away again.",
	["Give all weapons"] = "Everything that can be stored.",
}
