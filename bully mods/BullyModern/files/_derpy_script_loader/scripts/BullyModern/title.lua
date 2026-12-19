-- BULLY MODERN - settings on the title screen, before any save is loaded
-- Runs as an init script, so almost none of the game's own script functions exist here yet.
-- What is changed here goes into title_changes.dat; main.lua takes it over as soon as a game runs.
-- last_settings.dat is written by main.lua and only tells this menu what is switched on at the moment.

local shared = GetPersistentDataTable() -- the same table as gWin; main.lua keeps "beat" going while a game runs
local now = GetSystemTimer
local COLOURS = {"Blue", "Red", "Green", "Purple", "Pink", "Orange", "Yellow", "White", "Off"}

local function load(name)
	local ok, t = pcall(LoadTable, name)
	return ok and type(t) == "table" and t or {}
end
local values, changes = {}, {}
local function readFiles()
	values, changes = load("last_settings.dat"), load("title_changes.dat")
	for k, v in pairs(changes) do values[k] = v end
	if values.wp_minimap == "Right" or values.wp_minimap == "Left" then values.wp_minimap = "Auto" end -- older versions
end

local function pct(v) return string.format("%d%%", v * 100 + 0.5) end
local function plain(v) return tostring(v) end
-- {label, setting, default} is on/off; with a list of values (and how to show them) it steps through those
local PAGES = {
	{"Graphics", {
		{"Field of view", "fov", 0, {0, 60, 65, 70, 75, 80, 85, 90, 95, 100, 110}, function(v) return v == 0 and "Default" or tostring(v) end},
		{"First person FOV", "fp_fov", 85, {70, 75, 80, 85, 90, 95, 100, 110}, plain},
		{"First person: hide body", "fp_hide_body", false},
		{"First person: head movement", "fp_head", "Steady", {"Steady", "Natural"}, plain},
		{"Cinematic letterbox", "letterbox", false},
		{"HUD", "hud_style", "Modern", {"Modern", "Classic", "Hidden"}, plain},
		{"Clock and money", "show_hud", true},
		{"24-hour clock", "hud_24h", false},
		{"HUD size", "hud_scale", 0.9, {0.7, 0.8, 0.9, 1.0, 1.2, 1.4}, pct},
		{"GPS minimap", "wp_minimap", "Auto", {"Auto", "Always", "Off"}, plain},
	}},
	{"Controller", {
		{"Camera sensitivity", "cam_sens", 1.0, {0.5, 0.75, 1.0, 1.25, 1.5, 2.0}, function(v) return string.format("%.2fx", v) end},
		{"Invert camera Y", "invert_y", false},
		{"Left stick deadzone", "deadzone", 0, {0, 0.1, 0.2, 0.3}, pct},
		{"Menu button", "menu_button", 3, {3, 2}, function(v) return v == 2 and "D-pad Up" or "D-pad Down" end},
		{"Vibration", "pad_vibration", 100, {0, 25, 50, 75, 100}, function(v) return v .. "%" end},
		{"Light bar colour", "pad_light", "Blue", COLOURS, plain},
		{"Light bar brightness", "pad_brightness", 100, {10, 25, 50, 75, 100}, function(v) return v .. "%" end},
		{"Swap sticks (left-handed)", "pad_swap_sticks", false},
		{"Swap Cross / Circle", "pad_swap_confirm", false},
	}},
	{"Gameplay", {
		{"Damage Jimmy takes", "hit_take", 1, {0.25, 0.5, 0.75, 1, 1.5, 2, 3}, pct},
		{"Damage Jimmy deals", "hit_give", 1, {0.5, 0.75, 1, 1.25, 1.5, 2, 3}, pct},
		{"Length of a day", "day_length", "Normal", {"Half", "Normal", "Twice as long", "4x as long", "8x as long"}, plain},
		{"Triangle takes any car", "tri_cars", true},
		{"People can drag you out", "car_drag", true},
		{"Car power", "car_power", 1, {1, 1.5, 2, 3}, function(v) return "x" .. v end},
		{"Drift points", "drift_points", true},
		{"Bribe and recruit (hold Up)", "st_talk", true},
		{"Prefects and police", "st_smart", "Smart", {"Off", "Smart", "Hard"}, plain},
		{"Smarter students", "st_people", true},
		{"Speedometer", "st_speedo", "km/h", {"km/h", "mph", "Off"}, plain},
		{"Crashes hurt", "st_crash", true},
		{"Real car weight", "st_weight", true},
		{"Weapon wheel (hold D-pad left)", "wheel", true},
		{"Phone (short D-pad up)", "phone", true},
		{"Calls", "calls", "Now and then", {"Off", "Now and then", "Often"}, plain},
		{"Directions", "wp_hud", true},
		{"Guide to objectives", "wp_objectives", true},
		{"Distances", "wp_units", "Metres", {"Metres", "Feet"}, plain},
		{"Health regen", "health_regen", true},
		{"Fast trouble cooldown", "fast_heat_decay", true},
		{"No 2AM pass-out", "no_forced_sleep", false},
		{"Money multiplier", "money_mult", 1, {1, 2, 3, 5, 10}, function(v) return "x" .. v end},
	}},
	{"Fighting", {
		{"Fighting style", "fight_style", "Brawler", {"Brawler", "Boxer (Derby)", "Greaser (Johnny)", "Bully (Russell)", "Jock", "Dropout", "Gary", "Mishima (Kazuya)", "Jin Kazama", "Heihachi Mishima", "Ryu", "Captain Falcon", "Mario", "Jimmy (original)", "My style", "Paul Phoenix", "King", "Rock Lee"}, plain},
		{"Fighting style in missions", "fight_missions", true},
		{"Fighter controls", "fight_advanced", true},
		{"Fight camera", "fight_camera", "Fight club", {"Off", "Fight club", "Always"}, plain},
		{"Health and power bars", "fight_bars", true},
		{"Smarter enemies", "fight_foes", "Normal", {"Off", "Normal", "Hard"}, plain},
		{"Enemy levels", "fight_levels", "Normal", {"Off", "Normal", "Hard"}, plain},
		{"Knockback", "fight_knock", true},
		{"Stuns", "fight_stun", true},
		{"Long lock-on", "lk_on", true},
		{"Lock-on button", "lk_mode", "Tap or hold", {"Tap or hold", "Hold", "Press"}, plain},
		{"Lock on by itself", "lk_auto", "When I attack", {"When I attack", "Always", "Off"}, plain},
		{"Dash attacks", "lk_dash", true},
		{"Combo system", "fight_combo", true},
		{"Auto combo", "fight_auto", "Off", {"Off", "Tap", "One press"}, plain},
		{"Combo counter", "fight_counter", true},
	}},
	{"Cheats", {
		{"Unlimited health", "god_mode", false},
		{"Unlimited ammo", "infinite_ammo", false},
		{"Infinite sprint", "infinite_sprint", false},
		{"1-hit KO", "one_hit_ko", false},
		{"Auto defence", "st_guard", "Off", {"Off", "Dodge", "Parry", "Both"}, plain},
		{"X to dodge", "st_dodge", true},
		{"Reverse grabs of adults", "st_reverse", true},
		{"Friends ride along", "st_ride", true},
		{"Dorm rooms open", "st_dorm", true},
		{"Never wanted", "never_wanted", false},
		{"Super jump", "super_jump", false},
	}},
}

local open, page, row, keep = false, nil, 1, 1

local function get(it)
	local v = values[it[2]]
	if type(v) ~= type(it[3]) then return it[3] end
	return v
end
local function step(it, dir)
	local v = get(it)
	if it[4] then
		local n, at = table.getn(it[4]), 1
		for i, x in ipairs(it[4]) do if x == v or (type(x) == "number" and math.abs(x - v) < 0.001) then at = i end end
		v = it[4][math.mod(at - 1 + dir + n, n) + 1]
	else
		v = not v
	end
	values[it[2]], changes[it[2]] = v, v
	pcall(SaveTable, "title_changes.dat", changes)
end

-- ------------------------------------------------------------ input
-- The buttons are read when the controllers have just been updated; after that they are cleared while the panel is
-- open, so that the game's own title menu behind it does not move along.
local pressed
local okb, base = pcall(GetBaseGameFunction, "IsButtonPressed")
if okb and type(base) == "function" then pressed = base end
local PAD = {up = 2, down = 3, left = 0, right = 1, ok = 7, back = 8}
local KEYS = {up = "UP", down = "DOWN", left = "LEFT", right = "RIGHT", ok = "RETURN", back = "BACK"}
local held, queue, since, waitUp = {}, {}, nil, false
-- the game also feeds the keyboard in as a controller: a press that arrives both ways counts once
local lastBy = {pad = {}, key = {}}
local function press(by, what)
	local other = lastBy[by == "pad" and "key" or "pad"][what]
	if other and now() - other < 250 then return end
	lastBy[by][what] = now()
	table.insert(queue, what)
end
local function button(id)
	if not pressed then return false end
	local ok, v = pcall(pressed, id, 0)
	return ok and v and v ~= 0
end
local function key(name)
	local ok, v = pcall(IsKeyBeingPressed, name)
	return ok and v
end
local function atTitle()
	return IsGamePaused() and (not shared.beat or now() - shared.beat > 1500)
end
RegisterLocalEventHandler("ControllersUpdated", function()
	if not atTitle() then since = nil return end
	local t = now()
	if not open then
		local b = values.menu_button == 2 and 2 or 3
		if button(b) and not waitUp then
			since = since or t
			if t - since > 600 then since = nil waitUp = true table.insert(queue, "open") end
		elseif not button(b) then
			since, waitUp = nil, false
		end
		return
	end
	for what, id in pairs(PAD) do
		if button(id) then
			if waitUp and id == (values.menu_button == 2 and 2 or 3) then -- still held from opening the panel
			elseif not held[what] then held[what] = t + 400 press("pad", what)
			elseif t > held[what] and what ~= "ok" and what ~= "back" then held[what] = t + 120 press("pad", what) end
		else
			held[what] = nil
			if id == (values.menu_button == 2 and 2 or 3) then waitUp = false end
		end
	end
	pcall(ZeroController, 0)
end)

-- ------------------------------------------------------------ drawing
local function text(str, x, y, scale, align, r, g, b)
	SetTextFont("Arial")
	SetTextBold()
	SetTextOutline()
	SetTextScale(scale)
	SetTextAlign(align or "C")
	SetTextPosition(x, y)
	SetTextColor(r or 255, g or 255, b or 255, 255)
	DrawText(str)
end
local function rows()
	if not page then return PAGES end
	return PAGES[page][2]
end
local function act(what)
	local list = rows()
	local n = table.getn(list) + 1 -- the last row goes back
	if what == "up" then row = row == 1 and n or row - 1
	elseif what == "down" then row = row == n and 1 or row + 1
	elseif what == "back" or (what == "ok" and row == n) then
		if page then row, page = keep, nil else open = false end
	elseif row < n then
		if page then step(list[row], what == "left" and -1 or 1)
		elseif what ~= "left" then keep, page, row = row, row, 1 end
	end
end
local function draw()
	if not atTitle() then
		open, page, queue = false, nil, {}
		return
	end
	if key(values.menu_key or "F7") then table.insert(queue, open and "close" or "open") end
	if open then
		for what, k in pairs(KEYS) do if key(k) then press("key", what) end end
		if key("ESCAPE") then press("key", "back") end
	end
	while table.getn(queue) > 0 do
		local what = table.remove(queue, 1)
		if what == "open" then
			if not open then readFiles() open, page, row = true, nil, 1 end
		elseif what == "close" then open = false
		elseif open then act(what) end
	end
	if not open then
		text("Modern Settings:  " .. (values.menu_key or "F7") .. "  /  hold D-pad " .. (values.menu_button == 2 and "Up" or "Down"), 0.5, 0.945, 0.75, "C", 255, 220, 90)
		return
	end
	local list = rows()
	local n = table.getn(list) + 1
	local x, w, rowH = 0.32, 0.36, math.min(0.044, 0.82 / n) -- long pages are packed closer, so that they fit
	local h = 0.12 + n * rowH
	local y = 0.5 - h / 2
	DrawRectangle(x, y, w, h, 12, 14, 20, 240)
	DrawRectangle(x, y, w, 0.052, 40, 120, 230, 255)
	text(page and string.upper(PAGES[page][1]) or "MODERN SETTINGS", 0.5, y + 0.010, 1.15)
	for i = 1, n do
		local ry = y + 0.066 + (i - 1) * rowH
		if i == row then DrawRectangle(x + 0.006, ry - 0.005, w - 0.012, rowH - 0.004, 40, 120, 230, 150) end
		local it = list[i]
		if not it then text(page and "Back" or "Close", x + 0.02, ry, 0.95, "L")
		elseif not page then text(it[1] .. "  >", x + 0.02, ry, 0.95, "L")
		else
			local v = get(it)
			local shown = it[5] and it[5](v) or (v and "ON" or "OFF")
			text(it[1], x + 0.02, ry, 0.95, "L")
			text((i == row and "<  " or "") .. shown .. (i == row and "  >" or ""), x + w - 0.02, ry, 0.95, "R", 255, 220, 90)
		end
	end
	text("Changes apply when you start or load a game", 0.5, y + h - 0.034, 0.65, "C", 190, 190, 190)
end

readFiles()
CreateDrawingThread(function()
	local last
	while true do
		local ok, err = pcall(draw)
		if not ok and err ~= last then
			last = err
			PrintError("BullyModern title menu: " .. tostring(err))
		end
		Wait(0)
	end
end)
