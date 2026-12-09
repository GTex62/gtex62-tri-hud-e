---@diagnostic disable: undefined-global
-- lua/ui/station_model.lua
-- The weather station plot (compass ring, sky cover, wind barb and readings)
-- and the sea-level pressure meter beside it.

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR")
    or (HOME .. "/.config/conky/gtex62-tri-hud-e")

local draw     = dofile(SUITE_DIR .. "/lua/ui/draw.lua")
local meter    = dofile(SUITE_DIR .. "/lua/ui/meter.lua")
local aviation = dofile(SUITE_DIR .. "/lua/suite/aviation.lua")

local M = {}

local function boxed(fn, cr, theme, x, y, text, style, font, size)
  fn(cr, theme, x, y, text, font or style.font, size or style.size, style.color, style.alpha)
end

-- Unit vector for a compass bearing (0 = up, clockwise).
local function bearing(degrees)
  local a = math.rad(degrees - 90)
  return math.cos(a), math.sin(a)
end

local function draw_ring(cr, theme, panel, cx, cy, obs)
  local s = theme.scale
  local style = theme.station_model

  draw.set_color(cr, style.ring.color, style.ring.alpha)
  cairo_set_line_width(cr, panel.ring_width * s)
  cairo_new_sub_path(cr)
  cairo_arc(cr, cx, cy, panel.radius * s, 0, 2 * math.pi)
  cairo_stroke(cr)

  local wind_tick
  if obs.wind_dir and obs.wind_kt > 0 and not obs.wind_variable then
    wind_tick = (math.floor((obs.wind_dir + 5) / 10) * 10) % 360
  end

  local inner = panel.tick_radius * s
  for deg = 0, 350, 10 do
    local size = deg % 90 == 0 and panel.ticks.major
        or deg % 30 == 0 and panel.ticks.mid
        or panel.ticks.minor
    local length, width = size.length, size.width
    local color = deg % 90 == 0 and style.ticks.major_color or style.ticks.minor_color
    local alpha = style.ticks.alpha
    if deg == wind_tick then
      length = length + panel.ticks.wind_grow.length
      width = width + panel.ticks.wind_grow.width
      color, alpha = style.ticks.wind_color, style.ticks.wind_alpha
    end
    local ux, uy = bearing(deg)
    local outer = inner + length * s
    draw.set_color(cr, color, alpha)
    cairo_set_line_width(cr, width * s)
    cairo_move_to(cr, cx + inner * ux, cy + inner * uy)
    cairo_line_to(cr, cx + outer * ux, cy + outer * uy)
    cairo_stroke(cr)
  end

  boxed(draw.text_box_center, cr, theme, cx, cy - panel.north_radius * s, "N", style.north)
end

local function draw_wind(cr, theme, panel, cx, cy, obs)
  local speed = obs.wind_kt
  if not speed or speed <= 0 then return end -- calm or unknown

  local s = theme.scale
  local style, w = theme.station_model, panel.wind
  local ux, uy = bearing(obs.wind_variable and 0 or obs.wind_dir)
  local start_x, start_y = cx + ux * w.start * s, cy + uy * w.start * s
  local end_x, end_y = start_x + ux * w.staff * s, start_y + uy * w.staff * s

  draw.set_color(cr, style.wind.color, style.wind.alpha)
  cairo_set_line_width(cr, w.width * s)
  cairo_move_to(cr, start_x, start_y)
  cairo_line_to(cr, end_x, end_y)
  cairo_stroke(cr)

  -- Pennants are 50 knots, full barbs 10, the half barb 5.
  local rounded = math.floor((speed + 2.5) / 5) * 5
  local pennants = math.floor(rounded / 50)
  local barbs = math.floor((rounded % 50) / 10)
  local half = rounded % 10 >= 5

  local a = math.rad(w.barb_angle)
  local bx = ux * math.cos(a) - uy * math.sin(a)
  local by = ux * math.sin(a) + uy * math.cos(a)

  local offset = 0
  local function base() return end_x - ux * offset, end_y - uy * offset end

  for _ = 1, pennants do
    local x, y = base()
    cairo_move_to(cr, x, y)
    cairo_line_to(cr, x + bx * w.pennant * s, y + by * w.pennant * s)
    cairo_line_to(cr, x - ux * w.pennant_width * s, y - uy * w.pennant_width * s)
    cairo_close_path(cr)
    cairo_fill(cr)
    offset = offset + w.spacing * s
  end

  local function barb(length)
    local x, y = base()
    cairo_move_to(cr, x, y)
    cairo_line_to(cr, x + bx * length * s, y + by * length * s)
    cairo_stroke(cr)
  end

  for _ = 1, barbs do
    barb(w.barb)
    offset = offset + w.spacing * s
  end
  if half then barb(w.half_barb) end

  if obs.wind_variable then
    local value = style.value
    boxed(draw.text_box_left, cr, theme, cx + w.variable.x * s, cy + w.variable.y * s, "VRB",
      value, value.font, style.variable.size)
  end
end

local function draw_visibility(cr, theme, panel, cx, cy, obs)
  local s = theme.scale
  local style = theme.station_model
  local value, fraction = style.value, style.fraction
  local at = panel.visibility
  local x, y = cx + at.x * s, cy + at.y * s

  if not obs.vis_fraction then
    boxed(draw.text_box_right, cr, theme, x, y, obs.vis or "/", value)
    return
  end

  -- Whole miles and the fraction use different fonts; together they end at x.
  local _, whole_w = draw.ink_edges(cr, theme, obs.vis_whole, value.font, value.size)
  local _, fraction_w = draw.ink_edges(cr, theme, obs.vis_fraction, fraction.font, fraction.size)
  local start = x - (whole_w + fraction_w)
  boxed(draw.text_box_left, cr, theme, start, y, obs.vis_whole, value)
  boxed(draw.text_box_left, cr, theme, start + whole_w + at.fraction_x * s, y, obs.vis_fraction,
    value, fraction.font, fraction.size)
end

local function draw_plot(cr, theme, panels, g)
  local s = theme.scale
  local style, panel = theme.station_model, panels.station_model
  local cx, cy = g.cx + panel.x * s, g.cy + panel.y * s
  local function at(offset) return cx + offset.x * s, cy + offset.y * s end
  local obs = aviation.observation()
  local value = style.value

  draw_ring(cr, theme, panel, cx, cy, obs)

  boxed(draw.text_box_center, cr, theme, cx, cy, obs.cloud_glyph, style.cloud, style.symbol_font)
  draw_wind(cr, theme, panel, cx, cy, obs)

  local x, y = at(panel.weather)
  boxed(draw.text_box_center, cr, theme, x, y, obs.weather_glyph, style.weather, style.symbol_font)
  draw_visibility(cr, theme, panel, cx, cy, obs)

  x, y = at(panel.temp)
  boxed(draw.text_box_center, cr, theme, x, y, obs.temp or "/", value)
  x, y = at(panel.dew)
  boxed(draw.text_box_center, cr, theme, x, y, obs.dew or "/", value)
  x, y = at(panel.pressure)
  boxed(draw.text_box_left, cr, theme, x, y, obs.pressure_code or "/", value)

  if obs.tendency then
    x, y = at(panel.tendency)
    boxed(draw.text_box_left, cr, theme, x, y, obs.tendency, value)
    local _, width = draw.ink_edges(cr, theme, obs.tendency, value.font, value.size)
    local symbol_x = x + math.max(0, width + panel.tendency.symbol_gap * s)
    boxed(draw.text_box_left, cr, theme, symbol_x, y, obs.tendency_glyph, style.tendency, style.symbol_font)
  end

  if obs.precip then
    x, y = at(panel.precip)
    local bearing_x = draw.ink_edges(cr, theme, obs.precip, value.font, value.size)
    boxed(draw.text_box_left, cr, theme, x - math.min(0, bearing_x), y, obs.precip, value)
  end

  x, y = at(panel.station)
  boxed(draw.text_box_center, cr, theme, x, y, obs.station or "---", style.station)

  return obs
end

-- A pair meter with wider bars: inches of mercury left, hectopascals right.
-- Without a current report it has no markers or figures.
local function draw_slp_meter(cr, theme, panels, g, obs)
  local s = theme.scale
  local style = theme.station_model.slp_meter
  local panel, at = panels.station_model, panels.station_model.slp_meter
  local look = theme.meter

  local sizes = { meter = setmetatable({ bar_width = at.bar_width }, { __index = panels.meter }) }
  local m = sizes.meter

  local width = at.label_width * s
  local x = g.cx + (panel.x + at.x) * s - width / 2
  local y = g.cy + (panel.y + at.y) * s - meter.height(theme, sizes) / 2
  local r = meter.rows(theme, sizes, y)
  local right_x = x + (m.bar_width + m.bar_gap) * s

  meter.title(cr, theme, sizes, x, y, width, style.title)
  meter.brackets(cr, theme, sizes, r, x, right_x, look.color, 1.0)
  meter.dashes(cr, theme, sizes, r, x + width / 2)

  if obs.pressure_hpa then
    local fraction = (obs.pressure_hpa - style.min_hpa) / (style.max_hpa - style.min_hpa)
    local level = r.scale_end - (r.scale_end - r.scale_top) * math.max(0, math.min(1, fraction))
    local half = m.marker_height * s / 2
    local shift = at.marker_offset * s
    local marker_y = math.max(r.scale_top + half + shift, math.min(r.scale_end - half + shift, level + shift))

    local inset = panels.meter.pair.marker_inset * s
    local left_base, right_base = x + m.bar_width * s - inset, right_x + inset
    meter.marker(cr, theme, sizes, left_base, marker_y, -1)
    meter.marker(cr, theme, sizes, right_base, marker_y, 1)

    local reach = (m.marker_width + at.value_gap) * s
    draw.text_right(cr, theme, left_base - reach, level, string.format("%.2f", obs.pressure_inhg),
      look.value_font, look.value_size, look.color, 1.0)
    draw.text_left(cr, theme, right_base + reach, level, string.format("%.1f", obs.pressure_hpa),
      look.value_font, look.value_size, look.color, 1.0)
  end

  meter.caption(cr, theme, x + m.bar_width * s / 2, r, style.captions[1])
  meter.caption(cr, theme, right_x + m.bar_width * s / 2, r, style.captions[2])
end

function M.draw(cr, theme, panels, g)
  local obs = draw_plot(cr, theme, panels, g)
  draw_slp_meter(cr, theme, panels, g, obs)
end

return M
