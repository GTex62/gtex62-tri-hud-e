---@diagnostic disable: undefined-global
-- lua/ui/calendar.lua
-- The linear calendar: day strip with a today marker, event notes either side,
-- and below them the year scrolling past today (season tint, months, DST line).

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR")
    or (HOME .. "/.config/conky/gtex62-tri-hud-e")

local draw  = dofile(SUITE_DIR .. "/lua/ui/draw.lua")
local model = dofile(SUITE_DIR .. "/lua/suite/calendar.lua")

local M = {}

-- Row centers, stacked down from the inside of the bracket.
local function rows(theme, panel, g)
  local s = g.s
  local look = theme.calendar
  local function height(size) return (size + 4) * s end
  local day_h, date_h = height(look.day.size), height(look.date.size)
  local month_h, season_h = height(look.month.size), height(look.season.size)

  local r = {}
  local y = g.calendar.y + g.calendar.stroke + panel.day_strip.y_offset * s
  r.day_top = y
  r.day = y + day_h / 2
  y = y + day_h + panel.day_strip.row_gap * s
  r.date = y + date_h / 2
  y = y + date_h + panel.month_row.gap_above * s
  r.month = y + month_h / 2 + panel.month_row.y_offset * s
  y = y + month_h + panel.season_row.gap_above * s
  local season = y + season_h / 2 + panel.season_row.y_offset * s

  r.band_h = month_h + 2 * panel.month_row.band_pad * s
  r.month_band_y = r.month - r.band_h / 2
  r.season_band_y = season - r.band_h / 2 + panel.season_row.band_y_offset * s
  r.season = r.season_band_y + r.band_h / 2
  r.dst = (r.month + r.season) / 2 + panel.dst.y_offset * s
  return r
end

local function draw_day_strip(cr, theme, panel, g, r, view)
  local s = g.s
  local look = theme.calendar
  local cal = g.calendar
  local pad = panel.day_strip.pad_x * s
  local strip_x = cal.gap_left + pad
  local cell_w = (cal.gap_right - cal.gap_left - 2 * pad) / #view.days
  if cell_w <= 0 then return end

  local ev = panel.events
  local dot_r = ev.day_bullet_radius * s
  local dot_y = g.accent.top_y - ev.day_bullet_gap * s - dot_r

  for i, day in ipairs(view.days) do
    local x = strip_x + cell_w * (i - 0.5)

    if day.today then
      local w, h = panel.marker.width * s, panel.marker.height * s
      local y = r.day_top + panel.marker.y_offset * s
      draw.set_color(cr, look.marker.color, look.marker.alpha)
      cairo_move_to(cr, x, y + h)
      cairo_line_to(cr, x - w / 2, y)
      cairo_line_to(cr, x + w / 2, y)
      cairo_close_path(cr)
      cairo_fill(cr)
    end

    local weekend = day.weekend and look.weekend_color
    draw.text_center_mid(cr, theme, x, r.day, day.letter,
      look.day.font, look.day.size, weekend or look.day.color, look.day.alpha)
    draw.text_center_mid(cr, theme, x, r.date, day.number,
      look.date.font, look.date.size, weekend or look.date.color, look.date.alpha)

    if day.event then
      draw.set_color(cr, look.events.bullet_color, look.events.bullet_alpha)
      draw.dot(cr, x, dot_y, dot_r)
    end
  end
end

-- Event names outside the accent outline: past ones on the left, upcoming on
-- the right, each stack ending on the same baseline.
local function draw_event_notes(cr, theme, panel, g, view)
  local s = g.s
  local look = theme.calendar.events
  local ev = panel.events
  local step = (look.size + ev.line_gap) * s
  local bottom = g.accent.top_y - ev.y_offset * s
  local bullet_r = ev.bullet_radius * s

  -- side: -1 = right-aligned left of the outline, 1 = left-aligned right of it.
  local function stack(lines, x, side)
    for i, text in ipairs(lines) do
      local y = bottom - (#lines - i) * step
      draw.set_color(cr, look.bullet_color, look.bullet_alpha)
      local mid = draw.ink_middle(cr, theme, y, text, look.font, look.size)
      draw.dot(cr, x - side * (ev.bullet_gap * s + bullet_r), mid, bullet_r)
      local text_fn = side < 0 and draw.text_right or draw.text_left
      text_fn(cr, theme, x, y, text, look.font, look.size, look.color, look.alpha)
    end
  end

  stack(view.past_events, g.accent.left_x - ev.x_pad * s, -1)
  stack(view.next_events, g.accent.right_x + ev.x_pad * s, 1)
end

-- Months, seasons and DST, one year wide, scrolled so today is at the center.
local function draw_year_rows(cr, theme, panel, g, r, view)
  local s = g.s
  local look = theme.calendar
  local cal = g.calendar
  local inner_x = cal.x + cal.stroke
  local inner_w = cal.w - 2 * cal.stroke
  local year_days = view.year_days
  local half = year_days / 2

  -- Pixels per day for a row inset from the bracket by `padding`.
  local function scale_of(row)
    return math.max(0, inner_w - 2 * row.padding * s) / year_days
  end
  local month_ppd = scale_of(panel.month_row)
  local season_ppd = scale_of(panel.season_row)
  local dst_ppd = scale_of(panel.dst)
  if month_ppd <= 0 or season_ppd <= 0 then return end

  -- Days from today, wrapped to within half a year either way.
  local function from_today(doy)
    local d = doy - view.today_doy
    if d > half then return d - year_days end
    if d <= -half then return d + year_days end
    return d
  end

  local function span_length(a, b)
    if a <= b then return b - a end
    return year_days - a + 1 + b
  end

  -- Call piece(x1, x2) for a span shortened by gap_px, split where it wraps.
  local function span_pieces(start_doy, length, gap_px, ppd, piece)
    local a = from_today(start_doy) + (gap_px / ppd) / 2
    local b = from_today(start_doy) + length - (gap_px / ppd) / 2
    if b <= a then return end
    local function at(d) return g.cx + d * ppd end
    if b <= half then
      piece(at(a), at(b))
    else
      if half > a then piece(at(a), at(half)) end
      if b - year_days > -half then piece(at(-half), at(b - year_days)) end
    end
  end

  cairo_save(cr)
  cairo_rectangle(cr, inner_x, cal.y, inner_w, cal.h)
  cairo_clip(cr)

  for _, season in ipairs(view.seasons) do
    local tint = look.season.tint_colors[season.key]
    if tint then
      draw.set_color(cr, tint, look.season.tint_alpha)
      span_pieces(season.start_doy, span_length(season.start_doy, season.end_doy),
        panel.season_row.band_gap * s, season_ppd,
        function(x1, x2) cairo_rectangle(cr, x1, r.season_band_y, x2 - x1, r.band_h) end)
      cairo_fill(cr)
    end
  end

  for _, month in ipairs(view.months) do
    draw.set_color(cr, look.month.bg_color, look.month.bg_alpha)
    span_pieces(month.start_doy, month.end_doy - month.start_doy,
      panel.month_row.band_gap * s, month_ppd,
      function(x1, x2) cairo_rectangle(cr, x1, r.month_band_y, x2 - x1, r.band_h) end)
    cairo_fill(cr)
  end

  for _, month in ipairs(view.months) do
    local mid = month.start_doy + (month.end_doy - month.start_doy) / 2
    draw.text_center_mid(cr, theme, g.cx + from_today(mid) * month_ppd, r.month, month.label,
      look.month.font, look.month.size,
      month.current and look.month.current_color or look.month.color,
      month.current and look.month.current_alpha or look.month.alpha)
  end

  if view.dst and dst_ppd > 0 then
    draw.set_color(cr, look.dst.color, look.dst.alpha)
    cairo_set_line_width(cr, look.dst.stroke * s)
    cairo_new_path(cr)
    span_pieces(view.dst.start_doy, span_length(view.dst.start_doy, view.dst.end_doy),
      panel.dst.gap * s, dst_ppd,
      function(x1, x2)
        cairo_move_to(cr, x1, r.dst)
        cairo_line_to(cr, x2, r.dst)
      end)
    cairo_stroke(cr)
  end

  local season = view.season
  if season then
    local a, b = season.start_doy, season.end_doy
    local mid
    if a <= b then
      mid = math.floor((a + b) / 2 + 0.5)
    else
      mid = a + math.floor(span_length(a, b) / 2 + 0.5)
      if mid > year_days then mid = mid - year_days end
    end
    draw.text_center_mid(cr, theme, g.cx + from_today(mid) * season_ppd, r.season, season.label,
      look.season.font, look.season.size, look.season.color, look.season.alpha)
  end

  cairo_restore(cr)
end

function M.draw(cr, theme, panels, g)
  local panel = panels.calendar
  local ev = theme.calendar.events
  local view = model.view({
    window_days = ev.window_days,
    switch_hour = ev.switch_hour,
    max_past    = ev.max_lines_past,
    max_next    = ev.max_lines_next,
  })
  local r = rows(theme, panel, g)

  draw_day_strip(cr, theme, panel, g, r, view)
  draw_event_notes(cr, theme, panel, g, view)
  draw_year_rows(cr, theme, panel, g, r, view)
end

return M
