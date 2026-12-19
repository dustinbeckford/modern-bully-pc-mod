-- BULLY MODERN - what race.lua (races, drifting) and maker.lua (My style, My combo) need from the PC: the menu, the screen, the save.
-- The two files themselves are the same on the Vita.
EXTRA = {}
local try, notify = BM.try, BM.notify
local function kept(name) -- a small table of numbers in the save
	local d = LIFE.data()
	if type(d[name]) ~= "table" then d[name] = {} end
	return d[name]
end
local function store(name)
	return function(i) return kept(name)["n" .. i] or 0 end, function(i, v) kept(name)["n" .. i] = v end
end
-- entries as on the Vita, {label, action, value, adj = Left/Right, d = text}, made into entries for this menu
local function convert(rows)
	local items = {}
	for _, r in ipairs(rows) do
		local e = r
		local d = e.d
		if type(d) == "function" then d = d() end
		table.insert(items, {label = e[1], value = e[3], adjust = e.adj ~= nil, desc = d, run = function(way)
			if e.adj then e.adj(way or 1) elseif e[2] then e[2]() end
		end})
	end
	return items
end
local shown
local getR, setR = store("race")
RACE.start({me = function() return gPlayer end, sit = function() return BM.sit() end, places = SOCIAL.places,
	goal = function(name, x, y, z) if name then WP.set(name, x, y, z, 0) else WP.clear(true) end end,
	show = function(head, line) shown = {head = head, line = line, t = GetTimer()} end,
	toast = UI.toast, notify = notify, get = getR, set = setR, give = function(c) giveMoney(c) end, earn = function(n) LIFE.earn(n * (1 + TOGETHER.perk("race"))) end, count = LIFE.count, best = LIFE.best,
	sound = function(s) try(SoundPlay2D, s) end, on = function() return S.drift_points end, close = function() closeMenu() end,
	busy = function()
		if not BM.free() or BM.busy then notify("Not right now") return true end
		if JOBS.active() then notify("Finish the delivery first") return true end
		if AreaGetVisible() ~= 0 then notify("Only outdoors") return true end
	end})
local getM, setM = store("maker")
MAKER.start({get = getM, set = setM, notify = notify, changed = function() end,
	use = function() BM.setting("fight_style", "My style") notify("Style: My style") end,
	pick = function() BM.setting("fight_pick", "My combo") BM.setting("fight_auto", "One press") end})
function EXTRA.newSave() RACE.reset() MAKER.load() end
function EXTRA.races()
	local items = convert(RACE.rows())
	table.insert(items, BM.items.toggle("Drift points", "drift_points"))
	return items
end
function EXTRA.style() return convert(MAKER.style()) end
function EXTRA.combo()
	local items = convert(MAKER.combo(COMBAT.find(S.fight_style)))
	table.insert(items, 10, {label = "Practise it", desc = "In the warehouse, with somebody who can take it.", run = function()
		local l = TRAIN.list()
		local n = table.getn(l)
		if not l[n] or l[n][1] ~= "My combo" then notify("Choose at least one step first") return end
		TRAIN.start(n)
	end})
	return items
end
function EXTRA.update(now) RACE.update(now, gMenuOpen or PHOTO.on() or BM.busy ~= nil) end
function EXTRA.draw(now)
	if not shown or now - shown.t > 400 or now < shown.t or PHOTO.on() then return end
	local r, g, b = UI.accent()
	UI.text(shown.head, 0.5, 0.05, 1.7, "C", 255, 255, 255)
	UI.text(shown.line, 0.5, 0.1, 1, "C", r, g, b)
end
