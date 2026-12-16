-- BULLY MODERN - "Unlock everything" toggle
-- Switching it on adds clothes, outfits, weapons, the colour camera and the collectible map markers, and
-- remembers exactly what it added (in the save). Switching it off takes back only those things.
-- Missions, chapters and trophies are left alone: forcing them can break a save.

pcall(LoadScript, "unlock_data.lua")
local try, notify = BM.try, BM.notify

UNLOCK = {busy = false}
local WARDROBE_LIMIT = 355 -- the game stores at most 375 items and silently drops anything after that
local UNLOCK_WEAPONS = {{303, 50}, {306, 50}, {305, 30}, {396, 30}, {307, 20}, {301, 20}, {349, 10}, {309, 20},
	{394, 10}, {312, 30}, {321, 1}, {328, 1}}
-- collectible type -> the class that normally puts it on the map
local MAP_MARKERS = {{2, "C_Geography_2"}, {3, "C_Geography_3"}, {1, "C_Geography_4"}, {0, "C_Geography_5"}}

local function completed(mission)
	local ok, done = try(IsMissionCompleated, mission)
	return ok and done
end

local function owns(name, slot)
	local ok, has = try(ClothingPlayerOwns, name, slot)
	return ok and has and true or false
end

-- these two aren't stored by the game, so they are set again every time a save loads
function UNLOCK.extras(on)
	for _, m in ipairs(MAP_MARKERS) do
		if on or not completed(m[2]) then try(CollectibleOnMapEnable, m[1], on) end
	end
	if on or not completed("C_Photography_3") then try(HUDPhotographySetColourUpgrade, on) end
end

function UNLOCK.isOn() return gSave and gSave.unlocks and true or false end

function UNLOCK.loadSave()
	UNLOCK.busy = false
	if UNLOCK.isOn() then UNLOCK.extras(true) end
end

-- every known item once: {name, slot}; special items first, since shops still sell the rest
local function allClothes()
	local special, shop, seen = {}, {}, {}
	local function add(name, slot)
		if name == "" or seen[slot .. name] then return end
		seen[slot .. name] = true
		local list = shop
		if string.sub(name, 1, 3) == "SP_" or string.sub(name, 1, 2) == "C_" then list = special end
		table.insert(list, {name, slot})
	end
	for _, o in ipairs(OUTFITS or {}) do for i = 2, 7 do add(o[i], i - 2) end end
	for s = 1, 6 do for _, n in ipairs((CLOTHES or {})[s] or {}) do add(n, s - 1) end end
	for _, c in ipairs(shop) do table.insert(special, c) end
	return special
end

local function unlockAll()
	local save = gSave
	local mem = {clothes = {}, weapons = {}}
	save.unlocks = mem
	local list, total = allClothes(), 0
	local had = {}
	for _, c in ipairs(list) do
		if owns(c[1], c[2]) then
			had[c[2] .. c[1]] = true
			total = total + 1
		end
	end
	for i, c in ipairs(list) do
		if gSave ~= save then return end -- another save was loaded meanwhile
		if not had[c[2] .. c[1]] and total < WARDROBE_LIMIT then
			try(ClothingGivePlayer, c[1], c[2], false)
			if owns(c[1], c[2]) then
				table.insert(mem.clothes, {c[1], c[2]})
				total = total + 1
			end
		end
		if math.mod(i, 12) == 0 then Wait(0) end
	end
	-- all the pieces are owned by now: this only adds the complete outfits to the wardrobe list
	for _, o in ipairs(OUTFITS or {}) do
		local ready = true
		for i = 2, 7 do if o[i] ~= "" and not owns(o[i], i - 2) then ready = false end end
		if ready then try(ClothingGivePlayerOutfit, o[1], true, false) end
	end
	Wait(0)
	for _, w in ipairs(UNLOCK_WEAPONS) do
		local ok, has = try(PlayerHasWeapon, w[1])
		if ok and not has then
			try(GiveWeaponToPlayer, w[1], false)
			if w[2] > 1 then try(GiveAmmoToPlayer, w[1], w[2], false) end
			table.insert(mem.weapons, w[1])
		end
	end
	UNLOCK.extras(true)
	notify("Unlocked: " .. table.getn(mem.clothes) .. " clothes, " .. table.getn(mem.weapons) .. " weapons")
end

local function lockAgain()
	local save = gSave
	local mem = save.unlocks or {}
	local taken = {}
	for _, c in ipairs(mem.clothes or {}) do taken[c[2] .. c[1]] = true end
	-- don't leave Jimmy wearing something he is about to lose
	local undress = false
	for slot = 0, 5 do
		local ok, id, name = try(ClothingGetPlayer, slot)
		if ok and type(name) == "string" and taken[slot .. name] then undress = true end
	end
	if undress then
		try(ClothingSetPlayerOutfit, "Uniform")
		try(ClothingBuildPlayer)
		Wait(0)
	end
	for i, c in ipairs(mem.clothes or {}) do
		if gSave ~= save then return end
		try(ClothingRemovePlayer, c[1], c[2])
		if math.mod(i, 12) == 0 then Wait(0) end
	end
	for _, w in ipairs(mem.weapons or {}) do try(PedDestroyWeapon, gPlayer, w) end
	UNLOCK.extras(false)
	save.unlocks = nil
	notify("Unlocks removed")
end

function UNLOCK.toggle()
	if UNLOCK.busy or not gSave then return end
	if BM.inMission() then
		notify("Not during missions")
		return
	end
	if IsGamePaused() then
		notify("Open the phone menu in free roam for this")
		return
	end
	UNLOCK.busy = true
	notify("Working...")
	CreateThread(function()
		if UNLOCK.isOn() then lockAgain() else unlockAll() end
		UNLOCK.busy = false
	end)
end
