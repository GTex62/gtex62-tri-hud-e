-- lua/ui/biome.lua
-- The Biome Array: five solar columns and two pairs of pollen meters.

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR")
    or (HOME .. "/.config/conky/gtex62-tri-hud-e")

local meter = dofile(SUITE_DIR .. "/lua/ui/meter.lua")
local biome = dofile(SUITE_DIR .. "/lua/suite/biome.lua")

local M = {}

local function figure(v) return string.format("%03.0f", v) end

function M.draw(cr, theme, panels, g)
  local s = theme.scale
  local style, panel = theme.biome, panels.biome
  local conn = g.bottom.conn
  local x = conn.right_x + conn.w + panel.left_gap * s
  local y = conn.y + (conn.h - meter.height(theme, panels)) / 2 + panel.y_offset * s
  local spacing = panel.spacing * s

  meter.columns(cr, theme, panels, x, y, {
    title    = style.solar.title,
    ramp     = style.solar.ramp,
    captions = style.solar.captions,
    levels   = biome.solar(),
    line     = { color = theme.meter.color, alpha = 1.0 },
  })
  x = x + meter.columns_width(theme, panels) + spacing

  local today = biome.pollen(style.pollen.files)
  for i, group in ipairs(style.pollen.pairs) do
    local sides = {}
    for side, r in ipairs(group) do
      sides[side] = { caption = r.caption, value = today[r.key], max = 100, format = figure }
    end
    meter.pair(cr, theme, panels, x, y, {
      title = group.title,
      ramp  = style.pollen.ramp,
      range = panel.ranges[i],
      sides = sides,
    })
    x = x + meter.pair_width(theme, panels) + spacing
  end
end

return M
