-- BULLY MODERN - the options of the pause menu: difficulty, weather and clock, what the HUD shows, the keys, vehicles, people.
-- The pages are built here; the settings themselves are in DEFAULTS (main.lua).

OPTIONS = {}
local P = BM.PAGES
local toggle, cycle, link = BM.items.toggle, BM.items.cycle, BM.items.link
local try, yes, num, notify = BM.try, BM.yes, BM.num, BM.notify
local function percent(v) return string.format("%d%%", v * 100 + 0.5) end

-- ============================================================ difficulty
-- {name, damage Jimmy takes, damage he deals, smarter enemies, enemy levels, prefects and police, health regen, ms before it starts, ms per point}
local LEVEL = {
	{"Easy", 0.5, 1.25, "Off", "Off", "Off", true, 4000, 200},
	{"Normal", 1, 1, "Normal", "Normal", "Smart", true, 8000, 400},
	{"Hard", 1.5, 1, "Hard", "Hard", "Hard", true, 15000, 800},
	{"Brutal", 2, 0.75, "Hard", "Hard", "Hard", false, 15000, 800},
}
local KEYS = {"hit_take", "hit_give", "fight_foes", "fight_levels", "st_smart", "health_regen", "regen_delay", "regen_interval"}
function OPTIONS.difficulty()
	for n, l in ipairs(LEVEL) do
		local same = true
		for i, k in ipairs(KEYS) do if S[k] ~= l[i + 1] then same = false end end
		if same then return n, l[1] end
	end
	return nil, "Custom"
end
local function setDifficulty(dir)
	local all = table.getn(LEVEL)
	local n = OPTIONS.difficulty()
	if not n then n = 2 else n = math.mod(n - 1 + (dir or 1) + all, all) + 1 end
	for i, k in ipairs(KEYS) do BM.setting(k, LEVEL[n][i + 1]) end
end
local REGEN = {[800] = "Slow", [400] = "Normal", [200] = "Fast", [80] = "Very fast"}
local COOL = {[3] = "Slow", [5] = "Normal", [10] = "Fast", [25] = "Very fast"}
P.difficulty = {title = "DIFFICULTY", items = function()
	return {
		{label = "Difficulty", adjust = true, run = setDifficulty, value = function() local _, name = OPTIONS.difficulty() return name end},
		cycle("Damage Jimmy takes", "hit_take", {0.25, 0.5, 0.75, 1, 1.5, 2, 3}, percent),
		cycle("Damage Jimmy deals", "hit_give", {0.5, 0.75, 1, 1.25, 1.5, 2, 3}, percent),
		cycle("Smarter enemies", "fight_foes", FOE.LEVELS, tostring),
		cycle("Enemy levels", "fight_levels", LEVELS.MODES, tostring),
		cycle("Prefects and police", "st_smart", STREET.SMART, tostring),
		toggle("Health regen", "health_regen"),
		cycle("Regen speed", "regen_interval", {800, 400, 200, 80}, function(v) return REGEN[v] or v .. " ms" end),
		cycle("Regen starts after", "regen_delay", {2000, 4000, 8000, 15000, 30000}, function(v) return math.floor(v / 1000) .. " s" end),
		cycle("Regen up to", "regen_cap", {0.25, 0.5, 0.75, 1}, percent),
		toggle("Fast trouble cooldown", "fast_heat_decay"),
		cycle("Cooldown speed", "heat_decay_amount", {3, 5, 10, 25}, function(v) return COOL[v] or tostring(v) end),
	}
end}

-- Part of every loss of health is given back, or taken on top. Never the last point, and a blow that knocks Jimmy out still does.
local lastHp, lastT
local function damage(now)
	local hp = num(PlayerGetHealth)
	if not hp then lastHp = nil return end
	-- not looked at for a while (loading, the pause menu): that was no blow
	if lastHp and now >= lastT and now - lastT < 1000 and hp > 0 and hp < lastHp and S.hit_take ~= 1 and not S.god_mode then
		local want = lastHp - (lastHp - hp) * S.hit_take
		if want < 1 then want = math.min(hp, 1) end
		if try(PlayerSetHealth, want) then hp = num(PlayerGetHealth) or want end
	end
	lastHp, lastT = hp, now
end

-- ============================================================ weather and clock
OPTIONS.WEATHER = {"Bully's own", "Sunny", "Cloudy", "Rain", "Fog", "Bright sun", "Storm"}
OPTIONS.DAYS = {"Half", "Normal", "Twice as long", "4x as long", "8x as long"}
local SPEED = {Half = 2, ["Twice as long"] = 0.5, ["4x as long"] = 0.25, ["8x as long"] = 0.125}
local forced, lookAt, rate, rateAt
local function weather()
	local want
	for n, name in ipairs(OPTIONS.WEATHER) do if n > 1 and name == S.weather then want = n - 2 end end -- the game counts them from 0
	if yes(MissionActive) then want = nil end -- missions have their own
	if want then
		if forced ~= want or num(WeatherGet) ~= want then try(WeatherSet, want) end
		forced = want
	elseif forced then
		try(WeatherRelease)
		forced = nil
	end
end
local function clock(now)
	local k = SPEED[S.day_length] or 1
	if k == (rate or 1) and not (rateAt and now > rateAt) then return end
	rate, rateAt = k, nil
	try(ClockSetTickRate, 60 * k, 30 * k) -- 60, 30 is what the game sets when it starts
end
local function setHour(dir)
	local h, m = ClockGet()
	ClockSet(math.mod(h + (dir or 1) + 24, 24), m)
end
local timeItems = P.time.items
P.time.items = function()
	local items = timeItems()
	table.insert(items, 1, {label = "Set the hour", adjust = true, run = setHour, value = function() local h, m = ClockGet() return BM.clockText(h or 0, m or 0) end})
	table.insert(items, 2, cycle("Length of a day", "day_length", OPTIONS.DAYS, tostring, function() clock(GetTimer()) end))
	return items
end
function OPTIONS.weatherItem() return cycle("Weather", "weather", OPTIONS.WEATHER, tostring, weather) end
P.o_world = {title = "WORLD AND TIME", items = function()
	local items = {OPTIONS.weatherItem()}
	for _, i in ipairs(P.time.items()) do table.insert(items, i) end
	table.insert(items, toggle("24-hour clock", "hud_24h"))
	table.insert(items, toggle("No 2AM pass-out", "no_forced_sleep"))
	table.insert(items, toggle("Dorm rooms open", "st_dorm"))
	return items
end}

-- ============================================================ HUD and menu
P.o_hud = {title = "HUD AND MENU", items = function()
	return {
		cycle("HUD", "hud_style", HUD.STYLES, tostring),
		cycle("HUD size", "hud_scale", {0.7, 0.8, 0.9, 1.0, 1.2, 1.4}, percent),
		cycle("HUD background", "hud_back", {0, 0.5, 1}, function(v) if v == 0 then return "None" elseif v == 1 then return "Dark" end return "Light" end),
		toggle("Health and power", "hud_bars"), toggle("Clock and money", "show_hud"), toggle("Trouble stars", "hud_stars"), toggle("Weapon and ammo", "hud_weapon"),
		cycle("GPS minimap", "wp_minimap", {"Auto", "Always", "Off"}, tostring),
		cycle("Speedometer", "st_speedo", STREET.UNITS, tostring),
		toggle("Combo counter", "fight_counter"), toggle("Show its buttons", "fight_hints"),
		cycle("Messages stay", "ui_notes", {"Short", "Normal", "Long"}, tostring),
		cycle("Menu colour", "ui_accent", BM.names(UI.ACCENTS), tostring), cycle("Menu font", "ui_font", UI.FONTS, tostring),
		cycle("Menu background", "ui_dim", {"See-through", "Normal", "Dark"}, tostring),
		link("Guidance options", "wpoptions"),
	}
end}

-- ============================================================ keys
local NAMES = {menu_key = {"F5", "F6", "F7", "F8", "F9", "F10", "F11"}, fp_key = {"V", "B", "N", "M", "H", "J", "K", "L"}, st_key = {"V", "B", "N", "M", "H", "J", "K", "L"}}
local function keyItem(label, key)
	return {label = label, adjust = true, value = function() return S[key] end, run = function(dir)
		local want = S[key]
		repeat want = BM.cycle(NAMES[key], want, dir) until not (key == "fp_key" and want == S.st_key) and not (key == "st_key" and want == S.fp_key)
		BM.setting(key, want)
	end}
end
P.o_keys = {title = "KEYBOARD KEYS", items = function()
	return {keyItem("Open this menu", "menu_key"), keyItem("First person key", "fp_key"), keyItem("Bribe and recruit key", "st_key")}
end}
local padItems = P.controller.items
P.controller.items = function()
	local items = padItems()
	table.insert(items, table.getn(items), link("Keyboard keys", "o_keys")) -- above "Reset controller settings"
	table.insert(items, table.getn(items), toggle("Weapon wheel", "wheel"))
	return items
end

-- ============================================================ vehicles, people
P.o_cars = {title = "VEHICLES", items = function()
	return {
		toggle("Triangle takes any car", "tri_cars"), toggle("Get-in animation", "car_anim"), toggle("People can drag you out", "car_drag"), toggle("Friends ride along", "st_ride"),
		cycle("Car power", "car_power", {1, 1.5, 2, 3}, function(v) return "x" .. v end),
		cycle("Speedometer", "st_speedo", STREET.UNITS, tostring), toggle("Drift points", "drift_points"),
		toggle("Crashes hurt", "st_crash"), toggle("Real car weight (restart)", "st_weight", writePadFile),
		cycle("Handling", "st_handling", STREET.HANDLING, tostring, writePadFile), toggle("Horn (L3 or H)", "st_horn", writePadFile), link("Tuning and paint", "tuning"),
	}
end}
P.o_people = {title = "PEOPLE AND PHONE", items = function()
	return {
		cycle("Prefects and police", "st_smart", STREET.SMART, tostring), toggle("Smarter students", "st_people"),
		toggle("Bribe and recruit (hold Up)", "st_talk"), toggle("Friends ride along", "st_ride"), toggle("Reverse grabs of adults", "st_reverse"),
		toggle("Short D-pad Up opens it", "phone"), cycle("Calls", "calls", PHONE.CALLS, tostring), cycle("Wallpaper", "phone_wall", HAND.WALLS, tostring),
	}
end}

-- ============================================================ everything back
local sure
local function reset()
	local now = (GetSystemTimer or GetTimer)()
	if not sure or now - sure > 5000 or now < sure then sure = now return end
	sure = nil
	if S.first_person then BM.setFirstPerson(false) end
	endJump()
	BM.resetSettings()
	weather()
	clock(GetTimer())
	notify("All settings are back to the start")
end
local function resetItem()
	return {label = "Reset all settings", run = reset, value = function()
		local now = (GetSystemTimer or GetTimer)()
		if sure and now >= sure and now - sure < 5000 then return "Again to confirm" end
		return ""
	end}
end

-- ============================================================ the pause menu itself
P.pause.items = function()
	return {
		{label = "First person", value = function() return S.first_person and "On" or "Off" end, run = function() BM.setFirstPerson(not S.first_person) end},
		link("Objective", "objective"), link("Waypoint", "waypoint"),
		{label = "Difficulty  >", value = function() local _, name = OPTIONS.difficulty() return name end, run = function() BM.push("difficulty") end},
		link("World and time", "o_world"), link("Graphics", "graphics"), link("HUD and menu", "o_hud"), link("Controller", "controller"), link("Fighting style", "fight"),
		link("Vehicles", "o_cars"), link("People and phone", "o_people"), link("Gameplay and cheats", "gameplay"),
		resetItem(),
		{label = "Back to pause menu", run = function() closeMenu() end},
	}
end

-- ============================================================ every frame
function OPTIONS.newSave() lastHp, forced, rateAt = nil, nil, GetTimer() + 5000 end -- the game has set its own clock by then
function OPTIONS.update(now)
	damage(now)
	clock(now)
	if not PHOTO.on() and now > (lookAt or 0) or now < (lookAt or 0) - 5000 then
		lookAt = now + 1000
		weather()
	end
end

for k, d in pairs({
	["Difficulty"] = "Easy, Normal, Hard or Brutal sets everything on this page at once. Change single lines and it says Custom.",
	["Damage Jimmy takes"] = "Counts for everything that costs health, in missions too. A blow that knocks him out still does.",
	["Damage Jimmy deals"] = "How hard his own blows are. Perks and partners come on top.",
	["Enemy levels"] = "They get stronger with your level, and by their group.",
	["Regen speed"] = "How fast health comes back.",
	["Regen starts after"] = "How long nobody may have hurt Jimmy.",
	["Regen up to"] = "Health comes back by itself only to this part of the bar.",
	["Cooldown speed"] = "How much trouble goes away every three seconds.",
	["World and time"] = "Weather, time of day, how long a day takes.",
	["Weather"] = "Stays as you set it. Missions have their own. Bully's own: it changes by itself again.",
	["Set the hour"] = "Left and right: an hour back or on.",
	["Length of a day"] = "More time between classes, or less. Classes get longer too.",
	["24-hour clock"] = "17:30 instead of 5:30 PM.",
	["HUD and menu"] = "What is on the screen, how big, and how the menu looks.",
	["HUD"] = "Modern: slim health and power bars, stars for trouble, money and weapon instead of the game's. Classic: the game's own. Hidden: an empty screen, outside missions. In missions you always see the game's own.",
	["HUD size"] = "The bars and lines of the modern HUD, and the clock of the classic one.",
	["HUD background"] = "The dark plates behind the modern HUD.",
	["Health and power"] = "Modern HUD: the two bars at the top left.",
	["Trouble stars"] = "Modern HUD: how much trouble you are in.",
	["Weapon and ammo"] = "Modern HUD: what Jimmy holds, and how much is left.",
	["GPS minimap"] = "Auto: with the modern HUD, or when there is somewhere to go.",
	["Messages stay"] = "How long notes stay on the screen.",
	["Menu background"] = "How dark the game gets behind the menu.",
	["Keyboard keys"] = "The keys of this mod.",
	["Open this menu"] = "F12 is missing here: Steam takes pictures with it.",
	["First person key"] = "Choose one that the game doesn't use on your keyboard.",
	["Bribe and recruit key"] = "Choose one that the game doesn't use on your keyboard.",
	["Vehicles"] = "Getting in and out, engine, speedometer, crashes, tuning.",
	["People and phone"] = "Prefects, police, students, calls.",
	["Gameplay and cheats"] = "Super jump, unlimited health, money and more.",
	["Wait 1 hour"] = "An hour goes by at once.",
	["Skip to 8:00 AM"] = "Just before school.",
	["Skip to 3:30 PM"] = "Just after the last class.",
	["Skip to 7:00 PM"] = "When it gets dark.",
	["Freeze clock"] = "Time stands still until you switch this off.",
	["First person FOV"] = "Field of view in first person. Higher is wider.",
	["First person: hide body"] = "Jimmy can't be seen at all, nor what he holds.",
	["First person: head movement"] = "Steady: calm picture. Natural: you feel every step.",
	["Cinematic letterbox"] = "Black bars at the top and the bottom.",
	["Camera sensitivity"] = "How fast the right stick turns the camera.",
	["Invert camera Y"] = "Stick up looks down.",
	["Left stick deadzone"] = "Raise it if Jimmy walks by himself.",
	["Menu button"] = "What opens this menu on the controller.",
	["Menu hold time"] = "How long that button has to be held.",
	["Vibration"] = "PlayStation controllers: how strong it is.",
	["Light bar colour"] = "PlayStation controllers.",
	["Light bar brightness"] = "PlayStation controllers.",
	["Swap sticks (left-handed)"] = "Walk with the right stick, look with the left one.",
	["Swap Cross / Circle"] = "Circle selects, Cross goes back.",
	["Button icons"] = "The pictures in the game's own hints. After the next start.",
	["Reset controller settings"] = "Only this page goes back to the start.",
	["Bribe and recruit (hold Up)"] = "Next to a prefect, police officer or student. On the keyboard it is the key from Keyboard keys.",
	["Directions"] = "The next turn, written under the small map.",
	["Guide to objectives"] = "Shows the way to the marker of the mission by itself.",
	["Horn (L3 or H)"] = "In a car, click the left stick or press H to honk. It is the car's own horn, the one its drivers use.",
	["Rivals pick fights"] = "A friend you keep hitting becomes a rival: no texts, no outings, taunts, and sometimes a fight when you meet. A present that brings the friendship back up makes peace.",
	["Handling"] = "Modern: cars have the weight to turn and the brakes of a road car, so they no longer spin on a flick or a hard stop. Classic: the game's own.",
	["Next mission outside missions"] = "Between missions: which one can be started now and the way to its marker, or why none can.",
	["Explain objectives"] = "Says in plain words what a mission wants from you.",
	["Distances"] = "Metres or feet.",
	["Reset all settings"] = "Select it twice. Every setting of this mod goes back to the start. Your progress, vehicles and friends stay.",
}) do BM.DESC[k] = d end
