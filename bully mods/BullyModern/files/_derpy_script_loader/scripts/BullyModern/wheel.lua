-- BULLY MODERN - the weapon wheel, as in GTA. Hold D-pad left (left arrow): the wheel; the right stick or the mouse picks a slot, Circle, L1 or R1
-- go through what is in it. Cross, letting go of the right stick over a slot, or letting go of D-pad left takes it. A quick tap goes back to the
-- weapon before. Not while locked on (the D-pad belongs to the fight then).
-- The game lets Jimmy carry one bat, plank and so on at a time and drops it for any other weapon; the wheel keeps every weapon he has had
-- (with the save) and hands it back when it is chosen. Weapons with ammo the game keeps itself; used up, they leave the wheel.
WHEEL = {}
local try, yes, num = BM.try, BM.yes, BM.num
local GROUPS = {{"Unarmed", {-1}}, {"Slingshots", {303, 306}}, {"Spud guns", {305, 396}}, {"Rockets", {307}},
	{"Throw", {301, 349, 309, 312, 313, 358, 320, 325}}, {"Pranks", {394, 399, 346, 372}},
	{"Melee", {300, 357, 299, 323, 324, 342, 404, 409, 410}}, {"Tools", {328, 321, 326, 437}}}
local AMMO = {[2] = true, [3] = true, [4] = true, [5] = true, [6] = true} -- groups whose weapons are counted
WHEEL.NAMES = {[-1] = "Fists", [303] = "Slingshot", [306] = "Super Sling", [305] = "Spud Gun", [396] = "Super Spud", [307] = "Rockets",
	[301] = "Firecracker", [349] = "Marbles", [309] = "Stink Bomb", [394] = "Itch Powder", [312] = "Eggs", [313] = "Snowballs",
	[326] = "Extinguisher", [321] = "Spray Can", [328] = "Camera", [320] = "Newspapers", [399] = "Bag of Poo", [300] = "Baseball Bat",
	[357] = "Cricket Bat", [299] = "Yardstick", [323] = "Two-by-Four", [324] = "Sledgehammer", [342] = "Water Pipe", [404] = "Umbrella",
	[409] = "Devil Fork", [410] = "Pinky Wand", [346] = "Dead Rat", [358] = "Banana", [372] = "Kick Me", [325] = "Band Ball", [437] = "Skateboard"}
local LEFT, CROSS, CIRCLE, L1, R1, OPEN_MS = 0, 7, 8, 11, 13, 220
local W = {pick = {}, mx = 0, my = 0, kept = {}}
local function weapon() return num(PedGetWeapon, gPlayer) or -1 end
local function ammo(g, id)
	local n = AMMO[g] and num(PedGetAmmoCount, gPlayer, id)
	if n and n > 0 then return tostring(math.floor(n)) end
end
local function kept() -- the weapons he has had, kept with the save when there is one
	if type(gSave) == "table" then
		if type(gSave.wheel_kept) ~= "table" then gSave.wheel_kept = W.kept end
		W.kept = gSave.wheel_kept
	end
	return W.kept
end
local function counted(id) for g = 2, 6 do for _, w in ipairs(GROUPS[g][2]) do if w == id then return true end end end end
local function note() -- what he holds now goes into the wheel's store, with its ammo
	local id, k = weapon(), kept()
	if id == -1 or not WHEEL.NAMES[id] then return end
	local n = counted(id) and num(PedGetAmmoCount, gPlayer, id) or 1
	if n and n > 0 then k[id] = math.floor(n) end
end
local function owned() -- what he has, slot by slot
	local list, k = {}, kept()
	for g, grp in ipairs(GROUPS) do
		list[g] = {}
		for _, id in ipairs(grp[2]) do
			local has = id == -1 or id == weapon() or yes(PlayerHasWeapon, id)
			if has and id ~= -1 then k[id] = k[id] or 1 end
			if not has and counted(id) then k[id] = nil end -- used up: the game keeps these itself
			if has or k[id] then table.insert(list[g], id) end
		end
	end
	return list
end
local function slotOf(id) for g, grp in ipairs(GROUPS) do for _, w in ipairs(grp[2]) do if w == id then return g end end end return 1 end
local function chosen(g) local l = W.have[g] return l[math.min(W.pick[g] or 1, table.getn(l))] end
local function equip(id)
	local was = weapon()
	if id == nil or id == was then return end
	note()
	if id == -1 then try(PedSetWeapon, gPlayer, -1, 0)
	else
		local n = yes(PlayerHasWeapon, id) and num(PedGetAmmoCount, gPlayer, id) or kept()[id] or 1
		try(PedSetWeapon, gPlayer, id, math.max(1, math.floor(n)))
	end
	W.last = was
end
function WHEEL.open() return W.open ~= nil end
local function close(take)
	if not W.open then return end
	local id = take and chosen(W.at)
	W.open, W.aimed = nil, nil
	if not gMenuOpen and not PHOTO.on() then PlayerSetControl(1) end
	if id then equip(id) try(SoundPlay2D, "ButtonUp") end
end
local function key(k) return BM.is(IsKeyPressed, k) and true or false end
local function stick(id) return num(GetStickValue, id, 0) or 0 end -- left and up are positive
function WHEEL.update(now, can)
	can = can and S.wheel
	local hold = BM.down(LEFT)
	if W.wait then -- taken with Cross or the stick: nothing more until D-pad left is let go
		if not hold or not can then W.wait = nil end
		return
	end
	if W.open and (not can or not hold) then close(can) W.t = nil return end
	if not can then W.t = nil return end
	if not W.open and (not W.noted or now - W.noted > 500) then W.noted = now note() end
	if hold then
		if not W.t or now < W.t then W.t, W.circle = now, BM.down(CIRCLE) or BM.down(L1) or BM.down(R1) or key("Q") or key("E") end
		if not W.open and now - W.t > OPEN_MS then
			W.have = owned()
			W.at = slotOf(weapon())
			for i, id in ipairs(W.have[W.at]) do if id == weapon() then W.pick[W.at] = i end end
			W.open, W.mx, W.my, W.cross = true, 0, 0, BM.down(CROSS)
			PlayerSetControl(0)
		end
	elseif W.t then -- a quick tap: the weapon before
		W.t = nil
		if W.last and (W.last == -1 or yes(PlayerHasWeapon, W.last) or kept()[W.last]) then
			local id = W.last
			equip(id)
			UI.toast(WHEEL.NAMES[id] or "Weapon")
		end
	end
	if not W.open then return end
	local x, y = -stick(18), stick(19) -- right and up
	if math.abs(stick(16)) + math.abs(stick(17)) > math.abs(x) + math.abs(y) then x, y = -stick(16), stick(17) end
	if not BM.usingPad() then
		local ok, mx, my = try(GetMouseInput)
		if ok and type(mx) == "number" and type(my) == "number" then -- the last bit of the way the mouse went
			W.mx, W.my = W.mx + mx, W.my - my
			local d = math.sqrt(W.mx * W.mx + W.my * W.my)
			if d > 40 then W.mx, W.my = W.mx * 40 / d, W.my * 40 / d end
			if d > 12 then x, y = W.mx / 40, W.my / 40 x, y = x * 2, y * 2 end
		end
	end
	local r = x * x + y * y
	if r > 0.3 then
		local a = math.atan2(x, y) / (2 * math.pi) * 8 -- 0 at the top, going clockwise
		W.at = math.mod(math.floor(a + 0.5) + 8, 8) + 1
	end
	-- the right stick: pointed at a slot and let go takes what is chosen there
	local rs = stick(18) * stick(18) + stick(19) * stick(19)
	if rs > 0.4 then W.aimed = true elseif W.aimed and rs < 0.05 then close(true) W.t, W.wait = nil, true return end
	local cr = BM.down(CROSS)
	if cr and not W.cross then close(true) W.t, W.wait = nil, true return end
	W.cross = cr
	-- through the weapons of one slot: Circle or R1 forward, L1 back
	local fw, bk = BM.down(CIRCLE) or BM.down(R1) or key("E"), BM.down(L1) or key("Q") -- Q and E as well: on the keyboard L1 and R1 are not on them
	local c = fw or bk
	if c and not W.circle then
		local n, i = table.getn(W.have[W.at]), math.min(W.pick[W.at] or 1, table.getn(W.have[W.at]))
		if n > 1 then
			if bk then i = i - 1 if i < 1 then i = n end else i = math.mod(i, n) + 1 end
			W.pick[W.at] = i try(SoundPlay2D, "ButtonDown")
		end
	end
	W.circle = c
end
function WHEEL.draw()
	if not W.open then return end
	local ar, ag, ab = UI.accent()
	local ok, asp = try(GetDisplayAspectRatio)
	if not ok or type(asp) ~= "number" or asp < 0.5 then asp = 16 / 9 end
	HUD.icon("disc", 0.5, 0.5, 0.3, 10, 12, 18, 215)
	for i = 1, 8 do
		local a = (i - 1) * math.pi / 4
		local x, y = 0.5 + math.sin(a) * 0.31 / asp, 0.5 - math.cos(a) * 0.31
		local on, id = i == W.at, W.have[i][1]
		if on then id = chosen(i) end
		HUD.icon("disc", x, y, 0.215, 10, 12, 18, 215)
		if on then HUD.icon("ring", x, y, 0.215, ar, ag, ab) else HUD.icon("ring", x, y, 0.215, 70, 76, 88) end
		local t = on and 255 or 170
		UI.text(GROUPS[i][1], x, y - 0.045, 0.75, "C", on and ar or 140, on and ag or 148, on and ab or 162, 255, 0.1)
		if id and (i == 1 or id ~= -1) then
			UI.text(WHEEL.NAMES[id], x, y - 0.014, 0.85, "C", t, t, t, 255, 0.105)
			local n = ammo(i, id)
			if n then UI.text(n, x, y + 0.02, 0.75, "C", 190, 196, 208) end
		else UI.text("-", x, y - 0.014, 0.85, "C", 110, 116, 128) end
	end
	local id, n = chosen(W.at), table.getn(W.have[W.at])
	UI.text(id and WHEEL.NAMES[id] or "Nothing", 0.5, 0.455, 1.1, "C", 255, 255, 255, 255, 0.15)
	if n > 1 then UI.text(UI.btn("circle") .. ", " .. UI.btn("l1r1") .. ": " .. math.min(W.pick[W.at] or 1, n) .. " of " .. n, 0.5, 0.5, 0.8, "C", ar, ag, ab, 255, 0.15)
	else UI.text(UI.btn("look"), 0.5, 0.5, 0.8, "C", 160, 168, 180, 255, 0.15) end
	UI.text(UI.btn("cross") .. ": take", 0.5, 0.535, 0.75, "C", 160, 168, 180, 255, 0.15)
end
