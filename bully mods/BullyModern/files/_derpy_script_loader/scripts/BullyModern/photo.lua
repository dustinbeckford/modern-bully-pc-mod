-- BULLY MODERN - photo mode: a camera that flies around Jimmy, with zoom, time of day, weather and colour looks.

PHOTO = {}
local try, yes, notify = BM.try, BM.yes, BM.notify
local P
local LOOKS = {{"None"}, {"Warm", 255, 140, 40, 36}, {"Cold", 40, 110, 255, 38}, {"Neon", 255, 30, 160, 34}, {"Faded", 210, 200, 180, 46}, {"Night", 10, 14, 60, 90}, {"Old film", 130, 95, 45, 62}}
function PHOTO.on() return P ~= nil end
function PHOTO.start()
	if not BM.free() or BM.busy then notify("Not right now") return end
	closeMenu()
	if S.first_person then BM.setFirstPerson(false) end
	local x, y, z = PlayerGetPosXYZ()
	local h = PedGetHeading(gPlayer)
	-- in front of him, looking back at him
	P = {x = x - math.sin(h) * 3, y = y + math.cos(h) * 3, z = z + 1.5, yaw = h + math.pi, pitch = -0.1, fov = 70, look = 1, cx = x, cy = y, cz = z, last = GetTimer(), tips = true, wait = true}
	PlayerSetControl(0)
	try(HUDSaveVisibility)
	try(HUDClearAllElements)
end
function PHOTO.stop()
	if not P then return end
	if P.weather then try(WeatherRelease) end -- the one from the settings comes back by itself
	P = nil
	try(HUDRestoreVisibility)
	try(CameraReturnToPlayer)
	try(CameraDefaultFOV)
	PlayerSetControl(1)
end
local function stick(id) local ok, v = try(GetStickValue, id, 0) if ok and v and math.abs(v) > 0.15 then return v end return 0 end
local function held(btn, key) return yes(IsButtonPressed, btn, 0) or (key and yes(IsKeyPressed, key)) end
function PHOTO.update(now)
	if not P then return end
	if not BM.free() then PHOTO.stop() return end
	local dt = BM.clamp((now - P.last) / 1000, 0, 0.1)
	P.last = now
	local f, s, u = -stick(17), -stick(16), 0 -- the game counts left and up as positive
	if yes(IsKeyPressed, "W") then f = -1 elseif yes(IsKeyPressed, "S") then f = 1 end
	if yes(IsKeyPressed, "A") then s = -1 elseif yes(IsKeyPressed, "D") then s = 1 end
	f = -f
	if held(13, "E") then u = 1 elseif held(11, "Q") then u = -1 end
	local lx, ly = -stick(18), -stick(19)
	local okm, mx, my = try(GetMouseInput)
	if okm and mx then lx = lx + mx * 0.02 ly = ly + (my or 0) * 0.02 end
	P.yaw = P.yaw - lx * 1.8 * dt
	P.pitch = BM.clamp(P.pitch - ly * 1.5 * dt, -1.4, 1.4)
	local v = 4 * dt
	local sn, cs = math.sin(P.yaw), math.cos(P.yaw)
	local x, y, z = P.x + (-sn * f + cs * s) * v, P.y + (cs * f + sn * s) * v, P.z + u * v
	local dx, dy, dz = x - P.cx, y - P.cy, z - P.cz
	if dx * dx + dy * dy + dz * dz < 400 then P.x, P.y, P.z = x, y, z end -- up to 20 metres away
	if held(12, "X") then P.fov = math.max(20, P.fov - 35 * dt) elseif held(10, "Z") then P.fov = math.min(110, P.fov + 35 * dt) end
	local pr = BM.pressed
	if pr(1, "RIGHT") then P.look = math.mod(P.look, table.getn(LOOKS)) + 1
	elseif pr(0, "LEFT") then P.look = P.look - 1 if P.look < 1 then P.look = table.getn(LOOKS) end
	elseif pr(2, "UP") then local h, m = ClockGet() ClockSet(math.mod(h + 1, 24), m)
	elseif pr(3, "DOWN") then P.weather = math.mod((P.weather or 0) + 1, 6) try(WeatherSet, P.weather)
	elseif pr(6, "H") then P.tips = not P.tips
	elseif pr(8, "BACK", "ESCAPE") and not P.wait then PHOTO.stop() return end
	P.wait = nil
	local cp = math.cos(P.pitch)
	try(CameraSetFOV, P.fov)
	CameraSetXYZ(P.x, P.y, P.z, P.x - sn * cp * 5, P.y + cs * cp * 5, P.z + math.sin(P.pitch) * 5)
end
function PHOTO.draw()
	if not P then return end
	local l = LOOKS[P.look]
	if l[2] then DrawRectangle(0, 0, 1, 1, l[2], l[3], l[4], l[5]) end
	if not P.tips then return end
	DrawRectangle(0, 0.93, 1, 0.07, 10, 12, 18, 190)
	local pad = BM.usingPad()
	local t = "W A S D move   Mouse look   Q / E down / up   Z / X zoom   Up time   Down weather   Left / Right look   H hide this   Backspace leave"
	if pad then t = "Sticks move and look   L1 / R1 down / up   L2 / R2 zoom   D-pad: up time, down weather, left / right look   Square hide this   Circle leave" end
	UI.text(t, 0.5, 0.952, 0.8, "C", 235, 235, 235)
	UI.text("PHOTO MODE   " .. l[1] .. "   FOV " .. math.floor(P.fov), 0.5, 0.905, 0.9, "C", UI.accent())
end
