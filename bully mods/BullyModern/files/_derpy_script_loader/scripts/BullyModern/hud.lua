-- BULLY MODERN - the modern HUD: health and power as slim bars, stars for trouble, clock, money and weapon, and the strong moves with
-- what they need. It takes the place of the game's own parts, except in missions and minigames: there everything stays as it was.
HUD = {STYLES = {"Modern", "Classic", "Hidden"}}
local try, yes, num = BM.try, BM.yes, BM.num
-- the game's parts, by their place in its HUD (the same 48 places as on the Vita, all of them in use on the PC): trouble, health, time
-- of day, radar, money, the clock that comes up when Jimmy should be in class, weapon. Never the social prompts (23 to 37): the game
-- only lets Jimmy greet, apologize and so on while those are visible
local RADAR = 11
local GAME = {0, 4, 6, RADAR, 13, 15, 20}
local H = {locked = {}, test = -1}
local function visible(id) local ok, v = try(HUDComponentGetVisibility, id) return not ok or v and v ~= 0 or false end
local function prompts() -- is one of the social prompts on the screen?
	for id = 23, 36 do if yes(HUDComponentGetVisibility, id) then return true end end
	return false
end
local function show(id, on) try(ToggleHUDComponentVisibility, id, on) end
-- The two clocks (6 and 15) only listen to what a script shows or hides while they are locked; otherwise the game shows them whenever it
-- likes (seen on the Vita, which has the same HUD). All other parts are unlocked. H.locked = how it was before, where that had to change
-- The game takes that lock away again whenever a save is loaded and after every knockout, so it is looked at every frame.
local CLOCK = {[6] = true, [15] = true}
local function prepare(id)
	local v, want = yes(HUDComponentGetLocked, id) and true or false, CLOCK[id] or false
	if v ~= want then try(ToggleHUDComponentLocked, id, want) H.locked[id] = v end
end
local function asBefore(id) if H.locked[id] ~= nil then try(ToggleHUDComponentLocked, id, H.locked[id]) H.locked[id] = nil end end
-- hides one more part by its number, to find out which one a piece on the screen is. Not kept: it starts at Off every time
function HUD.testItem()
	return {label = "HUD part test", adjust = true, value = function() if H.test < 0 then return "Off" end return tostring(H.test) end,
		run = function(dir) H.test = math.mod(H.test + 1 + (dir or 1) + 49, 49) - 1 end}
end
local function test(hide)
	local id = hide and H.test >= 0 and H.test or nil
	if H.tried and H.tried ~= id then -- the one before comes back, if it was there: some parts are only shown at times
		if H.triedWas then show(H.tried, true) end
		asBefore(H.tried)
		H.tried = nil
	end
	if not id then return end
	for _, g in ipairs(GAME) do if g == id then return end end -- hidden already
	if H.tried ~= id then
		H.tried, H.triedWas = id, visible(id)
		prepare(id)
	end
	show(id, false)
end
local function ownMap() return S.hud_style == "Hidden" or S.wp_minimap ~= "Off" end -- indoors too: the radar sat on top of the clock and money there. Off keeps the game's radar
local function meters(hide)
	test(hide)
	if not hide then
		if not H.was then return end
		for _, id in ipairs(GAME) do
			if H.was[id] then show(id, true) end
			asBefore(id)
		end
		H.was, H.radar = nil, nil
		return
	end
	if not H.was then -- what the game showed, to give it back as it was
		H.was = {}
		for _, id in ipairs(GAME) do H.was[id] = visible(id) prepare(id) end
	end
	for id in pairs(CLOCK) do prepare(id) end
	for _, id in ipairs(GAME) do -- every frame: the game shows them again now and then
		if id ~= RADAR or ownMap() then
			show(id, false)
			if id == RADAR then H.radar = true end
		elseif H.radar then
			H.radar = nil
			if H.was[id] then show(id, true) end
		end
	end
end
function HUD.modern() return H.on or false end
function HUD.skills() return H.skills or false end
function HUD.update(now, off)
	local on = S.hud_style ~= "Classic" and not yes(MissionActive) and not yes(MinigameIsActive)
	if not on or not off then meters(on) end
	H.on = on
	H.seen = not off and on and S.hud_style ~= "Hidden" and now or nil
	H.skills = H.seen and COMBAT.advanced() and COMBAT.aiming() or false
end

-- ============================================================ drawing
local ART
local function art(name) -- white pictures that come with the mod; without them there are plain boxes
	if not ART then
		ART = {}
		for _, n in ipairs({"disc", "ring", "heart", "bolt", "star"}) do
			local ok, t = try(CreateTexture, "hud_" .. n .. ".png")
			if ok and t then ART[n] = t end
		end
	end
	return ART[name]
end
local function aspect()
	local ok, a = try(GetDisplayAspectRatio)
	if ok and type(a) == "number" and a > 0.5 then return a end
	return 16 / 9
end
local function box(x, y, w, h, r, g, b, a) DrawRectangle(x, y, w, h, r, g, b, a) end
-- size: part of the screen's height
function HUD.icon(name, x, y, size, r, g, b, a)
	local t, asp = art(name), aspect()
	if t then DrawTexture2(t, x, y, size / asp, size, 0, r, g, b, a or 255)
	else box(x - size / asp / 2, y - size / 2, size / asp, size, r, g, b, a or 255) end
end
local icon = HUD.icon
local k = 1 -- "HUD size", 1 = 90%, the size it has always had
local function plate(x, y, w, h) box(x, y, w, h, 10, 12, 18, 190 * S.hud_back) end
local function slim(y, pic, part, cuts, r, g, b)
	local x, w = 0.022, 0.2 * k
	plate(x, y, w, 0.03 * k)
	icon(pic, x + 0.013 * k, y + 0.015 * k, 0.02 * k, r, g, b)
	x, w, y = x + 0.026 * k, w - 0.034 * k, y + 0.011 * k
	local h = 0.008 * k
	box(x, y, w, h, 255, 255, 255, 45)
	if part > 0 then box(x, y, w * math.min(1, part), h, r, g, b, 255) end
	for i = 1, cuts - 1 do box(x + w * i / cuts - 0.001, y, 0.002, h, 10, 12, 18, 255) end
end
local RIGHT = 0.978
local function chip(y, str, r, g, b) -- a line at the top right; the box is as wide as the text
	local w = 0.012 * string.len(str) * 0.75 * k
	UI.setFont(k)
	local ok, tw = pcall(MeasureText, str)
	if ok and type(tw) == "number" and tw > 0 then w = tw end
	plate(RIGHT - w - 0.016 * k, y, w + 0.016 * k, 0.034 * k)
	UI.text(str, RIGHT - 0.008 * k, y + 0.006 * k, k, "R", r, g, b)
	return y + 0.04 * k
end
-- the four buttons as they lie on the pad, each with what it does together with R1 or R2
local MOVES = {{"square", "THROW", -0.052, 0, 236, 130, 190}, {"triangle", "SUPER", 0, -0.074, 96, 214, 170}, {"circle", "POWER", 0.052, 0, 240, 100, 96}, {"cross", "BREAK", 0, 0.074, 120, 160, 250}}
local SHORT = {Square = "SQ", Triangle = "TRI", Circle = "CIR", ["Left Shift"] = "L SHIFT", ["Left Alt"] = "L ALT", Space = "SPACE", ["Left mouse"] = "LMB"}
local function drawMoves()
	local cx, cy = 0.9, 0.8
	if prompts() then cy = 0.48 end -- above the game's own prompts
	local ready = {COMBAT.ready()}
	local ar, ag, ab = UI.accent()
	for i, m in ipairs(MOVES) do
		local x, y, r, g, b = cx + m[3], cy + m[4], m[5], m[6], m[7]
		if not ready[i] then r, g, b = 110, 116, 128 end
		icon("disc", x, y, 0.088, 10, 12, 18, 205)
		icon("ring", x, y, 0.088, r, g, b)
		local key = UI.btn(m[1])
		UI.text(SHORT[key] or key, x, y - 0.022, 0.7, "C", r, g, b, 255, 0.038)
		local t = ready[i] and 255 or 150
		UI.text(m[2], x, y + 0.002, 0.62, "C", t, t, t, 255, 0.042)
	end
	for i = 1, 4 do -- substitutions
		local r, g, b = 80, 86, 98
		if i <= COMBAT.marks() then r, g, b = ar, ag, ab end
		icon("disc", cx - 0.021 + (i - 1) * 0.014, cy - 0.135, 0.014, r, g, b)
	end
	UI.text((SHORT[UI.btn("guard")] or UI.btn("guard")) .. " +", cx, cy - 0.012, 0.7, "C", 225, 228, 235, 255, 0.045)
end
function HUD.draw(now)
	if not H.seen or now - H.seen > 200 or now < H.seen or AreaIsLoading() or yes(GetCutsceneRunning) or yes(IsGamePaused) then return end
	local ar, ag, ab = UI.accent()
	k = S.hud_scale / 0.9
	if S.hud_bars and not (S.fight_bars and COMBAT.aiming() and S.fight_advanced) then -- in a fight both are at the top, with the opponent's
		local hp = (PlayerGetHealth() or 0) / math.max(1, num(PedGetMaxHealth, gPlayer) or 100)
		if hp < 0.3 then slim(0.028, "heart", hp, 1, 235, 70, 80) else slim(0.028, "heart", hp, 1, 244, 114, 152) end
		local p = COMBAT.power()
		if p >= 300 then slim(0.028 + 0.036 * k, "bolt", 1, 3, ar, ag, ab) else slim(0.028 + 0.036 * k, "bolt", p / 300, 3, 84, 160, 246) end
	end
	local y = 0.028
	if S.show_hud then
		local h, m = ClockGet()
		y = chip(y, BM.clockText(h or 0, m or 0), 235, 235, 240)
		y = chip(y, "$" .. string.format("%.2f", (PlayerGetMoney() or 0) / 100), 120, 214, 140)
	end
	local stars = math.min(5, math.ceil((num(PlayerGetPunishmentPoints) or 0) / 60))
	if stars > 0 and S.hud_stars then
		plate(RIGHT - 0.092 * k, y, 0.092 * k, 0.034 * k)
		for i = 1, 5 do
			local r, g, b = 70, 76, 88
			if i <= stars then r, g, b = 255, 255, 255 end
			icon("star", RIGHT - (0.078 - (i - 1) * 0.016) * k, y + 0.017 * k, 0.022 * k, r, g, b)
		end
		y = y + 0.04 * k
	end
	local w = num(PedGetWeapon, gPlayer) or -1
	if w ~= -1 and S.hud_weapon then
		local str = WHEEL.NAMES[w] or "Weapon"
		local n = num(PedGetAmmoCount, gPlayer, w)
		if n and n > 1 then str = str .. "   " .. math.floor(n) end
		chip(y, str, ar, ag, ab)
	end
	if H.skills then drawMoves() end
end
