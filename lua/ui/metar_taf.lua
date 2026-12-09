-- lua/ui/metar_taf.lua
-- The METAR and TAF reports as text blocks.

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR")
    or (HOME .. "/.config/conky/gtex62-tri-hud-e")

local draw     = dofile(SUITE_DIR .. "/lua/ui/draw.lua")
local aviation = dofile(SUITE_DIR .. "/lua/suite/aviation.lua")

local M = {}

local function block(cr, theme, panels, g, spec, lines)
  local s = theme.scale
  local style = theme.metar_taf
  local x, y = g.cx + spec.x * s, g.cy + spec.y * s
  local step = draw.font_size(theme, style.font, style.size) + panels.metar_taf.line_gap * s
  for i, line in ipairs(lines) do
    draw.text_left(cr, theme, x, y + (i - 1) * step, line, style.font, style.size, style.color, style.alpha)
  end
end

function M.draw(cr, theme, panels, g)
  local panel = panels.metar_taf
  block(cr, theme, panels, g, panel.metar, aviation.metar_lines(panel.metar))
  block(cr, theme, panels, g, panel.taf, aviation.taf_lines(panel.taf))
end

return M
