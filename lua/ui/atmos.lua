---@diagnostic disable: undefined-global
-- lua/ui/atmos.lua
-- The Atmos Array: two pairs and five columns of air pollutant meters, and the
-- air quality index square on the rail above them.

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR")
    or (HOME .. "/.config/conky/gtex62-tri-hud-e")

local draw  = dofile(SUITE_DIR .. "/lua/ui/draw.lua")
local meter = dofile(SUITE_DIR .. "/lua/ui/meter.lua")
local air   = dofile(SUITE_DIR .. "/lua/suite/air.lua")

local M = {}

local function figure(v)
  if v >= 1000 then return string.format("%.1f", v / 1000) end
  return string.format("%03.0f", v)
end

-- A square over each reading that has a value, colored by where it came from.
local function sources(cr, theme, panels, data, readings, at)
  local s = theme.scale
  local look, size = theme.atmos.source, panels.atmos.source.size * s
  local y = at.y + panels.atmos.source.y * s
  for i, spec in ipairs(readings) do
    if data.values[spec.key] then
      draw.set_color(cr, data.airnow[spec.key] and look.airnow or look.model, look.alpha)
      cairo_rectangle(cr, at.x[i] - size / 2, y - size / 2, size, size)
      cairo_fill(cr)
    end
  end
end

local function draw_pair(cr, theme, panels, x, y, data, group)
  local panel = panels.atmos
  local spec = { title = group.title, ramp = theme.atmos.ramp, envelope = {}, sides = {} }
  for i, r in ipairs(group) do
    spec.envelope[i] = { x = panel.envelope.pair[i], fraction = r.good / r.max }
    spec.sides[i] = { caption = r.caption, value = data.values[r.key], max = r.max, format = figure }
  end
  sources(cr, theme, panels, data, group, meter.pair(cr, theme, panels, x, y, spec))
end

local function draw_gases(cr, theme, panels, x, y, data)
  local group = theme.atmos.gases
  local fractions, captions, levels = {}, {}, {}
  for i, r in ipairs(group) do
    fractions[i] = r.good / r.max
    captions[i] = r.caption
    levels[i] = data.values[r.key] and data.values[r.key] / r.max
  end
  local at = meter.columns(cr, theme, panels, x, y, {
    title    = group.title,
    ramp     = theme.atmos.ramp,
    captions = captions,
    levels   = levels,
    line     = { color = theme.meter.color, alpha = 1.0 },
    envelope = { x = panels.atmos.envelope.column, fractions = fractions },
  })
  sources(cr, theme, panels, data, group, at)
end

function M.draw(cr, theme, panels, g)
  local s = theme.scale
  local panel = panels.atmos
  local data = air.read()
  local conn, rail = g.bottom.conn, g.bottom.top

  if data.aqi then
    local size = panel.aqi.size * s
    draw.set_color(cr, theme.atmos.aqi.colors[data.aqi], theme.atmos.aqi.alpha)
    cairo_rectangle(cr, rail.x + panel.aqi.x * s, rail.y + (rail.h - size) / 2, size, size)
    cairo_fill(cr)
  end

  local pair_w, spacing = meter.pair_width(theme, panels), panel.spacing * s
  local x = conn.left_x - panel.left_gap * s - pair_w
  local y = conn.y + (conn.h - meter.height(theme, panels)) / 2 + panel.y_offset * s

  for _, group in ipairs(theme.atmos.pairs) do
    draw_pair(cr, theme, panels, x, y, data, group)
    x = x + pair_w + spacing
  end
  draw_gases(cr, theme, panels, x, y, data)
end

return M
