---@diagnostic disable: undefined-global
-- lua/ui/top_row.lua
-- Between the top connectors: two stacks of labeled readouts, the title and
-- clock in the middle, speed test on the left and CPU temperature on the right.

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR")
    or (HOME .. "/.config/conky/gtex62-tri-hud-e")

local draw  = dofile(SUITE_DIR .. "/lua/ui/draw.lua")
local model = dofile(SUITE_DIR .. "/lua/suite/top_row.lua")

local M = {}

-- Pill-ended tab at the far end of a value. round_right picks the round end.
local function cap(cr, x, y, w, h, round_right)
  local r = math.min(h / 2, w)
  cairo_new_path(cr)
  if round_right then
    if w > r then cairo_rectangle(cr, x, y, w - r, h) end
    cairo_arc(cr, x + w - r, y + r, r, -math.pi / 2, math.pi / 2)
  else
    if w > r then cairo_rectangle(cr, x + r, y, w - r, h) end
    cairo_arc(cr, x + r, y + r, r, math.pi / 2, 1.5 * math.pi)
  end
  cairo_close_path(cr)
  cairo_fill(cr)
end

-- side: -1 = left stack (values to its right), 1 = right stack.
local function stack(cr, theme, panel, g, rows, side)
  local s = g.s
  local look = theme.top_row.stack
  local w, h, gap = panel.width * s, panel.row_height * s, panel.row_gap * s
  local total = h * #rows + gap * (#rows - 1)
  local y = g.top_conn.y + (g.top_conn.h - total) / 2 + panel.y_offset * s
  local edge = side < 0 and g.calendar.gap_left or g.calendar.gap_right
  local x = edge - side * (panel.inner_pad + panel.x_offset) * s
  if side > 0 then x = x - w end

  for i, row in ipairs(rows) do
    local row_y = y + (i - 1) * (h + gap)

    draw.set_color(cr, look.border_color, look.border_alpha)
    cairo_set_line_width(cr, panel.border * s)
    cairo_rectangle(cr, x, row_y, w, h)
    cairo_stroke_preserve(cr)
    draw.set_color(cr, look.fill_color, look.fill_alpha)
    cairo_rectangle(cr, x, row_y, w, h)
    cairo_fill(cr)
    draw.text_center_mid(cr, theme, x + w / 2, row_y + h / 2, row[1],
      look.font, look.size, look.text_color, 1.0)

    draw.set_color(cr, look.fill_color, look.cap_alpha)
    local cap_w, cap_gap = panel.cap_width * s, panel.cap_gap * s
    if side < 0 then
      cap(cr, x + w + cap_gap, row_y, cap_w, h, true)
    else
      cap(cr, x - cap_gap - cap_w, row_y, cap_w, h, false)
    end

    draw.text_center_mid(cr, theme, x + w / 2 - side * panel.value_offset * s, row_y + h / 2,
      row[2], look.font, look.size, look.value_color, 1.0)
  end
end

local function title_and_clock(cr, theme, panel, g, view)
  local s = g.s
  local below_rail = g.top_rail.y + g.top_rail.h
  local title_y = below_rail + panel.title.y_offset * s

  local t = theme.top_row.title
  draw.text_center_mid(cr, theme, g.cx, title_y, view.title, t.font, t.size, t.color, t.alpha)

  local c = theme.top_row.clock
  local time_y = title_y + panel.clock.y_offset * s
  local utc_y = time_y + (c.time.size + panel.clock.gap_time_utc) * s
  local date_y = utc_y + (c.utc.size + panel.clock.gap_utc_date) * s
  for _, line in ipairs({
    { view.time, time_y, c.time },
    { view.utc, utc_y, c.utc },
    { view.date, date_y, c.date },
  }) do
    local look = line[3]
    draw.text_center_mid(cr, theme, g.cx, line[2], line[1], look.font, look.size, look.color, look.alpha)
  end
end

-- A large figure with a small line below it, aligned to one of its edges.
local function figure(cr, theme, panel, g, big, small, small_edge)
  local s = g.s
  local look = theme.top_row.figure
  local x = g.cx + panel.x_offset * s
  local y = g.top_rail.y + g.top_rail.h + panel.y_offset * s

  draw.text_center_mid(cr, theme, x, y, big, look.font, look.size, look.color, 1.0)

  local left, right = draw.ink_span(cr, theme, x, big, look.font, look.size)
  local text_fn = draw.text_left
  local edge = left
  if small_edge == "right" then text_fn, edge = draw.text_right, right end
  text_fn(cr, theme, edge, y + panel.small_offset * s, small,
    look.small_font, look.small_size, look.small_color, 1.0)
end

function M.draw(cr, theme, panels, g)
  local panel = panels.top_row
  local look = theme.top_row
  local view = model.view({
    wan_ip_override  = theme.screenshot.wan_ip,
    board_name_strip = look.board_name_strip,
    window           = look.temp_history.window,
    interval         = look.temp_history.interval,
    stale_days       = look.speed_stale_days,
  })

  stack(cr, theme, panel.stacks, g, {
    { view.wan_label, view.wan_ip },
    { "LAN IP", view.lan_ip },
    { "DNS SERVER", view.dns },
  }, -1)
  stack(cr, theme, panel.stacks, g, {
    { "KERNEL", view.kernel },
    { "MBD", view.board },
    { "INCEPTION", view.span },
  }, 1)

  title_and_clock(cr, theme, panel, g, view)

  figure(cr, theme, panel.speed, g, view.speed,
    view.speed_age .. "  " .. view.speed_delta, "right")

  local range = "--- ---"
  if view.temp_high then range = string.format("%03d %03d", view.temp_high, view.temp_low) end
  figure(cr, theme, panel.cpu_temp, g,
    view.cpu_temp and (view.cpu_temp .. "C") or "---", range, "left")
end

return M
