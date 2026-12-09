-- tri-hud-layout.lua
-- Window geometry and monitor targeting, one entry per Conky process.
-- Positions of the panels inside the window live in panels.lua.
--
-- Sizes are screen pixels. The legacy conf said 1655x924, but it set use_xft,
-- which made Conky scale those by the font DPI. The new conf does not set
-- use_xft, so Conky makes the window 10 px larger than the frame each way.
-- The legacy window measured 2322x1302, so the frame is 2312x1292. The panel
-- coordinates are relative to the window center, so the two sizes must match.

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR")
    or (HOME .. "/.config/conky/gtex62-tri-hud-e")

local theme = dofile(SUITE_DIR .. "/theme/tri-hud-theme.lua")
local s = tonumber(theme.scale) or 1.0

local function px(v)
  return math.floor(v * s + 0.5)
end

local layout = {}

layout.main = {
  frame         = { width = px(2312), height = px(1292) },
  xinerama_head = theme.monitor_head,
  alignment     = "middle_middle",
  gap_x         = 0,
  gap_y         = 0,
}

return layout
