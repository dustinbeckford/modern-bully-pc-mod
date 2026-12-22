-- BULLY MODERN - waypoints, route guidance, GPS map and objective explanations
-- loaded by main.lua (Lua 5.0: no '#' or '%' operators). Helpers come from the BM table main.lua sets up.
-- Nothing in here may Wait() except NavThread: the rest runs inside pcall, and 5.0 can't yield through it.

pcall(LoadScript, "nav_data.lua") -- made by the installer from the game's own GRIDS.DAT; optional

local try, text, notify, clamp = BM.try, BM.text, BM.notify, BM.clamp
local sqrt, floor, abs, sin, cos, atan2, pi = math.sqrt, math.floor, math.abs, math.sin, math.cos, math.atan2, math.pi

WP = {
	route = nil,       -- list of {x, y, z}
	idx = 1,           -- current route segment
	blip = nil,        -- radar blip handle for the player's own waypoint
	objs = {}, blips = {}, seq = 0, own = false,
	dots = {},
	map = {x = 270, y = -70, scale = 420},
}

-- ============================================================ areas
-- interior area id -> {name, door outside {x,y,z}, way out inside {x,y,z}, bounds {x1,x2,y1,y2,z1,z2}}
local SCHOOL = {207.6, -73.4, 8.6}
AREAS = {
	[2] = {"School", SCHOOL, {-628.6, -330, -1.5}, {-679, -579, -344, -261, -2, 16}},
	[4] = {"Chemistry lab", SCHOOL, nil, {-602, -588, 314, 329, 34, 39}, {-664.5, -300.7, 0}},
	[5] = {"Principal's office", SCHOOL, {-697, 230.5, 31.5}, {-714, -693, 197, 231, 31, 36}, {-634, -293, 5.5}},
	[6] = {"Biology lab", SCHOOL, nil, {-712, -700, 309, 327, 33, 38}, {-589.4, -313.5, 5.5}},
	[8] = {"Basement", {186.1, -46.9, 4.2}, nil, {-798, -728, -164, -40, 2, 22}, {-610.6, -307.4, 0}},
	[9] = {"Library", {187.1, -156.8, 8.2}, {-789.1, 202.9, 90.1}, {-791, -756, 179, 227, 89, 102}},
	[13] = {"Gym", {48.1, -54.2, 5.1}, {-623.3, -74.6, 59.6}, {-685, -608, -80, -40, 53, 72}},
	[14] = {"Boys' Dorm", {271.1, -122.8, 7.9}, {-502.2, 306.8, 31.5}, {-528, -477, 305, 331, 31, 45}},
	[15] = {"Classroom", SCHOOL, nil, {-566, -554, 313, 332, -3, 11}},
	[16] = {"Tattoo trailer", {322.6, -336.6, 4.1}, nil, {-659, -653, 78, 86, 0, 5}},
	[17] = {"Art room", SCHOOL, nil, {-540, -524, 374, 397, 14, 20}, {-667, -291, 11}},
	[18] = {"Auto shop", {138.9, -16.1, 6.6}, {-428.7, 365.5, 80.8}, {-430, -414, 363, 382, 80, 88}},
	[19] = {"Auditorium", SCHOOL, {-778.6, 290.5, 77.9}, {-788, -751, 284, 321, 71, 99}, {-619.3, -293.3, 0}},
	[20] = {"Chemical plant", {50, -563.8, 32.6}, {-758.9, 98.1, 30.9}, {-779, -739, 55, 100, -1, 36}},
	[23] = {"Staff room", SCHOOL, {-655.5, 230, -0.4}, {-658, -641, 220, 232, -1, 4}, {-588.4, -295.3, 0}},
	[26] = {"Yum Yum Market", {533.9, -80.2, 4.7}, {-572.2, 385.5, 0.1}, {-580, -568, 384, 397, -1, 5}},
	[27] = {"Boxing gym", {400.3, 144.5, 5.5}, {-723.6, 367.8, 294.4}, {-738, -696, 362, 396, 293, 304}},
	[29] = {"Bike shop", {481.1, -79.8, 5.4}, {-785.6, 375.7, 0}, {-791, -780, 375, 388, -1, 4}},
	[30] = {"Comic shop", {514.3, -56.1, 5.5}, {-724.6, 10.6, 1.8}, {-744, -714, 8, 49, -4, 7}},
	[32] = {"Harrington House", {103.5, -135.8, 6.9}, {-572.8, 132.8, 47.2}, {-615, -413, 21, 231, 44, 59}},
	[33] = {"Vale clothing store", {435, 183.2, 8.4}, {-707.8, 256.4, 0}, {-713, -696, 254, 273, -1, 5}},
	[34] = {"Clothing store", {543.8, -142.3, 5.9}, {-647.4, 255.6, 0.9}, {-653, -642, 253, 275, -1, 5}},
	[35] = {"Girls' Dorm", {271, -25.8, 7.9}, {-439, 322.4, -7.9}, {-464, -405, 293, 326, -9, 5}},
	[36] = {"Tenements", {583.5, -472, 4.5}, {-544.5, -50.1, 32.3}, {-565, -500, -68, -14, 29, 45}},
	[37] = {"Funhouse", {121.2, 433.7, 6.7}, {-703.4, -538, 8.3}, {-795, -685, -557, -386, 6, 33}},
	[38] = {"Asylum", {-108, -365.3, 5}, {-734.7, 420.2, 2}, {-787, -570, 419, 561, 2, 24}},
	[39] = {"Barber", {542.9, -97.3, 5.4}, {-655.4, 121.5, 3}, {-661, -651, 120, 134, 2, 8}},
	[40] = {"Observatory", {47.5, -134.2, 3}, {-696.5, 60.7, 20.3}, {-713, -681, 54, 90, 9, 44}},
	[42] = {"Go-kart track", {215.1, 465.5, 5.3}, nil, {-461, -136, 425, 611, -1, 19}},
	[43] = {"Junkyard", {548.2, -493.9, 6.6}, {-581.6, -617.9, 4.4}, {-799, -506, -782, -560, -5, 28}},
	[46] = {"Hair salon", {394.2, 208.6, 6.8}, {-766, 15.9, 3}, {-774, -760, 6, 34, -2, 9}},
	[50] = {"Prize tent", {179.8, 436.3, 6.1}, {-794.7, 45.7, 6.7}, {-799, -785, 41, 59, 4, 15}},
	[54] = {"Warehouse", {195, -342.2, 2.1}, {-675.9, -169, 0}, {-679, -569, -177, -139, -1, 15}},
	[55] = {"Freak show", {209.6, 451.5, 6}, {-477.3, -65.4, 9.1}, {-494, -433, -83, -31, 4, 19}},
	[56] = {"Barber (New Coventry)", {551.1, -304.1, 2.4}, {-665, 393.3, 2.4}, {-675, -658, 379, 398, 2, 6}},
	[57] = {"Townie hideout", {138.2, -362.9, 2.8}, {-654.6, 243.2, 15.3}, {-675, -652, 241, 284, 7, 27}},
	[59] = {"Jock hideout", {-21.9, -19.2, 2.6}, {-749.2, 345.6, 3.5}, {-760, -737, 341, 363, 2, 8}},
	[60] = {"Beach house", {243.6, 335.3, 5.1}, {-773.5, 348.5, 6.4}, {-787, -759, 343, 367, 5, 15}},
	[61] = {"Greaser hideout", {528.5, -402, 2.1}, {-692, 340.9, 3.3}, {-709, -690, 339, 360, 2, 9}},
	[62] = {"BMX park", {453.4, -312.8, 2}, {-781.8, 634.8, 29.1}, {-786, -689, 612, 663, 16, 53}},
}

-- which area a position belongs to: nil when it's an interior we don't know
local function areaOf(x, y, z)
	if x > -135 then return 0 end
	for id, a in pairs(AREAS) do
		local b = a[4]
		if x >= b[1] and x <= b[2] and y >= b[3] and y <= b[4] and z >= b[5] - 2 and z <= b[6] + 2 then return id end
	end
	return nil
end

-- where to walk to next when the waypoint is in another area; returns x, y, z, what to call it
local function nextDoor(from, to)
	if from == 0 then
		local a = AREAS[to]
		if a and a[2] then return a[2][1], a[2][2], a[2][3], a[1] end
		return nil
	end
	if from == 2 and to ~= 0 then
		local a = AREAS[to]
		if a and a[5] then return a[5][1], a[5][2], a[5][3], a[1] end
	end
	local here = AREAS[from]
	if here and here[3] then return here[3][1], here[3][2], here[3][3], "the exit" end
	return nil
end

-- ============================================================ route finding (A* over the game's path network)
NAV = {n = 0}

function NavInit()
	if not NAV_NODES or not NAV_EDGES then return false end
	NAV.n = table.getn(NAV_NODES)
	NAV.adj = {}
	for i = 1, NAV.n do NAV.adj[i] = {} end
	for _, e in ipairs(NAV_EDGES) do
		local a, b = NAV_NODES[e[1]], NAV_NODES[e[2]]
		local dx, dy, dz = a[1] - b[1], a[2] - b[2], a[3] - b[3]
		local d = sqrt(dx * dx + dy * dy + dz * dz)
		-- joins between footpath and road may cross a kerb or a hedge: use them, but prefer real paths
		local walk, drive = d, d
		if e[3] == 2 then walk, drive = d * 1.6, d * 4 elseif a[4] == 0 then drive = d * 4 end
		table.insert(NAV.adj[e[1]], {e[2], walk, drive})
		table.insert(NAV.adj[e[2]], {e[1], walk, drive})
		-- dots along each outdoor path, for drawing the map
		if e[3] == 1 and a[1] > -135 and b[1] > -135 then
			local steps = math.max(1, floor(d / 6 + 0.5))
			for s = 0, steps - 1 do
				local f = s / steps
				table.insert(WP.dots, {a[1] - dx * f, a[2] - dy * f, a[4], s})
			end
		end
	end
	-- connected parts, so we never search for a route that can't exist
	NAV.part = {}
	local part = 0
	for i = 1, NAV.n do
		if not NAV.part[i] then
			part = part + 1
			local stack = {i}
			NAV.part[i] = part
			while table.getn(stack) > 0 do
				local c = table.remove(stack)
				for _, l in ipairs(NAV.adj[c]) do
					if not NAV.part[l[1]] then
						NAV.part[l[1]] = part
						table.insert(stack, l[1])
					end
				end
			end
		end
	end
	NAV_EDGES = nil
	return true
end

local function nearestNode(x, y, z, roadOnly, part)
	local best, bd
	for i = 1, NAV.n do
		local n = NAV_NODES[i]
		if (not roadOnly or n[4] == 1) and (not part or NAV.part[i] == part) then
			local dx, dy, dz = n[1] - x, n[2] - y, (n[3] - z) * 2.5
			local d = dx * dx + dy * dy + dz * dz
			if not bd or d < bd then best, bd = i, d end
		end
	end
	return best, bd and sqrt(bd)
end

-- binary heap of {f, node}
local function heapPush(h, f, node)
	local i = h.n + 1
	h.n = i
	while i > 1 do
		local p = floor(i / 2)
		if h[p][1] <= f then break end
		h[i] = h[p]
		i = p
	end
	h[i] = {f, node}
end
local function heapPop(h)
	local top, last = h[1], h[h.n]
	h[h.n] = nil
	h.n = h.n - 1
	if h.n > 0 then
		local i = 1
		while true do
			local c = i * 2
			if c > h.n then break end
			if c < h.n and h[c + 1][1] < h[c][1] then c = c + 1 end
			if last[1] <= h[c][1] then break end
			h[i] = h[c]
			i = c
		end
		h[i] = last
	end
	return top[2]
end

-- a search is a table advanced a bit per frame, so long routes never cause a hitch
function NavBegin(sx, sy, sz, tx, ty, tz, driving)
	if NAV.n == 0 then return nil end
	local s, sd = nearestNode(sx, sy, sz, driving)
	if not s then return nil end
	local g, gd = nearestNode(tx, ty, tz, driving, NAV.part[s])
	if not g or sd > 120 or gd > 160 then return nil end
	local q = {start = s, goal = g, gs = {[s] = 0}, from = {}, closed = {}, open = {n = 0}, w = driving and 3 or 2,
		s = {sx, sy, sz}, t = {tx, ty, tz}}
	heapPush(q.open, 0, s)
	return q
end

function NavStep(q, budget)
	local goal = NAV_NODES[q.goal]
	while budget > 0 do
		if q.open.n == 0 then return true, nil end
		local c = heapPop(q.open)
		if not q.closed[c] then
			q.closed[c] = true
			budget = budget - 1
			if c == q.goal then
				local rev = {}
				while c do
					table.insert(rev, c)
					c = q.from[c]
				end
				local r = {{q.s[1], q.s[2], q.s[3]}}
				for i = table.getn(rev), 1, -1 do
					local n = NAV_NODES[rev[i]]
					table.insert(r, {n[1], n[2], n[3]})
				end
				table.insert(r, {q.t[1], q.t[2], q.t[3]})
				return true, NavTidy(r)
			end
			for _, l in ipairs(NAV.adj[c]) do
				local n = l[1]
				if not q.closed[n] then
					local g = q.gs[c] + l[q.w]
					if not q.gs[n] or g < q.gs[n] then
						q.gs[n] = g
						q.from[n] = c
						local m = NAV_NODES[n]
						local dx, dy = m[1] - goal[1], m[2] - goal[2]
						heapPush(q.open, g + sqrt(dx * dx + dy * dy), n)
					end
				end
			end
		end
	end
	return false
end

local function dist2(a, b)
	local dx, dy = a[1] - b[1], a[2] - b[2]
	return sqrt(dx * dx + dy * dy)
end

-- don't send the player back to a node they've already passed, or past the target and back
function NavTidy(r)
	if table.getn(r) >= 4 and dist2(r[1], r[3]) < dist2(r[2], r[3]) then table.remove(r, 2) end
	local n = table.getn(r)
	if n >= 4 and dist2(r[n], r[n - 2]) < dist2(r[n - 1], r[n - 2]) then table.remove(r, n - 1) end
	return r
end

-- ============================================================ waypoint
local function removeBlip()
	if WP.blip then
		local b = WP.blip
		WP.blip = nil
		WP.own = true
		try(BlipRemove, b)
		WP.own = false
	end
end

function WP.set(name, x, y, z, area)
	removeBlip()
	WP.user = {name = name, x = x, y = y, z = z, area = area or 0}
	if gSave then gSave.waypoint = WP.user end
	WP.route, WP.target, WP.failed = nil, nil, nil
	notify("Waypoint set: " .. name)
end

function WP.clear(quiet)
	removeBlip()
	local had = WP.user
	WP.user = nil
	if gSave then gSave.waypoint = nil end
	WP.route, WP.target = nil, nil
	if had and not quiet then notify("Waypoint cleared") end
end

-- called when a save is loaded: old blip handles are meaningless by then
function WP.loadSave()
	WP.blip, WP.route, WP.target = nil, nil, nil
	WP.objs, WP.blips, WP.hint = {}, {}, nil
	WP.user = nil
	local w = gSave and gSave.waypoint
	if type(w) == "table" and w.x and w.y and w.z and w.name then
		WP.user = {name = w.name, x = w.x, y = w.y, z = w.z, area = w.area or 0}
	end
end

local function updateBlip()
	if WP.user and WP.user.area == 0 then
		if not WP.blip then
			WP.own = true
			local ok, b = try(BlipAddXYZ, WP.user.x, WP.user.y, WP.user.z + 0.1, 0, 1)
			WP.own = false
			if ok and b then WP.blip = b end
		end
	else
		removeBlip()
	end
end

-- ============================================================ following the game's objectives
-- HookFunction callbacks get (arguments, results) after the game's own function has run.
local function plainText(s, params)
	local i = 0
	s = string.gsub(s, "~n~", " ")
	s = string.gsub(s, "~i~", function()
		i = i + 1
		local v = params and params[i]
		if v then return tostring(v) end
		return "the"
	end)
	s = string.gsub(s, "~[^~]*~", "")
	s = string.gsub(s, "\n", " ")
	s = string.gsub(s, "  +", " ")
	s = string.gsub(s, "^ +", "")
	return s
end

local function lookup(key)
	local ok, s = try(GetLocalizedText, key)
	if ok and type(s) == "string" and s ~= "" then return s end
	return nil
end

local function inMission()
	local ok, m = try(MissionActive)
	return ok and m and true or false
end

local function addBlip(handle, b)
	if WP.own or not handle then return end
	WP.seq = WP.seq + 1
	b.seq, b.t, b.mission = WP.seq, GetTimer(), inMission()
	WP.blips[handle] = b
end

function WP.hook()
	local function hook(name, f)
		local ok, err = pcall(HookFunction, name, function(a, r)
			local okf, e = pcall(f, a or {}, r or {})
			if not okf and not WP.hookErr then
				WP.hookErr = true
				PrintWarning("BullyModern hook " .. name .. ": " .. tostring(e))
			end
		end)
		if not ok then PrintWarning("BullyModern couldn't follow " .. name .. ": " .. tostring(err)) end
	end
	hook("MissionObjectiveAdd", function(a, r)
		if type(a[1]) ~= "string" or not r[1] then return end
		WP.seq = WP.seq + 1
		WP.objs[r[1]] = {key = a[1], raw = lookup(a[1]), seq = WP.seq, params = {}}
		WP.objNew = GetTimer()
		WP.hint = nil
	end)
	hook("MissionObjectiveUpdateParam", function(a)
		local o = a[1] and WP.objs[a[1]]
		if o and a[2] then o.params[a[2]] = a[3] end
	end)
	hook("MissionObjectiveComplete", function(a)
		if a[1] and WP.objs[a[1]] then
			WP.objs[a[1]] = nil
			WP.objNew = GetTimer()
		end
	end)
	hook("MissionObjectiveRemove", function(a) if a[1] then WP.objs[a[1]] = nil end end)
	hook("TextPrint", function(a)
		-- some missions give instructions as on-screen text instead of listed objectives
		if type(a[1]) == "string" and a[3] == 1 and inMission() then
			local s = lookup(a[1])
			if s then WP.hint = {key = a[1], raw = s, params = {}} end
		end
	end)
	hook("BlipAddXYZ", function(a, r) if a[3] then addBlip(r[1], {x = a[1], y = a[2], z = a[3]}) end end)
	hook("BlipAddPoint", function(a, r)
		if WP.own or not a[1] then return end
		local ok, x, y, z = try(GetPointList, a[1])
		if ok and z then addBlip(r[1], {x = x, y = y, z = z}) end
	end)
	hook("AddBlipForChar", function(a, r) if a[1] then addBlip(r[1], {ped = a[1]}) end end)
	hook("AddBlipForCar", function(a, r) if a[1] then addBlip(r[1], {car = a[1]}) end end)
	hook("BlipRemove", function(a)
		if WP.own or not a[1] then return end
		WP.blips[a[1]] = nil
		if a[1] == WP.blip then WP.blip = nil end
	end)
	hook("BlipRemoveFromChar", function(a)
		if not a[1] then return end
		for h, b in pairs(WP.blips) do if b.ped == a[1] then WP.blips[h] = nil end end
	end)
end

-- keeps the lists in step with missions starting and ending
local function watchMission(now)
	local m = inMission()
	if m ~= WP.mission then
		if m then
			-- a mission sets its first markers up just before it counts as running
			for _, b in pairs(WP.blips) do if now - b.t < 10000 then b.mission = true end end
		else
			for h, b in pairs(WP.blips) do if b.mission or now - b.t > 600000 then WP.blips[h] = nil end end
			WP.objs, WP.hint = {}, nil
		end
		WP.mission = m
	end
end

-- position the current mission is pointing at: its newest fixed marker, else its newest marked vehicle/person
local function missionTarget()
	if not WP.mission then return nil end
	local best, bestRank
	for h, b in pairs(WP.blips) do
		if b.mission then
			local rank = b.seq
			if b.x then rank = rank + 1000000 end
			if not bestRank or rank > bestRank then best, bestRank = b, rank end
		end
	end
	if not best then return nil end
	if best.x then return best.x, best.y, best.z end
	if best.ped then
		local ok, valid = try(PedIsValid, best.ped)
		if ok and valid then
			local okp, x, y, z = try(PedGetPosXYZ, best.ped)
			if okp and z then return x, y, z end
		end
	elseif best.car then
		local ok, valid = try(VehicleIsValid, best.car)
		if ok and valid then
			local okp, x, y, z = try(VehicleGetPosXYZ, best.car)
			if okp and z then return x, y, z end
		end
	end
	return nil
end

local function currentObjective()
	local best
	for _, o in pairs(WP.objs) do if not best or o.seq > best.seq then best = o end end
	if not best then best = WP.hint end
	if best and not best.raw then best.raw = lookup(best.key) end
	if best and best.raw then return best end
	return nil
end

local function explain(o)
	local tip = TIPS[string.upper(o.key)]
	if tip then return tip end
	local low = string.lower(o.raw)
	for _, r in ipairs(TIP_RULES) do
		if string.find(low, r[1], 1, true) then return r[2] end
	end
	return nil
end

-- outside missions: the nearest mission that can be started now (WP.free), or why there is none. Works on any save: it asks
-- the game what is open, instead of waiting for the markers the game put out before the mod was running.
local function from(area, x, y, z) -- where that is, seen from outdoors
	if area == 0 then return x, y end
	local a = AREAS[area]
	if a and a[2] then return a[2][1], a[2][2] end
end
local function freeObjective()
	WP.free = nil
	if not S.wp_free then return nil end
	local px, py, pz = PlayerGetPosXYZ()
	local here = AreaGetVisible()
	if here ~= 0 then px, py = from(here, px, py, pz) end
	local best, bd
	for _, m in ipairs(WP.missions()) do
		local x, y = from(m[2], m[3], m[4], m[5])
		if x and px then
			local d = (here == m[2] and here ~= 0) and 0 or sqrt((x - px) * (x - px) + (y - py) * (y - py))
			if not bd or d < bd then best, bd = m, d end
		end
	end
	if best then
		WP.free = best
		return "Between missions", "Next mission: " .. best[1], "Walk into its yellow marker to start it. The way there is shown; switch it off under Guidance options."
	end
	local ok, h, mi = try(ClockGet)
	local t = ok and h and h + (mi or 0) / 60 or 12
	if t >= 9 and t < 11.5 or t >= 13 and t < 15.5 then
		return "Between missions", "Class time: no mission can start now", "Go to class, or try again after class (11:30 AM and 3:30 PM)."
	end
	return "Between missions", "No mission can start right now", "Some only open at certain hours, others after the one before. Sleeping in your bed moves the clock on."
end

-- title, objective, explanation (any may be nil)
function WP.objective()
	if not WP.mission then return freeObjective() end
	local ok, title = try(MissionGetCurrentName)
	if not ok or type(title) ~= "string" then title = nil end
	if title then title = plainText(lookup(title .. "_TITLE") or title) end
	local o = currentObjective()
	if not o then return title end
	return title, plainText(o.raw, o.params), explain(o)
end

-- ============================================================ guidance
local function fmtDist(d)
	if S.wp_units == "Feet" then
		local ft = d * 3.28084
		if ft > 1000 then return string.format("%.1f mi", d / 1609.34) end
		return floor(ft / 10 + 0.5) * 10 .. " ft"
	end
	if d >= 1000 then return string.format("%.1f km", d / 1000) end
	if d > 100 then return floor(d / 10 + 0.5) * 10 .. " m" end
	return floor(d + 0.5) .. " m"
end

local function wrapAngle(a)
	while a > pi do a = a - 2 * pi end
	while a < -pi do a = a + 2 * pi end
	return a
end

-- Bully headings: forward = (-sin h, cos h), increasing to the left
local function headingTo(dx, dy) return atan2(-dx, dy) end

-- what we're guiding to right now
local function currentTarget()
	if WP.user then return WP.user end
	if S.wp_objectives and not WP.mission and WP.free then -- between missions: the next one
		local m = WP.free
		WP.ft = WP.ft or {name = "Mission", auto = true}
		WP.ft.name, WP.ft.x, WP.ft.y, WP.ft.z, WP.ft.area = m[1], m[3], m[4], m[5], m[2]
		return WP.ft
	end
	if S.wp_objectives and WP.mission then
		local x, y, z = missionTarget()
		if x then
			WP.mt = WP.mt or {name = "Objective", auto = true}
			WP.mt.x, WP.mt.y, WP.mt.z = x, y, z
			WP.mt.area = areaOf(x, y, z) or AreaGetVisible()
			return WP.mt
		end
	end
	return nil
end

-- moves along the route; returns distance left and distance from the route
local function followRoute(px, py)
	local r, n = WP.route, table.getn(WP.route)
	local bi, bd, bl, bx, by
	for i = math.max(1, WP.idx - 1), math.min(n - 1, WP.idx + 4) do
		local a, b = r[i], r[i + 1]
		local vx, vy = b[1] - a[1], b[2] - a[2]
		local len2 = vx * vx + vy * vy
		local f = 0
		if len2 > 0 then f = clamp(((px - a[1]) * vx + (py - a[2]) * vy) / len2, 0, 1) end
		local cx, cy = a[1] + vx * f, a[2] + vy * f
		local d = sqrt((px - cx) * (px - cx) + (py - cy) * (py - cy))
		if not bd or d < bd - 0.5 then bi, bd, bl, bx, by = i, d, sqrt(len2) * (1 - f), cx, cy end
	end
	if not bi then return 0, 0 end
	WP.idx, WP.cx, WP.cy = bi, bx, by
	local left = bl
	for i = bi + 1, n - 1 do left = left + dist2(r[i], r[i + 1]) end
	return left, bd
end

-- point on the route d metres ahead of the player
local function ahead(d)
	local r, n = WP.route, table.getn(WP.route)
	local x, y = WP.cx, WP.cy
	for i = WP.idx + 1, n do
		local dx, dy = r[i][1] - x, r[i][2] - y
		local len = sqrt(dx * dx + dy * dy)
		if len >= d and len > 0 then return x + dx * d / len, y + dy * d / len end
		d = d - len
		x, y = r[i][1], r[i][2]
	end
	return x, y
end

-- next real turn: "Turn left in 40 m"
local function nextTurn(left, h)
	local x1, y1 = ahead(math.min(8, left))
	local toFirst = headingTo(x1 - WP.cx, y1 - WP.cy)
	if left > 12 and abs(wrapAngle(toFirst - h)) > 2.3 then return "Turn around" end
	local r, n = WP.route, table.getn(WP.route)
	local d = 0
	local px, py = WP.cx, WP.cy
	for i = WP.idx + 1, n - 1 do
		d = d + sqrt((r[i][1] - px) * (r[i][1] - px) + (r[i][2] - py) * (r[i][2] - py))
		px, py = r[i][1], r[i][2]
		if d > 250 then break end
		if d > 3 then
			-- compare the direction just before and just after this corner
			local ax, ay = ahead(math.max(0, d - 9))
			local bx, by = ahead(d + 11)
			local turn = wrapAngle(headingTo(bx - px, by - py) - headingTo(px - ax, py - ay))
			if abs(turn) > 0.6 then
				local side = "left"
				if turn < 0 then side = "right" end
				local what = "Turn " .. side
				if abs(turn) < 0.95 then what = "Bear " .. side elseif abs(turn) > 2.1 then what = "Sharp " .. side end
				if d < 12 then return what .. " now" end
				return what .. " in " .. fmtDist(d)
			end
		end
	end
	if left < 25 then return "Arriving" end
	return "Straight ahead"
end

local function arrived(t)
	WP.clear(true)
	notify("You have arrived: " .. t.name)
	try(SoundPlay2D, "ButtonUp")
end

function WP.update(now)
	watchMission(now)
	if not WP.mission then freeObjective() else WP.free = nil end -- also with the explanations switched off
	updateBlip()
	local px, py, pz = PlayerGetPosXYZ()
	local t = currentTarget()
	WP.target, WP.line1, WP.far = t, nil, nil
	if not t then
		WP.route, WP.goal = nil, nil
		return
	end
	local area = AreaGetVisible()
	local driving = PlayerIsInAnyVehicle() and true or false
	local gx, gy, gz, via = t.x, t.y, t.z, nil
	if t.area ~= area then
		gx, gy, gz, via = nextDoor(area, t.area)
		if not gx then
			WP.route, WP.goal = nil, nil
			if area ~= 0 then WP.line1 = "Leave this building" else WP.line1 = "Go to " .. t.name end
			return
		end
	end
	local dx, dy = gx - px, gy - py
	local direct = sqrt(dx * dx + dy * dy)

	if not via and WP.user then
		local reach = 5
		if driving then reach = 10 end
		if direct < reach and abs(gz - pz) < 8 then
			arrived(t)
			return
		end
	end

	-- the goal moved, or the player did: ask for a new route (NavThread does the searching)
	local goal = WP.goal
	if not goal or goal.area ~= area or abs(goal.x - gx) + abs(goal.y - gy) > 20 or goal.driving ~= driving then
		WP.goal = {x = gx, y = gy, z = gz, area = area, driving = driving}
		WP.route, WP.want, WP.wantT = nil, true, now
	end
	local left, h = direct, PedGetHeading(gPlayer)
	local step
	if WP.route then
		local off
		left, off = followRoute(px, py)
		if off > 28 and now - (WP.wantT or 0) > 2500 then WP.want, WP.wantT = true, now end
		step = nextTurn(left, h)
	else
		local b = wrapAngle(headingTo(dx, dy) - h)
		step = "Straight ahead"
		if abs(b) > 2.3 then step = "Behind you" elseif b > 0.5 then step = "To your left" elseif b < -0.5 then step = "To your right" end
	end
	if via and left < 12 then
		if via == "the exit" then step = "Go through the exit" else step = "Go inside" end
	end
	if abs(gz - pz) > 4 and direct < 12 then
		if gz > pz then step = "Go up" else step = "Go down" end
	end
	WP.line1 = step
	WP.far = fmtDist(left)
end

-- the only part allowed to Wait()
function NavThread()
	while true do
		if WP.want and WP.goal then
			WP.want = false
			local goal = WP.goal
			local px, py, pz = PlayerGetPosXYZ()
			local ok, q = pcall(NavBegin, px, py, pz, goal.x, goal.y, goal.z, goal.driving)
			local route
			while ok and q do
				local oks, done, r = pcall(NavStep, q, 60)
				if not oks then
					PrintWarning("BullyModern route: " .. tostring(done))
					break
				end
				if done then
					route = r
					break
				end
				Wait(0)
			end
			if not ok then PrintWarning("BullyModern route: " .. tostring(q)) end
			if WP.goal == goal then
				WP.route, WP.idx = route, 1
				if route then WP.cx, WP.cy = route[1][1], route[1][2] end
			end
		end
		Wait(50)
	end
end

-- ============================================================ drawing
local function leftText(str, x, y, scale, r, g, b, a)
	SetTextFont("Arial")
	SetTextBold()
	SetTextOutline()
	SetTextAlign("L", "T")
	SetTextScale(scale)
	SetTextPosition(x, y)
	SetTextColor(r, g, b, a or 255)
	DrawText(str)
end

function WP.wrap(str, width)
	local lines, line = {}, ""
	for word in string.gfind(str, "[^ ]+") do
		if line == "" then line = word
		elseif string.len(line) + 1 + string.len(word) <= width then line = line .. " " .. word
		else
			table.insert(lines, line)
			line = word
		end
	end
	if line ~= "" then table.insert(lines, line) end
	return lines
end

local function aspect()
	local ok, a = try(GetDisplayAspectRatio)
	if ok and type(a) == "number" and a > 0.5 then return a end
	return 16 / 9
end

local function dot(x, y, size, asp, r, g, b, a)
	DrawRectangle(x - size / asp / 2, y - size / 2, size / asp, size, r, g, b, a)
end

-- draws the route as evenly spaced dots; put(x, y) maps world to screen and returns nil when off the map
local function drawRouteDots(put, spacing, size, asp, fromX, fromY, cr, cg, cb)
	if not WP.route then return end
	local r, n = WP.route, table.getn(WP.route)
	local x, y = fromX or WP.cx, fromY or WP.cy
	local carry, count = 0, 0
	for i = WP.idx + 1, n do
		local dx, dy = r[i][1] - x, r[i][2] - y
		local len = sqrt(dx * dx + dy * dy)
		local d = carry
		while d < len do
			local sx, sy = put(x + dx * d / len, y + dy * d / len)
			if sx then dot(sx, sy, size, asp, cr or 255, cg or 200, cb or 40, 255) end
			count = count + 1
			if count > 500 then return end
			d = d + spacing
		end
		carry = d - len
		x, y = r[i][1], r[i][2]
	end
end

-- the game's own town map (town_map.png, built by the installer from Stream/World.img): x -160..800, y -800..640
local LAND, ROUTE = {38, 46, 44}, {255, 92, 168} -- the map's background (same as in build_map.ps1), the route
local ART = {x0 = -160, x1 = 800, y0 = -800, y1 = 640}
local function art()
	if ART.map == nil then
		ART.map = false -- without the pictures the maps are drawn from the road network instead
		local all = true
		for _, name in ipairs({"panel", "frame", "line", "pin", "arrow"}) do
			local ok, t = try(CreateTexture, "map_" .. name .. ".png")
			if ok and t then ART[name] = t else all = false end
		end
		local ok, map = try(CreateTexture, "town_map.png")
		if all and ok and map then ART.map = map end
	end
	return ART.map
end
-- picks the part of the picture for a piece of the world, cut off at the edges; nil when nothing is left
local function artPiece(x0, y0, x1, y1)
	x0, x1 = math.max(x0, ART.x0), math.min(x1, ART.x1)
	y0, y1 = math.max(y0, ART.y0), math.min(y1, ART.y1)
	if x1 - x0 < 0.01 or y1 - y0 < 0.01 then return nil end
	local w, h = ART.x1 - ART.x0, ART.y1 - ART.y0
	SetTextureBounds(ART.map, (x0 - ART.x0) / w, (ART.y1 - y1) / h, (x1 - ART.x0) / w, (ART.y1 - y0) / h)
	return x0, y0, x1, y1
end
-- the map panel at the bottom left: half width, half height and corner radius (1 = the screen's height);
-- Jimmy stands a little below its middle, so more of the way ahead can be seen
local PW, PH, PR, PDOWN = 0.150, 0.100, 0.018, 0.034
local OUTX, OUTY = {}, {}          -- the panel's outline, seen from Jimmy
for c = 0, 3 do
	local sx, sy = (c == 0 or c == 3) and 1 or -1, c < 2 and 1 or -1
	for i = 0, 5 do
		local a = c * pi / 2 + i * pi / 10
		table.insert(OUTX, sx * (PW - PR) + cos(a) * PR)
		table.insert(OUTY, sy * (PH - PR) + sin(a) * PR + PDOWN)
	end
end
local OUTN = table.getn(OUTX)
local STRIPS = 80
local WX, WY, LX, RX = {}, {}, {}, {}   -- kept between frames
-- the town map can only be cut along its own axes, so a turned panel is filled with thin strips that all end on
-- its outline; the frame covers their steps
local function drawPanel(px, py, sh, ch, deg, k, cx, cy, asp)
	local lo, hi = 1e9, -1e9
	for i = 1, OUTN do
		local ox, oy = OUTX[i] / k, OUTY[i] / k
		local y = ox * sh + oy * ch
		WX[i], WY[i] = ox * ch - oy * sh, y
		if y < lo then lo = y end
		if y > hi then hi = y end
	end
	lo, hi = lo + 0.01, hi - 0.01
	local step = (hi - lo) / STRIPS
	for j = 0, STRIPS do LX[j], RX[j] = 1e9, -1e9 end
	for i = 1, OUTN do
		local n = i < OUTN and i + 1 or 1
		local x0, y0, x1, y1 = WX[i], WY[i], WX[n], WY[n]
		if y0 > y1 then x0, y0, x1, y1 = x1, y1, x0, y0 end
		if y1 - y0 > 1e-6 then
			local m = (x1 - x0) / (y1 - y0)
			for j = math.max(0, math.ceil((y0 - lo) / step)), math.min(STRIPS, floor((y1 - lo) / step)) do
				local x = x0 + (lo + j * step - y0) * m
				if x < LX[j] then LX[j] = x end
				if x > RX[j] then RX[j] = x end
			end
		end
	end
	for j = 0, STRIPS - 1 do
		local a, b = math.max(LX[j], LX[j + 1]), math.min(RX[j], RX[j + 1])
		if a < b then
			local x0, y0, x1, y1 = artPiece(px + a, py + lo + j * step, px + b, py + lo + (j + 1) * step)
			if x0 then
				local dx, dy = (x0 + x1) / 2 - px, (y0 + y1) / 2 - py
				DrawTexture2(ART.map, cx + (dx * ch + dy * sh) * k / asp, cy - (dy * ch - dx * sh) * k,
					(x1 - x0) * k / asp, (y1 - y0) * k * 1.06, deg, 255, 255, 255, 255)
			end
		end
	end
end

-- a piece of the route, cut off at the panel's edge; offsets from Jimmy, up is positive
local EDGE = 0.009
local function drawStretch(x0, y0, x1, y1, cx, cy, asp, size, r, g, b)
	local dx, dy, t0, t1 = x1 - x0, y1 - y0, 0, 1
	local function cut(p, q)
		if abs(p) < 1e-9 then return q >= 0 end
		local t = q / p
		if p < 0 then if t > t0 then t0 = t end elseif t < t1 then t1 = t end
		return t0 < t1
	end
	if not (cut(-dx, x0 + PW - EDGE) and cut(dx, PW - EDGE - x0)
		and cut(-dy, y0 - PDOWN + PH - EDGE) and cut(dy, PH - EDGE + PDOWN - y0)) then return end
	x0, y0, x1, y1 = x0 + dx * t0, y0 + dy * t0, x0 + dx * t1, y0 + dy * t1
	dx, dy = x1 - x0, y1 - y0
	DrawTexture2(ART.line, cx + (x0 + x1) / 2 / asp, cy - (y0 + y1) / 2, (sqrt(dx * dx + dy * dy) + size * 0.7) / asp, size,
		-atan2(dy, dx) * 180 / pi, r, g, b, 255)
end

-- the map: Jimmy always looks up, the route runs ahead of him
local function drawMinimap()
	local px, py = PlayerGetPosXYZ()
	local range = PlayerIsInAnyVehicle() and 120 or 80 -- metres from Jimmy to the panel's side
	local asp, k = aspect(), PW / range
	local mx, my = 0.022 + PW / asp, 0.925 - PH         -- the middle of the panel
	local cx, cy = mx, my + PDOWN                       -- Jimmy
	local h = PedGetHeading(gPlayer)
	local sh, ch = sin(h), cos(h)
	local pic = art()
	if pic then
		DrawTexture2(ART.panel, mx, my, 2 * PW / asp, 2 * PH, 0, LAND[1], LAND[2], LAND[3], 255)
		drawPanel(px, py, sh, ch, h * 180 / pi, k, cx, cy, asp)
	else
		DrawRectangle(mx - PW / asp, my - PH, 2 * PW / asp, 2 * PH, 18, 22, 28, 200)
	end
	local function turned(x, y)
		local dx, dy = x - px, y - py
		return (dx * ch + dy * sh) * k, (-dx * sh + dy * ch) * k
	end
	local function put(x, y)
		local ox, oy = turned(x, y)
		if abs(ox) > PW - EDGE or abs(oy - PDOWN) > PH - EDGE then return nil end
		return cx + ox / asp, cy - oy
	end
	if not pic then -- no picture: the streets as dots
		for _, d in ipairs(WP.dots) do
			if d[3] == 1 and abs(d[1] - px) < range * 1.4 and abs(d[2] - py) < range * 1.4 then
				local sx, sy = put(d[1], d[2])
				if sx then dot(sx, sy, 0.006, asp, 150, 158, 168, 200) end
			end
		end
		drawRouteDots(put, 4, 0.0075, asp, nil, nil, ROUTE[1], ROUTE[2], ROUTE[3])
	elseif WP.route and WP.goal then
		local r, n = WP.route, table.getn(WP.route)
		for pass = 1, 2 do -- a dark edge first, so that the line stands out from the streets
			local x0, y0 = turned(WP.cx, WP.cy)
			for i = WP.idx + 1, math.min(n, WP.idx + 90) do
				local x1, y1 = turned(r[i][1], r[i][2])
				if pass == 1 then drawStretch(x0, y0, x1, y1, cx, cy, asp, 0.0105, 24, 18, 28)
				else drawStretch(x0, y0, x1, y1, cx, cy, asp, 0.0065, ROUTE[1], ROUTE[2], ROUTE[3]) end
				x0, y0 = x1, y1
			end
		end
	end
	if pic then DrawTexture2(ART.frame, mx, my, 2 * PW / asp, 2 * PH, 0, 255, 255, 255, 255) end
	if WP.target and WP.goal then
		local ox, oy = turned(WP.goal.x, WP.goal.y)
		local far = 1 -- too far away: kept on the edge, in the right direction
		local side, top, low = PW - 0.013, PH - 0.013 + PDOWN, PH - 0.013 - PDOWN
		if abs(ox) > side then far = side / abs(ox) end
		if oy * far > top then far = top / oy elseif -oy * far > low then far = low / -oy end
		local sx, sy = cx + ox * far / asp, cy - oy * far
		if pic then DrawTexture2(ART.pin, sx, sy, 0.022 / asp, 0.022, 0, ROUTE[1], ROUTE[2], ROUTE[3], 255)
		else dot(sx, sy, 0.014, asp, ROUTE[1], ROUTE[2], ROUTE[3], 255) end
	end
	if pic then DrawTexture2(ART.arrow, cx, cy, 0.026 / asp, 0.026, 0, 255, 255, 255, 255)
	else
		dot(cx, cy, 0.012, asp, 255, 255, 255, 255)
		dot(cx, cy - 0.009, 0.006, asp, 255, 255, 255, 255)
	end
end

-- one line under the map: the next step, and how far it still is
local function drawDirections()
	if not WP.line1 then return end
	local str = WP.line1
	if WP.far then str = str .. "   " .. WP.far end
	leftText(str, 0.024, 0.933, 0.75, 255, 255, 255, 240)
end

local function drawObjective(now)
	if S.wp_explain == "Off" then return end
	local title, obj, tip = WP.objective()
	if not obj then return end
	local age = now - (WP.objNew or 0)
	if obj ~= WP.lastObj then
		WP.lastObj = obj
		WP.objNew = now
		age = 0
	end
	local full = S.wp_explain == "Always" or age < 16000
	if not WP.mission and not full then return end -- between missions only for a while, when it changes
	local x, y = 0.02, 0.15
	local lines = WP.wrap(obj, 40)
	local tips = {}
	if full and tip then tips = WP.wrap(tip, 46) end
	local hgt = 0.018 + table.getn(lines) * 0.027 + table.getn(tips) * 0.023
	if title and full then hgt = hgt + 0.024 end
	if table.getn(tips) > 0 then hgt = hgt + 0.006 end
	DrawRectangle(x - 0.008, y - 0.008, 0.275, hgt, 10, 12, 18, 165)
	DrawRectangle(x - 0.008, y - 0.008, 0.003, hgt, 255, 200, 40, 255)
	if title and full then
		leftText(title, x, y, 0.7, 140, 190, 255)
		y = y + 0.024
	end
	for _, l in ipairs(lines) do
		leftText(l, x, y, 0.85, 255, 255, 255)
		y = y + 0.027
	end
	y = y + 0.006
	for _, l in ipairs(tips) do
		leftText(l, x, y, 0.7, 225, 215, 170)
		y = y + 0.023
	end
end

function WP.draw(now)
	if gMenuOpen and not PHONE.up() or AreaIsLoading() or IsGamePaused() then return end
	local ok, cut = try(GetCutsceneRunning)
	if ok and cut and cut ~= 0 then return end
	local okm, mg = try(MinigameIsActive)
	if okm and mg then return end
	drawObjective(now)
	if WP.target and S.wp_hud then drawDirections() end
	-- the game has a small map of its own, so this one only comes up when there is somewhere to go (or in its place, with the modern HUD)
	if S.wp_minimap ~= "Off" and (S.hud_style ~= "Hidden" or BM.yes(MissionActive)) and (WP.target or S.wp_minimap == "Always" or HUD.modern()) and AreaGetVisible() == 0 then drawMinimap() end
end

-- ============================================================ full map
local MAP = {x = 0.08, y = 0.09, w = 0.84, h = 0.80}

local function eachLandmark(f)
	for _, g in ipairs(LANDMARKS) do
		for _, l in ipairs(g.list) do f(l, g) end
	end
end

local function drawMap()
	local m, asp = WP.map, aspect()
	local k = MAP.h / m.scale
	local mx, my = MAP.x + MAP.w / 2, MAP.y + MAP.h / 2
	local pic = art()
	if pic then
		DrawRectangle(MAP.x, MAP.y, MAP.w, MAP.h, LAND[1], LAND[2], LAND[3], 255)
		local hw, hh = MAP.w / 2 * asp / k, MAP.h / 2 / k
		local x0, y0, x1, y1 = artPiece(m.x - hw, m.y - hh, m.x + hw, m.y + hh)
		if x0 then
			DrawTexture(pic, mx + (x0 - m.x) * k / asp, my - (y1 - m.y) * k, (x1 - x0) * k / asp, (y1 - y0) * k, 255, 255, 255, 255)
		end
	else
		DrawRectangle(MAP.x, MAP.y, MAP.w, MAP.h, 14, 18, 26, 240)
	end
	local function put(x, y)
		local sx, sy = mx + (x - m.x) * k / asp, my - (y - m.y) * k
		if sx < MAP.x + 0.004 or sx > MAP.x + MAP.w - 0.004 or sy < MAP.y + 0.006 or sy > MAP.y + MAP.h - 0.006 then return nil end
		return sx, sy
	end
	-- zoomed out, draw every 2nd or 3rd road dot and leave the footpaths out
	local skip = 1
	if m.scale > 700 then skip = 3 elseif m.scale > 420 then skip = 2 end
	for _, d in ipairs(pic and {} or WP.dots) do
		if (d[3] == 1 or m.scale <= 420) and (skip == 1 or math.mod(d[4], skip) == 0) then
			local sx, sy = put(d[1], d[2])
			if sx then
				if d[3] == 1 then dot(sx, sy, 0.0065, asp, 130, 142, 165, 255) else dot(sx, sy, 0.0035, asp, 80, 90, 108, 255) end
			end
		end
	end
	if AreaGetVisible() == 0 then
		if pic then drawRouteDots(put, m.scale / 130, 0.011, asp, nil, nil, 60, 20, 16) end
		drawRouteDots(put, m.scale / 130, 0.007, asp, nil, nil, ROUTE[1], ROUTE[2], ROUTE[3])
	end

	-- landmarks; the one nearest the cursor gets its name and is what Select picks
	local near, nd
	eachLandmark(function(l)
		local sx, sy = put(l[2], l[3])
		if sx then
			dot(sx, sy, 0.014, asp, 20, 24, 32, 255)
			dot(sx, sy, 0.010, asp, 90, 190, 255, 255)
			local dx, dy = (l[2] - m.x) * k, (l[3] - m.y) * k
			local d = sqrt(dx * dx + dy * dy)
			if d < 0.03 and (not nd or d < nd) then near, nd = l, d end
			if m.scale <= 260 then text(l[1], sx, sy + 0.009, 0.5, 200, 215, 235, 220) end
		end
	end)
	m.hover = near
	if WP.user and WP.user.area == 0 then
		local sx, sy = put(WP.user.x, WP.user.y)
		if sx then
			dot(sx, sy, 0.022, asp, 20, 20, 20, 255)
			dot(sx, sy, 0.016, asp, ROUTE[1], ROUTE[2], ROUTE[3], 255)
		end
	end
	if AreaGetVisible() == 0 then
		local px, py = PlayerGetPosXYZ()
		local h = PedGetHeading(gPlayer)
		local sx, sy = put(px, py)
		if sx then
			dot(sx, sy, 0.016, asp, 255, 255, 255, 255)
			for i = 1, 3 do dot(sx - sin(h) * i * 0.008 / asp, sy - cos(h) * i * 0.008, 0.008 - i * 0.0015, asp, 255, 255, 255, 255) end
		end
	end
	-- cursor
	DrawRectangle(mx - 0.018 / asp, my - 0.001, 0.036 / asp, 0.002, 255, 220, 90, 255)
	DrawRectangle(mx - 0.001 / asp, my - 0.018, 0.002 / asp, 0.036, 255, 220, 90, 255)
	if near then text(near[1], mx, my - 0.050, 0.95, 255, 220, 90) end

	DrawRectangle(MAP.x, MAP.y - 0.045, MAP.w, 0.045, 12, 15, 22, 240)
	local ar, ag, ab = UI.accent()
	DrawRectangle(MAP.x, MAP.y - 0.003, MAP.w, 0.003, ar, ag, ab, 255)
	UI.text("MAP", MAP.x + 0.014, MAP.y - 0.038, 1.1, "L", ar, ag, ab)
	DrawRectangle(MAP.x, MAP.y + MAP.h, MAP.w, 0.040, 12, 14, 20, 240)
	local hint = "Arrows move   PgUp/PgDn zoom   Enter set waypoint   Delete clear   Backspace back"
	if BM.usingPad() then
		local sel, back, sq = "Cross", "Circle", "Square"
		if S.button_icons == "Xbox" then sel, back, sq = "A", "B", "X" end
		if S.pad_swap_confirm then sel, back = back, sel end
		hint = "Left stick / D-pad move   L1/R1 zoom   " .. sel .. " set waypoint   " .. sq .. " clear   " .. back .. " back"
	end
	text(hint, 0.5, MAP.y + MAP.h + 0.011, 0.65, 200, 200, 200)
end

-- input + drawing for the map page; called by the menu while it is open
function WP.mapPage()
	local m, now = WP.map, GetTimer()
	local dt = clamp((now - (m.t or now)) / 1000, 0, 0.1)
	m.t = now
	local mx, my = 0, 0
	local ok, sx = try(GetStickValue, 16, 0)
	local ok2, sy = try(GetStickValue, 17, 0)
	if ok and sx and abs(sx) > 0.2 then mx = -sx end -- the game counts left as positive
	if ok2 and sy and abs(sy) > 0.2 then my = sy end
	if IsButtonPressed(0, 0) or IsKeyPressed("LEFT") then mx = -1 end
	if IsButtonPressed(1, 0) or IsKeyPressed("RIGHT") then mx = 1 end
	if IsButtonPressed(2, 0) or IsKeyPressed("UP") then my = 1 end
	if IsButtonPressed(3, 0) or IsKeyPressed("DOWN") then my = -1 end
	m.x = clamp(m.x + mx * m.scale * 0.65 * dt, -135, 680)
	m.y = clamp(m.y + my * m.scale * 0.65 * dt, -590, 590)
	if IsButtonPressed(11, 0) or IsKeyPressed("PRIOR") then m.scale = clamp(m.scale * (1 + 1.3 * dt), 120, 1250) end
	if IsButtonPressed(13, 0) or IsKeyPressed("NEXT") then m.scale = clamp(m.scale / (1 + 1.3 * dt), 120, 1250) end

	local sel, back = 7, 8
	if S.pad_swap_confirm then sel, back = 8, 7 end
	if BM.pressed(sel, "RETURN") then
		local l = m.hover
		if l then
			WP.set(l[1], l[2], l[3], l[4], 0)
		elseif NAV.n > 0 then
			-- nothing named here: use the closest path or road, so the spot can be reached
			local best, bd
			for i = 1, NAV.n do
				local n = NAV_NODES[i]
				if n[1] > -135 then
					local d = (n[1] - m.x) * (n[1] - m.x) + (n[2] - m.y) * (n[2] - m.y)
					if not bd or d < bd then best, bd = n, d end
				end
			end
			if best then WP.set("Map marker", best[1], best[2], best[3], 0) end
		end
		try(SoundPlay2D, "ButtonUp")
	elseif BM.pressed(6, "DELETE") then
		WP.clear()
	elseif BM.pressed(back, "BACK", "ESCAPE") then
		BM.back()
		return
	end
	drawMap()
end

function WP.openMap()
	local m = WP.map
	if AreaGetVisible() == 0 then m.x, m.y = PlayerGetPosXYZ() else m.x, m.y = 207, -73 end
	m.t = nil
	BM.push("map")
end

-- ============================================================ lists for the menu
-- missions the game says can be started now: {title, area, x, y, z}
function WP.missions()
	local now = GetTimer()
	if WP.mList and now - WP.mListT < 3000 then return WP.mList end
	local list, seen = {}, {}
	for _, m in ipairs(MISSION_STARTS) do
		local ok, can = try(IsMissionAvailable, m[1])
		if ok and can and not seen[m[1]] then
			seen[m[1]] = true
			local title = lookup(m[1] .. "_TITLE")
			if title then table.insert(list, {plainText(title), m[2], m[3], m[4], m[5]}) end
		end
	end
	WP.mList, WP.mListT = list, now
	return list
end
