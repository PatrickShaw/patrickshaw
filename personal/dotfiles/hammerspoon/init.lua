hs.autoLaunch(true)

-- Win+D but minimising rather than macOS's Show Desktop, which just shoves
-- windows off to the edges. If nothing's left on screen we're already "on the
-- desktop", so bring EVERY minimised window back - including ones minimised by hand
local function standardWindows(windows)
  return hs.fnutils.filter(windows, function(window) return window:isStandard() end)
end

hs.hotkey.bind({ "cmd" }, "d", function()
  local onScreen = standardWindows(hs.window.visibleWindows())
  if #onScreen > 0 then
    hs.fnutils.each(onScreen, function(window) window:minimize() end)
  else
    hs.fnutils.each(standardWindows(hs.window.minimizedWindows()), function(window) window:unminimize() end)
  end
end)
