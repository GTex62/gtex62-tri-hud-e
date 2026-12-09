---@diagnostic disable: undefined-global
-- lua/ui/chassis.lua
-- The fixed frame: calendar bracket, rails, connectors, accent lines and rail
-- labels. M.geometry() works out where everything sits, so that panels can be
-- placed against the same numbers; M.draw() paints the frame.
--
-- The rails are slightly translucent, so shapes that overlap are filled
-- separately or together on purpose: it decides how dark the overlap looks.

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR")
    or (HOME .. "/.config/conky/gtex62-tri-hud-e")

local draw = dofile(SUITE_DIR .. "/lua/ui/draw.lua")

local M = {}

function M.geometry(theme, panels, w, h)
  local c = panels.chassis
  local s = theme.scale
  local cx, cy = w / 2, h / 2

  local thick   = theme.chassis.stroke_thick * s
  local thicker = theme.chassis.stroke_thicker * s
  local rail_w  = c.rail_width * s
  local rail_x  = cx - rail_w / 2
  local conn_w  = c.connector.width * s
  local conn_h  = c.connector.height * s
  local gap     = c.section_gap * s

  local g = {
    s = s, cx = cx, cy = cy,
    thick = thick, thicker = thicker,
    rail_x = rail_x, rail_w = rail_w, rail_right = rail_x + rail_w,
  }

  -- Calendar bracket, with a gap in its top edge for the day strip.
  local cal = {
    w = c.calendar.width * s,
    h = c.calendar.height * s,
    y = cy + c.calendar.y_offset * s,
    stroke = theme.calendar.stroke_size == "thick" and thick or thicker,
  }
  cal.x = cx - cal.w / 2
  local gap_w = math.max(0, math.min(c.calendar.top_gap_width * s, cal.w - 2 * cal.stroke))
  local gap_center = cal.x + cal.w / 2 + c.calendar.top_gap_offset * s
  cal.gap_left = gap_center - gap_w / 2
  cal.gap_right = gap_center + gap_w / 2
  g.calendar = cal

  -- Thin accent outline around the bracket: its top edge and the left edges
  -- of its two legs.
  local line = theme.chassis.accent_line_thickness * s
  local line_gap = theme.chassis.accent_line_gap * s
  g.accent = {
    line = line, gap = line_gap,
    top_y = cal.y - line_gap - line,
    left_x = cal.x - line_gap - line,
    right_x = cal.x + cal.w + line_gap,
  }

  -- Top section: rail under the calendar, two connectors, then the lower rail.
  g.top_rail = { x = rail_x, y = cal.y + cal.h, w = rail_w, h = thick }
  g.top_conn = {
    left_x  = cal.gap_left - conn_w,
    right_x = cal.gap_right,
    y = g.top_rail.y + thick,
    w = conn_w, h = conn_h,
  }
  g.env_rail = { x = rail_x, y = g.top_conn.y + conn_h, w = rail_w, h = thicker }

  -- Short rails above the METAR and TAF text.
  local function partial(label)
    local r = { w = label.rail_width * s, h = thick }
    r.cx = cx + label.rail_offset_x * s
    r.x = r.cx - r.w / 2
    r.y = g.env_rail.y + g.env_rail.h + label.rail_offset_y * s
    return r
  end
  g.metar_rail = partial(c.labels.metar)
  g.taf_rail = partial(c.labels.taf)

  -- Middle section: left connector only.
  local mid_conn = { x = cal.gap_left - conn_w, w = conn_w, h = conn_h }
  local mid_w = mid_conn.x + conn_w - rail_x
  local mid_top = { x = rail_x, y = g.env_rail.y + g.env_rail.h + gap, w = mid_w, h = thicker }
  mid_conn.y = mid_top.y + thicker
  local mid_bottom = { x = rail_x, y = mid_conn.y + conn_h, w = mid_w, h = thick }
  g.middle = { top = mid_top, conn = mid_conn, bottom = mid_bottom }

  -- Bottom section: full-width rails and two connectors. In "atmos" mode the
  -- right connector moves in to mirror the left one.
  local atmos = theme.ap_section_mode == "atmos"
  local top = { x = rail_x, y = mid_bottom.y + thick + gap, w = rail_w, h = thick }
  local conn = {
    left_x  = cal.gap_left - conn_w,
    right_x = atmos and cal.gap_right or (g.rail_right - c.bottom_ap_right_inset * s - conn_w),
    y = top.y + top.h,
    w = conn_w, h = conn_h,
  }
  local bottom = { x = rail_x, y = conn.y + conn_h, w = rail_w, h = thicker }
  g.bottom = { atmos = atmos, top = top, conn = conn, bottom = bottom }

  return g
end

local function fill_rect(cr, x, y, w, h)
  cairo_rectangle(cr, x, y, w, h)
  cairo_fill(cr)
end

-- Rail with both ends rounded.
local function pill(cr, r)
  draw.rounded_rect(cr, r.x, r.y, r.w, r.h, r.h / 2)
  cairo_fill(cr)
end

-- Rail with a rounded left end and a square right end.
local function half_pill(cr, r)
  pill(cr, r)
  fill_rect(cr, r.x + r.w - r.h / 2, r.y, r.h / 2, r.h)
end

-- Cut a gap in a rail and center a label in it. The gap is centered gap_offset
-- from center_x. Leaves the source color changed.
local function rail_label(cr, theme, g, rail, label, text, center_x, color)
  local look = theme.rails
  local x = center_x + label.gap_offset * g.s
  local gap_w = label.gap_width * g.s
  if gap_w > 0 then
    draw.set_color(cr, theme.background.fill_color, theme.background.fill_alpha)
    fill_rect(cr, x - gap_w / 2, rail.y, gap_w, rail.h)
  end
  draw.text_center_mid(cr, theme, x, rail.y + rail.h / 2, text,
    look.font, look.size, color or look.color, look.alpha)
end

local function draw_calendar_bracket(cr, theme, g, set_stroke)
  local cal = g.calendar

  if theme.calendar.fill_alpha > 0 then
    draw.set_color(cr, theme.calendar.fill_color, theme.calendar.fill_alpha)
    fill_rect(cr, cal.x, cal.y, cal.w, cal.h)
  end

  set_stroke()
  cairo_rectangle(cr, cal.x, cal.y, cal.stroke, cal.h)
  cairo_rectangle(cr, cal.x + cal.w - cal.stroke, cal.y, cal.stroke, cal.h)
  cairo_fill(cr)

  if cal.gap_left > cal.x then
    cairo_rectangle(cr, cal.x, cal.y, cal.gap_left - cal.x, cal.stroke)
  end
  if cal.x + cal.w > cal.gap_right then
    cairo_rectangle(cr, cal.gap_right, cal.y, cal.x + cal.w - cal.gap_right, cal.stroke)
  end
  cairo_fill(cr)
end

-- Thin line that follows the outline of the calendar bracket and top rail.
local function draw_accent_outline(cr, theme, g, set_stroke)
  local cal, rail = g.calendar, g.top_rail
  local line, gap = g.accent.line, g.accent.gap
  local top_y, left_x, right_x = g.accent.top_y, g.accent.left_x, g.accent.right_x
  local lower_y = rail.y - gap - line
  local leg_y = top_y + line
  local leg_h = rail.y - gap - leg_y

  set_stroke()
  cairo_rectangle(cr, left_x, top_y, cal.w + 2 * (gap + line), line)
  cairo_rectangle(cr, left_x, leg_y, line, leg_h)
  cairo_rectangle(cr, right_x, leg_y, line, leg_h)
  cairo_rectangle(cr, rail.x, lower_y, (cal.x - gap) - rail.x, line)
  cairo_rectangle(cr, right_x, lower_y, (rail.x + rail.w) - right_x, line)
  cairo_fill(cr)
end

local function draw_top_section(cr, theme, panels, g, set_stroke)
  local labels, text = panels.chassis.labels, theme.rails.text
  local conn = g.top_conn
  local small = theme.chassis.corner_small * g.s
  local large = theme.chassis.corner_large * g.s

  set_stroke()
  pill(cr, g.top_rail)
  rail_label(cr, theme, g, g.top_rail, labels.network, text.network, g.cx)
  rail_label(cr, theme, g, g.top_rail, labels.system, text.system, g.cx)

  set_stroke()
  cairo_rectangle(cr, conn.left_x, conn.y, conn.w, conn.h)
  cairo_rectangle(cr, conn.right_x, conn.y, conn.w, conn.h)
  cairo_fill(cr)

  local y1, y2 = conn.y, conn.y + conn.h
  local left_inner = conn.left_x + conn.w
  local right_outer = conn.right_x + conn.w
  -- Outer edges: small corners.
  draw.corner(cr, conn.left_x, y1, -small, small)
  draw.corner(cr, conn.left_x, y2, -small, -small)
  draw.corner(cr, right_outer, y1, small, small)
  draw.corner(cr, right_outer, y2, small, -small)
  -- Inner edges: large corners.
  draw.corner(cr, left_inner, y1, large, large)
  draw.corner(cr, conn.right_x, y1, -large, large)
  draw.corner(cr, conn.right_x, y2, -large, -large)

  set_stroke()
  pill(cr, g.env_rail)
  rail_label(cr, theme, g, g.env_rail, labels.environmental, text.environmental, g.cx)

  for _, name in ipairs({ "metar", "taf" }) do
    local rail = g[name .. "_rail"]
    set_stroke()
    pill(cr, rail)
    rail_label(cr, theme, g, rail, labels[name], text[name], rail.cx)
  end
end

local function draw_middle_section(cr, theme, panels, g, set_stroke)
  local mid = g.middle
  local conn = mid.conn
  local small = theme.chassis.corner_small * g.s

  set_stroke()
  half_pill(cr, mid.top)
  fill_rect(cr, conn.x, conn.y, conn.w, conn.h)
  half_pill(cr, mid.bottom)
  rail_label(cr, theme, g, mid.bottom, panels.chassis.labels.station,
    theme.rails.text.station, g.cx)

  set_stroke()
  draw.corner(cr, conn.x, conn.y, -small, small)
  draw.corner(cr, conn.x, conn.y + conn.h, -small, -small)
end

local function draw_bottom_section(cr, theme, panels, g, set_stroke)
  local labels, text = panels.chassis.labels, theme.rails.text
  local b = g.bottom
  local conn = b.conn
  local small = theme.chassis.corner_small * g.s
  local large = theme.chassis.corner_large * g.s

  set_stroke()
  half_pill(cr, b.top)

  if b.atmos then
    rail_label(cr, theme, g, b.top, labels.atmos, text.atmos, g.cx, theme.rails.atmos_color)
    rail_label(cr, theme, g, b.top, labels.nexus, text.nexus, g.cx)
    rail_label(cr, theme, g, b.top, labels.biome, text.biome, g.cx)
  else
    rail_label(cr, theme, g, b.top, labels.access, text.access, g.cx)
    rail_label(cr, theme, g, b.top, labels.nexus, text.nexus, g.cx)
  end

  set_stroke()
  half_pill(cr, b.bottom)
  fill_rect(cr, b.bottom.x,
    b.bottom.y + b.bottom.h + theme.chassis.accent_line_gap * g.s,
    b.bottom.w, theme.chassis.accent_line_thickness * g.s)

  cairo_rectangle(cr, conn.left_x, conn.y, conn.w, conn.h)
  cairo_rectangle(cr, conn.right_x, conn.y, conn.w, conn.h)
  cairo_fill(cr)

  local y1, y2 = conn.y, conn.y + conn.h
  local left_inner = conn.left_x + conn.w
  local right_outer = conn.right_x + conn.w
  -- Inner edges: large corners.
  draw.corner(cr, left_inner, y2, large, -large)
  draw.corner(cr, conn.right_x, y1, -large, large)
  draw.corner(cr, conn.right_x, y2, -large, -large)
  -- Outer edges: small corners.
  draw.corner(cr, conn.left_x, y1, -small, small)
  draw.corner(cr, conn.left_x, y2, -small, -small)
  draw.corner(cr, right_outer, y1, small, small)
  draw.corner(cr, right_outer, y2, small, -small)
end

function M.draw(cr, theme, panels, g)
  local function set_stroke()
    draw.set_color(cr, theme.chassis.stroke_color, theme.chassis.stroke_alpha)
  end

  draw_calendar_bracket(cr, theme, g, set_stroke)
  draw_accent_outline(cr, theme, g, set_stroke)
  draw_top_section(cr, theme, panels, g, set_stroke)
  draw_middle_section(cr, theme, panels, g, set_stroke)
  draw_bottom_section(cr, theme, panels, g, set_stroke)
end

return M
