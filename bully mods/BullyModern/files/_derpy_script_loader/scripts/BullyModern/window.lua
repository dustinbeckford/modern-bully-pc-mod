-- BULLY MODERN: display mode handler
-- runs as pre_init + init script (so it applies from the title screen) and is loaded by main.lua.
-- mode comes from config.txt "display_mode" (written by the launcher): fullscreen / windowed / borderless.
-- main.lua can override it for the current session through gWin.override + ForceWindowUpdate().

gWin = GetPersistentDataTable()
local cfg = GetScriptConfig()

function BM_GetDisplayMode()
	local mode = gWin.override or GetConfigValue(cfg, "display_mode") or "fullscreen"
	return string.lower(mode)
end

RegisterLocalEventHandler("WindowGoingFullscreen", function()
	if BM_GetDisplayMode() ~= "fullscreen" then
		return true -- stay windowed / borderless
	end
end)

RegisterLocalEventHandler("WindowUpdating", function(window)
	local mode = BM_GetDisplayMode()
	if mode == "fullscreen" then
		return -- leave the game's own fullscreen behaviour alone
	end
	local iw, ih = GetInternalResolution()
	local sw, sh = GetScreenResolution()
	if mode == "windowed" then
		window.width = iw
		window.height = ih
		window.x = (sw - iw) / 2
		window.y = (sh - ih) / 2
		window.style = {WS_OVERLAPPED = true, WS_CAPTION = true, WS_SYSMENU = true, WS_THICKFRAME = true}
	else -- borderless
		window.x, window.y = 0, 0
		window.width, window.height = sw, sh
		window.style = {}
	end
	return true
end)
