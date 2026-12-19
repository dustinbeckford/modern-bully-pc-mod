-- BULLY MODERN - the phone in Jimmy's hand: it slides up at the bottom right and the world goes on behind it. This file draws it and
-- keeps his hands free to walk; what is on it (apps, messages, calls) is in phone.lua. The pictures phone_*.png come with the mod.
-- Sizes are parts of the screen's height, counted from the upper left corner of the phone's glass.
HAND = {WALLS = {"Sunset", "Night", "Day", "Colour"}, rows = 8}
local try, yes, num = BM.try, BM.yes, BM.num
local floor, min, max = math.floor, math.min, math.max
local BH, BW, EDGE = 0.77, 0.385, 0.012 -- the body; the glass is EDGE smaller on every side
local GH, GW = BH - 2 * EDGE, BW - 2 * EDGE
local M, INNER = 0.016, GW - 0.032 -- margin, and what is left between the margins
local TOP, LOW = 0.098, 0.690 -- a page's contents go from here to there
local COLOURS = {{232, 93, 117}, {88, 148, 246}, {72, 187, 130}, {240, 160, 70}, {158, 112, 230}, {60, 184, 200}, {214, 96, 190}, {140, 152, 172}}
local A = {s = 0}
local asp, ox, oy = 16 / 9, 0, 0

-- ============================================================ drawing on the glass
local ART = {}
local function art(name)
	if ART[name] == nil then
		local ok, t = try(CreateTexture, "phone_" .. name .. ".png")
		ART[name] = ok and t or false
	end
	return ART[name]
end
local function rect(x, y, w, h, r, g, b, a) DrawRectangle(ox + x / asp, oy + y, w / asp, h, r, g, b, a or 255) end
local function pic(name, x, y, w, h, r, g, b, a) -- x, y: the middle
	local t = art(name)
	if t then DrawTexture2(t, ox + x / asp, oy + y, w / asp, h, 0, r, g, b, a or 255)
	else rect(x - w / 2, y - h / 2, w, h, r, g, b, a) end
end
local function write(str, x, y, scale, align, r, g, b, a, w)
	UI.flat = true
	UI.text(str, ox + x / asp, oy + y, scale, align, r, g, b, a or 255, w and w / asp)
	UI.flat = nil
end
local CORNER -- the same disc four times, each showing one quarter
local function round(x, y, w, h, rad, r, g, b, a) -- a box with round corners
	if CORNER == nil then
		CORNER = {}
		for i, c in ipairs({{0, 0}, {0.5, 0}, {0, 0.5}, {0.5, 0.5}}) do
			local ok, t = try(CreateTexture, "phone_dot.png")
			if not ok or not t or not try(SetTextureBounds, t, c[1], c[2], c[1] + 0.5, c[2] + 0.5) then CORNER = false break end
			CORNER[i] = t
		end
	end
	rad = min(rad, w / 2, h / 2)
	if not CORNER then rect(x, y, w, h, r, g, b, a) return end
	for i, t in ipairs(CORNER) do
		local cx, cy = x, y
		if i == 2 or i == 4 then cx = x + w - rad end
		if i > 2 then cy = y + h - rad end
		DrawTexture(t, ox + cx / asp, oy + cy, rad / asp, rad, r, g, b, a or 255)
	end
	if w > 2 * rad then
		rect(x + rad, y, w - 2 * rad, rad, r, g, b, a)
		rect(x + rad, y + h - rad, w - 2 * rad, rad, r, g, b, a)
	end
	if h > 2 * rad then rect(x, y + rad, w, h - 2 * rad, r, g, b, a) end
end
local function face(who, x, y, size) -- a contact's picture: the first letter of the name on a colour
	local name, n = PHONE.nameOf(who)
	local c = COLOURS[math.mod(n or 7, 8) + 1]
	pic("dot", x, y, size, size, c[1], c[2], c[3])
	write(string.sub(name, 1, 1), x, y - size * 0.34, size * 23, "C", 255, 255, 255)
end
local function wrap(str, wide) return WP.wrap(str, wide) end
local function begins(str, wide) -- the first line of it
	local l = wrap(str, wide)
	return l[2] and l[1] .. "..." or l[1]
end
HAND.begins = begins
local function widest(lines, scale) -- of a few lines
	local w = 0
	for _, l in ipairs(lines) do
		UI.setFont(scale)
		local ok, tw = pcall(MeasureText, l)
		w = max(w, ok and type(tw) == "number" and tw > 0 and tw * asp or string.len(l) * 0.0131 * scale)
	end
	return w
end

-- ============================================================ the phone itself
local function body(now, wall, dim) -- and the line at the top
	local ar, ag, ab = UI.accent()
	local ok, a = try(GetDisplayAspectRatio)
	asp = ok and type(a) == "number" and a > 0.5 and a or 16 / 9
	local k = 1 - A.s
	ox, oy = 0.978 - (BW - EDGE) / asp, 0.205 + EDGE + k * k * 0.85
	pic("body", GW / 2, GH / 2, BW, BH, 255, 255, 255)
	if not wall then pic("glass", GW / 2, GH / 2, GW, GH, 17, 19, 26)
	elseif S.phone_wall == "Colour" then pic("glass", GW / 2, GH / 2, GW, GH, ar * 0.42, ag * 0.42, ab * 0.42)
	else pic(string.lower(S.phone_wall), GW / 2, GH / 2, GW, GH, 255, 255, 255) end
	if dim then pic("glass", GW / 2, GH / 2, GW, GH, 8, 10, 16, dim) end
	round(GW / 2 - 0.045, 0.011, 0.09, 0.022, 0.011, 0, 0, 0)
	local h, m = ClockGet()
	write(BM.clockText(h or 0, m or 0), 0.026, 0.012, 0.66, "L", 255, 255, 255, 255, 0.09)
	for i = 1, 4 do rect(GW - 0.082 + i * 0.007, 0.029 - i * 0.0035, 0.0045, i * 0.0035, 255, 255, 255) end
	round(GW - 0.047, 0.015, 0.024, 0.014, 0.004, 255, 255, 255, 110)
	round(GW - 0.045, 0.017, 0.016, 0.010, 0.003, 255, 255, 255)
end
local function foot(str)
	if str then write(str, GW / 2, 0.701, 0.6, "C", 168, 174, 188, 255, INNER) end
	round(GW / 2 - 0.06, GH - 0.014, 0.12, 0.005, 0.0025, 255, 255, 255, 200)
end
local function keys()
	if not BM.usingPad() then return "Enter", "Backspace" end
	local yesKey, noKey = "Cross", "Circle"
	if S.button_icons == "Xbox" then yesKey, noKey = "A", "B" end
	if S.pad_swap_confirm then return noKey, yesKey end
	return yesKey, noKey
end
local function slide(now, want) -- true while any of it is to be seen
	local dt = min(60, max(0, now - (A.last or now)))
	A.last = now
	if want then A.s = min(1, A.s + dt / 200) else A.s = max(0, A.s - dt / 160) end
	return A.s > 0
end

-- ============================================================ home
local function home(items)
	local h, m = ClockGet()
	write(BM.clockText(h or 0, m or 0), GW / 2, 0.046, 2.3, "C", 255, 255, 255, 255, INNER)
	write("Level " .. LIFE.level() .. "     $" .. string.format("%.2f", (PlayerGetMoney() or 0) / 100), GW / 2, 0.116, 0.78, "C", 255, 255, 255, 235, INNER)
	local n = PHONE.newest()
	if n then
		round(M, 0.150, INNER, 0.070, 0.016, 20, 22, 30, 205)
		face(n.who, M + 0.033, 0.185, 0.044)
		write(PHONE.nameOf(n.who), M + 0.066, 0.159, 0.78, "L", 255, 255, 255, 255, 0.24)
		write(begins(n.text, 36), M + 0.066, 0.186, 0.68, "L", 205, 210, 220, 255, INNER - 0.08)
	end
	local ar, ag, ab = UI.accent()
	for i, it in ipairs(items) do
		local x, y = GW / 2 + (math.mod(i - 1, 3) - 1) * 0.108, 0.275 + floor((i - 1) / 3) * 0.140
		local size = 0.072
		if i == gCursor then
			size = 0.080
			round(x - 0.050, y - 0.050, 0.1, 0.128, 0.018, 255, 255, 255, 70)
		end
		pic("tile", x, y, size, size, it.colour[1], it.colour[2], it.colour[3])
		pic(it.icon, x, y, size * 0.62, size * 0.62, 255, 255, 255)
		if i == gCursor then ar, ag, ab = 255, 255, 255 else ar, ag, ab = 232, 234, 240 end
		write(it.label, x, y + 0.046, 0.68, "C", ar, ag, ab, 255, 0.098)
		local b = it.badge and it.badge() or 0
		if b > 0 then
			pic("dot", x + 0.034, y - 0.034, 0.028, 0.028, 240, 62, 62)
			write(tostring(b), x + 0.034, y - 0.0445, 0.66, "C", 255, 255, 255)
		end
	end
	local ok, no = keys()
	foot(ok .. "  open        " .. no .. "  put away")
end

-- ============================================================ inside an app
local function switch(x, y, on) -- x: right edge
	local r, g, b = 92, 98, 112
	if on then r, g, b = 64, 196, 104 end
	round(x - 0.044, y - 0.012, 0.044, 0.024, 0.012, r, g, b)
	pic("dot", on and x - 0.012 or x - 0.032, y, 0.020, 0.020, 255, 255, 255)
end
local function row(it, y, h, on)
	local ar, ag, ab = UI.accent()
	local label, deeper = string.gsub(it.label, "  >$", "")
	local v = it.value and it.value()
	if v == "" then v = nil end
	local x, right, mid = M + 0.012, GW - M - 0.010, y + h / 2
	if on then round(M, y + 0.001, INNER, h - 0.002, 0.012, ar, ag, ab, 70) round(M, y + 0.010, 0.004, h - 0.020, 0.002, ar, ag, ab) end
	if it.who then
		local size = it.sub and 0.044 or 0.034
		face(it.who, x + size / 2, mid, size)
		x = x + size + 0.010
	end
	local r, g, b = 226, 229, 236
	if it.info or it.dim then r, g, b = 140, 148, 162 elseif on then r, g, b = 255, 255, 255 end
	local room = right - x
	if it.sub then -- a conversation: the name, and how the last message starts
		write(label, x, y + 0.008, 0.82, "L", r, g, b, 255, room - 0.02)
		write(it.sub, x, y + 0.035, 0.68, "L", 160, 168, 182, 255, room - 0.02)
		if it.new then pic("dot", right - 0.006, mid, 0.014, 0.014, 70, 150, 250) end
		return
	end
	write(label, x, mid - 0.013, 0.82, "L", r, g, b, 255, v and room * 0.60 or room - 0.02)
	if v == "On" or v == "Off" then switch(right, mid, v == "On")
	elseif v then
		if it.adjust and on then v = "< " .. v .. " >" end
		if not it.adjust then ar, ag, ab = 160, 168, 182 end
		write(tostring(v), right, mid - 0.012, 0.74, "R", ar, ag, ab, 255, room * 0.38)
	elseif deeper > 0 then write(">", right, mid - 0.013, 0.82, "R", 130, 138, 152) end
	if it.part then UI.bar(ox + x / asp, oy + y + h - 0.005, room / asp, 0.0025, it.part, UI.accent()) end
end
local function details(it, y) -- what the entry means, in what is left below the list
	if not it then return end
	local d = it.desc or BM.DESC[(string.gsub(it.label, "  >$", ""))]
	local lines, more = {}, it.side and it.side() or {}
	if d then lines = wrap(d, 40) end
	if not lines[1] and not more[1] then return end
	local low = LOW
	round(M, y, INNER, low - y, 0.014, 34, 37, 48)
	local ty, size = y + 0.010, 0.70
	local w = widest(lines, size)
	if w > INNER - 0.026 then size = size * (INNER - 0.026) / w end -- all lines alike
	for _, l in ipairs(lines) do
		if ty > low - 0.026 then return end
		write(l, M + 0.013, ty, size, "L", 206, 211, 222)
		ty = ty + 0.0235
	end
	ty = ty + 0.004
	local ar, ag, ab = UI.accent()
	for _, s in ipairs(more) do -- {label, value, part of a bar}
		if ty > low - (s[3] and 0.034 or 0.026) then return end
		write(s[1], M + 0.013, ty, 0.68, "L", 150, 158, 172, 255, INNER * 0.5)
		if s[2] then write(tostring(s[2]), GW - M - 0.013, ty, 0.68, "R", 240, 240, 245, 255, INNER * 0.42) end
		ty = ty + 0.0235
		if s[3] then
			UI.bar(ox + (M + 0.013) / asp, oy + ty, (INNER - 0.026) / asp, 0.005, s[3], ar, ag, ab)
			ty = ty + 0.010
		end
	end
end
local function chat(who, from, to) -- the newest at the bottom, as many as fit
	local y = to
	for _, m in ipairs(PHONE.thread(who)) do -- newest first
		local lines = wrap(m.text, 31)
		local h = table.getn(lines) * 0.0235 + 0.016
		y = y - h - 0.008
		if y < from then return end
		local w, size = widest(lines, 0.70), 0.70
		if w > INNER * 0.80 then w, size = INNER * 0.80, size * INNER * 0.80 / w end
		w = w + 0.026
		local x, r, g, b = M, 48, 52, 66
		if m.me then x, r, g, b = GW - M - w, 40, 120, 240 end
		round(x, y, w, h, 0.014, r, g, b)
		for i, l in ipairs(lines) do write(l, x + 0.013, y + 0.007 + (i - 1) * 0.0235, size, "L", 255, 255, 255) end
	end
end
local function inside(items, pg)
	local ar, ag, ab = UI.accent()
	local n, y, h, low = table.getn(items), TOP, 0.048, 0.545
	pic("back", M + 0.008, 0.070, 0.022, 0.022, ar, ag, ab)
	local who = pg.who or pg.chat and pg.chat()
	write(pg.chat and who and PHONE.nameOf(who) or pg.title, GW / 2, 0.056, 0.98, "C", 255, 255, 255, 255, INNER - 0.08)
	rect(M, 0.092, INNER, 0.0015, 255, 255, 255, 30)
	if pg.chat and who then
		y = LOW - min(n, 5) * h
		low = LOW
		chat(who, TOP, y - 0.004)
	elseif pg.who then
		face(who, GW / 2, y + 0.052, 0.088)
		y = y + 0.108
		low = y + 6 * h
	elseif items[1] and items[1].sub then h, low = 0.066, LOW end
	local rows = min(n, floor((low - y) / h + 0.01))
	HAND.rows = max(1, rows)
	if gCursor - 1 < gScroll then gScroll = gCursor - 1 end
	if gCursor > gScroll + rows then gScroll = gCursor - rows end
	gScroll = BM.clamp(gScroll, 0, max(0, n - rows))
	for i = 1, rows do row(items[gScroll + i], y + (i - 1) * h, h, gScroll + i == gCursor) end
	if n > rows then
		local all = rows * h
		round(GW - 0.010, y + all * gScroll / n, 0.004, all * rows / n, 0.002, 255, 255, 255, 110)
	end
	if not pg.chat and low < LOW then details(items[gCursor], y + rows * h + 0.010) end
	local ok, no = keys()
	foot(ok .. "  select        " .. no .. "  back")
end
function HAND.page(items, pg)
	local now = GetSystemTimer()
	slide(now, true)
	body(now, pg.grid)
	if pg.grid then home(items) else inside(items, pg) end
end

-- ============================================================ a call
local function button(x, r, g, b, key, what)
	pic("dot", x, 0.575, 0.078, 0.078, r, g, b)
	pic("call", x, 0.573, 0.044, 0.044, 255, 255, 255)
	write(what, x, 0.622, 0.74, "C", 255, 255, 255, 255, 0.15)
	write(key, x, 0.648, 0.64, "C", 190, 196, 210, 255, 0.15)
end
local function calling(c, now)
	local age = now - c.t
	local beat = c.phase == "ring" and math.mod(age, 900) / 900 or 0
	if c.phase == "ring" then pic("dot", GW / 2, 0.215, 0.13 + beat * 0.09, 0.13 + beat * 0.09, 255, 255, 255, 70 * (1 - beat)) end
	face(c.who, GW / 2, 0.215, 0.13)
	write(c.name, GW / 2, 0.305, 1.45, "C", 255, 255, 255, 255, INNER)
	local up, down = UI.btn("up"), UI.btn("down")
	local state = "On the phone"
	if c.phase == "ring" then state = "is calling you" elseif c.phase == "dial" then state = "Calling" .. string.rep(".", 1 + math.mod(floor(age / 400), 3)) end
	write(state, GW / 2, 0.350, 0.86, "C", 214, 218, 228, 255, INNER)
	if c.phase == "ring" then button(GW * 0.28, 236, 66, 66, down, "Ignore") button(GW * 0.72, 56, 190, 96, up, "Answer")
	elseif c.phase == "ask" then button(GW * 0.28, 236, 66, 66, down, "No") button(GW * 0.72, 56, 190, 96, up, "Yes")
	elseif c.phase == "dial" then button(GW / 2, 236, 66, 66, down, "Hang up")
	else write(up .. ": go on", GW / 2, 0.640, 0.70, "C", 190, 196, 210, 255, INNER) end
	foot()
	-- what is said is at the bottom of the screen, as in a cutscene
	local said = c.phase == "talk" and c.lines[c.i] or c.phase == "ask" and c.ask
	if said then
		UI.text(c.name, 0.48, 0.842, 0.86, "C", 120, 200, 255, 255, 0.5)
		UI.text(said, 0.48, 0.870, 1.08, "C", 255, 255, 255, 255, 0.50)
	end
end
function HAND.draw(c, now) -- while no app is open: a call, or the phone on its way back into the pocket
	if not slide(GetSystemTimer(), c ~= nil) then return end
	body(now, true, c and 120)
	if c then calling(c, now) end
end
function HAND.hide() A.s = 0 end

-- ============================================================ his hands: he can walk while he looks at it
local WALK = {16, 17, 18, 19, 24} -- the sticks, and what the fighter controls leave to the game as well
function HAND.walk(on) -- false: he stands still, as with the menu. nil: everything back
	if on == A.walk then return end
	if A.walk then try(PlayerLockButtonInputsExcept, false) end
	if on then
		PlayerSetControl(1)
		try(PlayerLockButtonInputsExcept, true, unpack(WALK))
	elseif on == false then PlayerSetControl(0) end
	A.walk = on
end
