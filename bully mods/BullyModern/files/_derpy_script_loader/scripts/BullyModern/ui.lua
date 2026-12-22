-- BULLY MODERN - how the menu and the messages look: tabs on top, the list on the left, what it does on the right.

UI = {ROWS = 13, tab = 1}
local try = BM.try
local floor, min, max = math.floor, math.min, math.max
local clock = GetSystemTimer or GetTimer -- goes on while the game is paused

UI.ACCENTS = {{"Gold", 255, 200, 60}, {"Cyber yellow", 250, 240, 40}, {"Pink", 255, 70, 160}, {"Cyan", 60, 215, 245}, {"Green", 90, 220, 120}, {"Red", 255, 85, 75}, {"Blue", 95, 160, 255}}
function UI.accent()
	for _, a in ipairs(UI.ACCENTS) do if a[1] == S.ui_accent then return a[2], a[3], a[4] end end
	return 255, 200, 60
end
UI.FONTS = {"Bahnschrift", "Segoe UI Semibold", "Arial"}

-- text from its upper edge; align L, C or R. Shrunk when it would be wider than w
function UI.setFont(scale)
	if not pcall(SetTextFont, S.ui_font) then SetTextFont("Arial") end
	SetTextScale(scale)
end
function UI.text(str, x, y, scale, align, r, g, b, a, w)
	local function set()
		UI.setFont(scale)
		SetTextAlign(align or "L", "T")
	end
	if w then
		set()
		local ok, tw = pcall(MeasureText, str)
		if ok and type(tw) == "number" and tw > w then scale = max(scale * w / tw, scale * 0.6) end
	end
	set()
	if not UI.flat then SetTextOutline() end
	SetTextPosition(x, y)
	SetTextColor(r or 255, g or 255, b or 255, a or 255)
	DrawText(str)
end
local text = UI.text
local function box(x, y, w, h, r, g, b, a) DrawRectangle(x, y, w, h, r, g, b, a) end
local function bar(x, y, w, h, part, r, g, b)
	box(x, y, w, h, 255, 255, 255, 35)
	part = max(0, min(1, part))
	if part > 0 then box(x, y, w * part, h, r, g, b, 255) end
end
UI.bar = bar
local function aspect()
	local ok, a = try(GetDisplayAspectRatio)
	if ok and type(a) == "number" and a > 0.5 then return a end
	return 16 / 9
end

-- what a button is called: on a PlayStation pad, on an Xbox pad, and the key the game usually has for it
local NAMES = {square = {"Square", "X", "Left Shift"}, triangle = {"Triangle", "Y", "R"}, circle = {"Circle", "B", "Space"}, cross = {"X", "A", "Left Alt"},
	guard = {"R1", "RB", "Left mouse"}, lock = {"L2", "LT", "Right mouse"}, up = {"D-pad Up", "D-pad Up", "Up arrow"}, down = {"D-pad Down", "D-pad Down", "Down arrow"},
	left = {"D-pad Left", "D-pad Left", "Left arrow"}, leftright = {"D-pad left / right", "D-pad left / right", "Left / right arrow"}, look = {"Right stick", "Right stick", "Mouse"},
	stick = {"Stick", "Stick", "Direction"}, l1r1 = {"L1 / R1", "LB / RB", "Q / E"}}
function UI.btn(what)
	local n = NAMES[what]
	if not BM.usingPad() then return n[3] elseif S.button_icons == "Xbox" then return n[2] end
	return n[1]
end
-- both fighters at the top of the screen: Jimmy on the left, foes = {{part, name}, ...} on the right
function UI.fightBars(mine, foes)
	local function one(x, y, w, part, name, left)
		part = max(0, min(1, part))
		box(x, y, w, 0.026, 10, 12, 18, 190)
		local r, g = 90, 215
		if part < 0.3 then r, g = 235, 70 elseif part < 0.6 then r, g = 240, 190 end
		box(left and x + w * (1 - part) or x, y + 0.004, w * part, 0.018, r, g, 90, 240)
		text(name, left and x + w or x, y + 0.03, 0.9, left and "R" or "L", 255, 255, 255)
	end
	one(0.1, 0.06, 0.34, mine, FIGHT.me(), true)
	for i, f in ipairs(foes) do one(0.56, 0.06 + (i - 1) * 0.062, 0.34, f.part, string.upper(f.name)) end
	text("VS", 0.5, 0.052, 1.6, "C", UI.accent())
end

-- ============================================================ messages
local cards = {}
local KIND = {bad = {255, 85, 75}, phone = {90, 200, 250}}
function UI.toast(title, body, kind)
	local now, k = clock(), 1
	if S.ui_notes == "Short" then k = 0.6 elseif S.ui_notes == "Long" then k = 2 end
	title = tostring(title)
	for _, c in ipairs(cards) do
		if c.title == title and c.body == body then c.ends = now + 3200 * k return end
	end
	if not body and cards[1] and not cards[table.getn(cards)].body then table.remove(cards) end -- short notes replace each other
	local lines = {}
	if body then lines = WP.wrap(body, 36) end
	local card = {title = title, body = body, heads = WP.wrap(title, 32), lines = lines, kind = kind, t = now, ends = now + 3000 * k}
	if body then card.ends = now + 5000 * k end
	table.insert(cards, card)
	while table.getn(cards) > 4 do table.remove(cards, 1) end
end
function UI.drawToasts()
	if not cards[1] or PHOTO.on() then return end
	local now, w, y = clock(), 0.262, 0.27
	local left = 0.72
	if PHONE.up() then left = 0.45 elseif gMenuOpen then left, y = 0.678, 0.68 end -- in the free corner of the menu
	for i = table.getn(cards), 1, -1 do
		if now > cards[i].ends or now < cards[i].t - 1000 then table.remove(cards, i) end
	end
	for _, c in ipairs(cards) do
		local a, x = 1, left
		if now - c.t < 180 then
			a = max(0, now - c.t) / 180
			x = x + (1 - a) * 0.04
		end
		if c.ends - now < 300 then a = max(0, (c.ends - now) / 300) end
		local h = 0.022 + table.getn(c.heads) * 0.030 + table.getn(c.lines) * 0.026
		if gMenuOpen and not PHONE.up() and y + h > 0.90 then return end
		local r, g, b = UI.accent()
		if KIND[c.kind] then r, g, b = unpack(KIND[c.kind]) end
		box(x, y, w, h, 10, 12, 18, 225 * a)
		box(x, y, 0.004, h, r, g, b, 255 * a)
		if not c.body then r, g, b = 255, 255, 255 end
		local ty = y + 0.009
		for _, l in ipairs(c.heads) do
			text(l, x + 0.014, ty, 0.95, "L", r, g, b, 255 * a, w - 0.02)
			ty = ty + 0.030
		end
		for _, l in ipairs(c.lines) do
			text(l, x + 0.014, ty, 0.82, "L", 225, 228, 235, 255 * a, w - 0.02)
			ty = ty + 0.026
		end
		y = y + h + 0.010
	end
end

-- ============================================================ the menu
local A = {}
function UI.opened() A = {t = clock()} end
local function header()
	local ar, ag, ab = UI.accent()
	text("BULLY", 0.06, 0.045, 1.9, "L", 255, 255, 255)
	text("MODERN", 0.152, 0.045, 1.9, "L", ar, ag, ab)
	local n, into, need = LIFE.level()
	text("LEVEL " .. n, 0.94, 0.047, 1.0, "R", ar, ag, ab)
	bar(0.85, 0.082, 0.09, 0.005, need > 0 and into / need or 1, ar, ag, ab)
	local h, m = ClockGet()
	text(BM.clockText(h or 0, m or 0) .. "     $" .. string.format("%.2f", (PlayerGetMoney() or 0) / 100), 0.82, 0.052, 1.0, "R", 235, 235, 240)
end
local function tabs()
	local ar, ag, ab = UI.accent()
	local w = 0.88 / table.getn(BM.TABS)
	box(0.06, 0.112, 0.88, 0.046, 255, 255, 255, 14)
	local goal = 0.06 + (UI.tab - 1) * w
	A.tabX = A.tabX and A.tabX + (goal - A.tabX) * 0.35 or goal
	box(A.tabX, 0.112, w, 0.046, ar, ag, ab, 255)
	for i, t in ipairs(BM.TABS) do
		local x = 0.06 + (i - 0.5) * w
		if i == UI.tab then
			UI.flat = true
			text(t[1], x, 0.122, 0.95, "C", 16, 18, 24, 255, w - 0.01)
			UI.flat = nil
		else text(t[1], x, 0.122, 0.95, "C", 190, 195, 205, 255, w - 0.01) end
	end
end
local function switch(x, y, on, asp) -- x: right edge
	local w, h = 0.050 / asp, 0.022
	local k, gap = h - 0.006, 0.003 / asp
	if on then
		local r, g, b = UI.accent()
		box(x - w, y, w, h, r, g, b, 255)
		box(x - k / asp - gap, y + 0.003, k / asp, k, 16, 18, 24, 255)
	else
		box(x - w, y, w, h, 255, 255, 255, 45)
		box(x - w + gap, y + 0.003, k / asp, k, 170, 175, 185, 255)
	end
end
local ROW, X, W, Y = 0.0475, 0.06, 0.46, 0.225
local function plain(label) return (string.gsub(label, "  >$", "")) end
local function side(it)
	local x, y, w = 0.56, 0.180, 0.38
	local ar, ag, ab = UI.accent()
	box(x, y, w, 0.475, 12, 15, 22, 205)
	box(x, y, w, 0.003, ar, ag, ab, 255)
	if not it then return end
	x, w = x + 0.018, w - 0.036
	text(plain(it.label), x, y + 0.018, 1.35, "L", 255, 255, 255, 255, w)
	local ty = y + 0.068
	local d = it.desc or BM.DESC[plain(it.label)]
	if d then
		for _, l in ipairs(WP.wrap(d, 52)) do
			text(l, x, ty, 0.92, "L", 205, 210, 220, 255, w)
			ty = ty + 0.030
		end
	end
	if not it.side then return end
	ty = ty + 0.012
	for _, s in ipairs(it.side()) do -- {label, value, part of a bar}
		if ty > y + 0.43 then return end
		text(s[1], x, ty, 0.88, "L", 150, 158, 172, 255, w * 0.66)
		if s[2] then text(tostring(s[2]), x + w, ty, 0.88, "R", 240, 240, 245, 255, w * 0.5) end
		ty = ty + 0.030
		if s[3] then
			bar(x, ty, w, 0.007, s[3], ar, ag, ab)
			ty = ty + 0.018
		end
	end
end
local function drawRow(it, y, on, asp)
	local ar, ag, ab = UI.accent()
	local label, deeper = string.gsub(it.label, "  >$", "")
	local v = it.value and it.value()
	if v == "" then v = nil end
	local r, g, b = 225, 228, 235
	if it.info or it.dim then r, g, b = 140, 148, 162 elseif on then r, g, b = 255, 255, 255 end
	local right, ty = X + W - 0.014, y + 0.0095
	local lw = W - 0.03
	if v then lw = W * 0.58 end
	text(label, X + 0.016, ty, 0.95, "L", r, g, b, 255, lw)
	if v == "On" or v == "Off" then switch(right, y + 0.011, v == "On", asp)
	elseif v and it.adjust then
		if on then v = "<  " .. v .. "  >" end
		text(v, right, ty, 0.95, "R", ar, ag, ab, 255, W * 0.4)
	elseif v then text(tostring(v), right, ty, 0.9, "R", 190, 196, 208, 255, W * 0.38)
	elseif deeper > 0 then
		if not on then ar, ag, ab = 140, 148, 162 end
		text(">", right, ty, 0.95, "R", ar, ag, ab)
	end
	if it.part then
		ar, ag, ab = UI.accent()
		bar(X + 0.016, y + ROW - 0.0075, W - 0.03, 0.003, it.part, ar, ag, ab)
	end
end
local function hint(pause)
	if BM.usingPad() then
		local ok, no = "Cross", "Circle"
		if S.button_icons == "Xbox" then ok, no = "A", "B" end
		if S.pad_swap_confirm then ok, no = no, ok end
		if pause then return "Up / Down  move        Right  select, change        Left  back, change" end
		return ok .. "  select        " .. no .. "  back        Left / Right  change        L1 / R1  tab        L2 / R2  page"
	end
	if pause then return "Enter  select        Backspace  back        Left / Right  change" end
	return "Enter  select        Backspace  back        Left / Right  change        Q / E  tab        PgUp / PgDn  page"
end
function UI.draw(items, title)
	local now, asp = clock(), aspect()
	local pause = gMenuMode == "pause"
	local ar, ag, ab = UI.accent()
	local n = table.getn(items)
	local rows = min(n, UI.ROWS)
	if gCursor - 1 < gScroll then gScroll = gCursor - 1 end
	if gCursor > gScroll + rows then gScroll = gCursor - rows end
	gScroll = BM.clamp(gScroll, 0, max(0, n - rows))
	A.t = A.t or now
	local dim = 185
	if S.ui_dim == "See-through" then dim = 110 elseif S.ui_dim == "Dark" then dim = 235 end
	box(0, 0, 1, 1, 6, 8, 14, dim * BM.clamp((now - A.t) / 160, 0, 1))
	header()
	if not pause then tabs() end
	-- the list, with the way that led here above it
	local path = title
	if table.getn(gStack) > 1 and not pause then path = BM.TABS[UI.tab][1] .. "   /   " .. title end
	text(path, X, 0.180, 0.95, "L", ar, ag, ab, 255, W * 0.8)
	if n > rows then text(gCursor .. " / " .. n, X + W, 0.182, 0.85, "R", 160, 168, 180) end
	box(X, Y - 0.006, W, UI.ROWS * ROW + 0.012, 12, 15, 22, 190)
	local goal = Y + (gCursor - gScroll - 1) * ROW
	A.y = A.y and A.y + (goal - A.y) * 0.45 or goal
	if math.abs(A.y - goal) < 0.0005 then A.y = goal end
	if n > 0 then
		box(X, A.y, W, ROW - 0.003, ar, ag, ab, 50)
		box(X, A.y, 0.004, ROW - 0.003, ar, ag, ab, 255)
	end
	for row = 1, rows do drawRow(items[gScroll + row], Y + (row - 1) * ROW, gScroll + row == gCursor, asp) end
	if n > rows then -- how far down the list
		local all = UI.ROWS * ROW
		box(X + W + 0.004, Y, 0.003, all, 255, 255, 255, 30)
		box(X + W + 0.004, Y + all * gScroll / n, 0.003, all * rows / n, ar, ag, ab, 255)
	end
	side(items[gCursor])
	text(hint(pause), 0.5, 0.915, 0.85, "C", 170, 176, 190, 255, 0.88)
end

-- ============================================================ small prompt at the bottom ("what can I do here")
function UI.prompt(str)
	local ar, ag, ab = UI.accent()
	box(0.36, 0.868, 0.28, 0.040, 10, 12, 18, 200)
	box(0.36, 0.868, 0.28, 0.003, ar, ag, ab, 255)
	text(str, 0.5, 0.876, 0.9, "C", 255, 255, 255, 255, 0.27)
end
