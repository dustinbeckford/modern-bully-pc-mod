-- BULLY MODERN - Jimmy's own vehicles. A vehicle he registers stays where he leaves it: it is put back there when he
-- comes near, with its paint and its tuning, also after the game was saved and loaded again.

GARAGE = {}
local try, yes, notify = BM.try, BM.yes, BM.notify
local NEAR, FAR = 65, 110 -- metres: put out / cleared away
local live = {} -- vehicle handle by entry of LIFE.data().cars
local G = {t = 0}

-- model, name, price in dollars (nil: cannot be bought)
GARAGE.MODELS = {
	{272, "BMX racer", 60}, {273, "Retro bike", 25}, {274, "Old BMX", 15}, {277, "Bike", 20}, {278, "Custom bike", 70}, {279, "Banana bike", 30},
	{280, "Mountain bike", 45}, {281, "Old lady's bike", 15}, {282, "Racing bike", 80}, {283, "Aqua bike", 90}, {276, "Scooter", 150},
	{289, "Go-kart", 200}, {284, "Lawn mower", 120}, {286, "Taxi", 400}, {296, "Domestic sedan", 350}, {292, "Foreign sedan", 450},
	{293, "Green sedan", 350}, {294, "Station wagon", 300}, {297, "Pickup truck", 500}, {291, "Delivery truck", 450}, {290, "Limo", 1200},
	{275, "Police bike"}, {288, "Bulldozer"}, {295, "Police SUV"},
}
local function model(id) for _, m in ipairs(GARAGE.MODELS) do if m[1] == id then return m end end end
local TUNES = {"t_top", "t_acc", "t_grip", "t_brake", "t_steer"}

function GARAGE.list() return LIFE.data().cars end
function GARAGE.space() return LIFE.data().space end
local function fee(cents) return math.floor(cents * (1 - 0.5 * LIFE.perk("wheels")) * (1 - TOGETHER.perk("cars"))) end
GARAGE.fee = fee
local function pay(cents)
	if cents <= 0 then return true end
	if (PlayerGetMoney() or 0) < cents then notify("That costs $" .. cents / 100) return false end
	try(PlayerAddMoney, -cents, false)
	try(SoundPlay2D, "BuyItem")
	return true
end
GARAGE.pay = pay

local function sitting()
	if not yes(PlayerIsInAnyVehicle) then return nil end
	local ok, v = try(VehicleFromDriver, gPlayer)
	if ok and v and v ~= -1 then return v end
end
function GARAGE.current() -- the entry of the vehicle he sits in
	local v = sitting()
	if v then for c, h in pairs(live) do if h == v then return c, v end end end
	return nil, v
end
local function remember(c, v)
	local ok, x, y, z = try(VehicleGetPosXYZ, v)
	if not ok or not x or AreaGetVisible() ~= 0 then return end
	c.x, c.y, c.z, c.h = x, y, z, math.deg(PedGetHeading(gPlayer))
end
local function tuneOf(c) c.tune = {} for i, k in ipairs(TUNES) do c.tune[i] = S[k] end end

function GARAGE.register()
	local known, v = GARAGE.current()
	if not v then notify("Get in a vehicle first") return end
	if known then notify("The " .. known.name .. " is yours already") return end
	local cars = GARAGE.list()
	if table.getn(cars) >= GARAGE.space() then notify("No space left: sell one or rent another") return end
	if yes(MissionActive) then notify("Not during missions") return end
	local ok, id = try(VehicleGetModelId, v)
	local m = ok and model(id)
	if not m then notify("This one can't be registered") return end
	if not pay(fee(2000)) then return end
	local c = {model = id, name = m[2], color = G.paint and G.paint.veh == v and G.paint.color or nil}
	remember(c, v)
	if not c.x then c.x, c.y, c.z = PlayerGetPosXYZ() c.h = 0 end
	tuneOf(c)
	table.insert(cars, c)
	live[c] = v
	G.car, G.old = c, G.old or {S.t_top, S.t_acc, S.t_grip, S.t_brake, S.t_steer}
	try(VehicleSetOwner, v, gPlayer)
	LIFE.earn(50)
	UI.toast(c.name .. " is yours", "It stays wherever you leave it", "gold")
end
function GARAGE.painted(v, color) -- called when a vehicle is painted
	G.paint = {veh = v, color = color}
	for c, h in pairs(live) do if h == v then c.color = color end end
end

local function make(c, x, y, z, h)
	try(VehicleRequestModel, c.model)
	local ok, v = try(VehicleCreateXYZ, c.model, x, y, z)
	if not ok or not v or v == -1 then return nil end
	try(VehicleFaceHeading, v, math.mod((h or 0) + 720, 360))
	if c.color then try(VehicleSetColor, v, c.color, c.color) end
	try(VehicleSetOwner, v, gPlayer)
	return v
end
local function putAway(c)
	local v = live[c]
	live[c] = nil
	if v and yes(VehicleIsValid, v) and not yes(PlayerIsInVehicle, v) then try(VehicleDelete, v) end
end

-- brings a vehicle to him, on the road or path beside him
function GARAGE.bring(c, free)
	if not BM.free() or AreaGetVisible() ~= 0 then notify("Only outdoors, when nothing else is going on") return end
	if GARAGE.current() == c then notify("You're sitting in it") return end
	if yes(PlayerIsInAnyVehicle) then notify("Get out first") return end
	if not free and not pay(fee(500)) then return end
	CreateThread(function()
		putAway(c)
		Wait(50)
		local x, y, z = PlayerGetPosXYZ()
		local h = PedGetHeading(gPlayer)
		local cx, cy = x - math.sin(h) * 4, y + math.cos(h) * 4
		c.x, c.y, c.z, c.h = cx, cy, z, math.deg(h) + 90
		for i = 1, 40 do
			local v = make(c, cx, cy, z + 0.4, c.h)
			if v then
				live[c] = v
				notify(c.name .. " is here")
				return
			end
			Wait(100)
		end
		notify("It couldn't be brought here. It waits at this spot.")
	end)
end
function GARAGE.buy(m)
	local cars = GARAGE.list()
	if table.getn(cars) >= GARAGE.space() then notify("No space left: sell one or rent another") return end
	if not BM.free() or AreaGetVisible() ~= 0 or yes(PlayerIsInAnyVehicle) then notify("Only outdoors and on foot") return end
	if not pay(m[3] * 100) then return end
	local x, y, z = PlayerGetPosXYZ()
	local c = {model = m[1], name = m[2], x = x, y = y, z = z, h = 0, tune = {1, 1, 1, 1, 1}}
	table.insert(cars, c)
	LIFE.earn(40)
	closeMenu()
	GARAGE.bring(c, true)
end
function GARAGE.worth(c) local m = model(c.model) return math.floor((m and m[3] or 100) * 40) end
function GARAGE.sell(c)
	if GARAGE.current() == c then notify("Get out first") return end
	for i, e in ipairs(GARAGE.list()) do
		if e == c then
			putAway(c)
			table.remove(GARAGE.list(), i)
			giveMoney(GARAGE.worth(c))
			try(SoundPlay2D, "BuyItem")
			notify("Sold the " .. c.name .. " for $" .. GARAGE.worth(c) / 100)
			return true
		end
	end
end
function GARAGE.rent()
	local d = LIFE.data()
	if d.space >= 12 then notify("Twelve is the most there is") return end
	if pay(10000) then
		d.space = d.space + 2
		UI.toast("Two more parking spaces", "You can own " .. d.space .. " vehicles", "gold")
	end
end

-- ============================================================ every frame
function GARAGE.reset() live, G = {}, {t = 0} end
function GARAGE.owns(k) -- is this setting the tuning of the vehicle of his he sits in?
	if not G.car then return false end
	for _, t in ipairs(TUNES) do if t == k then return true end end
	return false
end
local function useTuning(c, v)
	if c == G.car then
		if c then tuneOf(c) end -- changes in the menu belong to this car
		return
	end
	if c and not G.car then G.old = {} for i, k in ipairs(TUNES) do G.old[i] = S[k] end end
	local t = c and (c.tune or {1, 1, 1, 1, 1}) or G.old
	if t then for i, k in ipairs(TUNES) do BM.store(k, t[i] or 1) end end
	if not c then G.old = nil end
	G.car = c
end
function GARAGE.update(now)
	local c, v = GARAGE.current()
	useTuning(c, v)
	if now < G.t and G.t - now < 2000 then return end
	G.t = now + 400
	if c then remember(c, v) end
	if AreaGetVisible() ~= 0 or AreaIsLoading() then return end
	local x, y = PlayerGetPosXYZ()
	for _, e in ipairs(GARAGE.list()) do
		local h = live[e]
		if h and not yes(VehicleIsValid, h) then live[e], h = nil, nil end
		local d = (e.x - x) * (e.x - x) + (e.y - y) * (e.y - y)
		if h then
			if e ~= c and d > FAR * FAR then putAway(e) end
		elseif d < NEAR * NEAR and d > 9 and not yes(MissionActive) then
			-- nobody else's vehicle on the spot
			local ok, there = try(VehicleFindInAreaXYZ, e.x, e.y, e.z, 2.5)
			if not (ok and type(there) == "table" and table.getn(there) > 0) then live[e] = make(e, e.x, e.y, e.z + 0.2, e.h) end
			return -- one at a time
		end
	end
end
