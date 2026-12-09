---@diagnostic disable: undefined-global
-- lua/ui/meter.lua
-- The vertical meters. Two shapes: a pair (two readings either side of one
-- column of dashes) and columns (five columns under one title), built from a
-- title box, facing brackets, dashes, triangle markers and captions. Shared
-- look is in theme.meter and shared sizes in panels.meter.

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR")
    or (HOME .. "/.config/conky/gtex62-tri-hud-e")

local draw = dofile(SUITE_DIR .. "/lua/ui/draw.lua")

local M = {}

-- Overall height: title box, bars and caption line.
function M.height(theme, panels)
  local m = panels.meter
  return (m.label_height + m.label_gap + m.bar_height + m.text_gap + theme.meter.text_size) * theme.scale
end

-- Where the parts of a meter sit, given its top edge.
function M.rows(theme, panels, y)
  local m, s = panels.meter, theme.scale
  local r = {}
  r.top = y
  r.bars = y + (m.label_height + m.label_gap) * s
  r.bars_end = r.bars + m.bar_height * s
  r.scale_top = r.bars + ((m.bar_height - m.scale_height) / 2) * s
  r.scale_end = r.scale_top + m.scale_height * s
  r.text = r.bars_end + m.text_gap * s
  return r
end

-- Marker height for a reading from 0 (bottom) to 1 (top). The marker stays
-- inside the scale.
function M.level(theme, panels, r, fraction)
  local half = panels.meter.marker_height * theme.scale / 2
  local top, bottom = r.scale_top + half, r.scale_end - half
  return bottom - (bottom - top) * math.max(0, math.min(1, fraction))
end

function M.title(cr, theme, panels, x, y, width, text)
  local look = theme.meter
  local h = panels.meter.label_height * theme.scale
  draw.set_color(cr, look.color, 1.0)
  cairo_rectangle(cr, x, y, width, h)
  cairo_fill(cr)
  draw.text_center_mid(cr, theme, x + width / 2, y + h / 2, text,
    look.title_font, look.title_size, look.title_color, 1.0)
end

-- "]" starting at left_x and "[" starting at right_x.
function M.brackets(cr, theme, panels, r, left_x, right_x, color, alpha)
  local w = panels.meter.bar_width * theme.scale
  draw.set_color(cr, color, alpha)
  cairo_set_line_width(cr, panels.meter.bracket_stroke * theme.scale)

  cairo_move_to(cr, left_x, r.bars)
  cairo_line_to(cr, left_x + w, r.bars)
  cairo_line_to(cr, left_x + w, r.bars_end)
  cairo_line_to(cr, left_x, r.bars_end)
  cairo_stroke(cr)

  cairo_move_to(cr, right_x + w, r.bars)
  cairo_line_to(cr, right_x, r.bars)
  cairo_line_to(cr, right_x, r.bars_end)
  cairo_line_to(cr, right_x + w, r.bars_end)
  cairo_stroke(cr)
end

local function blend(a, b, t)
  return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t }
end

-- Column of dashes down the scale, centered on x. With ramp = { from, full },
-- dashes above `from` (a fraction of the height) shade into the ramp color.
-- stroke overrides the dash thickness; the spacing does not change.
function M.dashes(cr, theme, panels, r, x, ramp, stroke)
  local m, s, look = panels.meter, theme.scale, theme.meter
  local half = m.dash_length * s / 2
  local span = r.scale_end - r.scale_top
  cairo_set_line_width(cr, (stroke or m.dash_width) * s)

  local y = r.scale_top
  while y <= r.scale_end do
    local color = look.color
    if ramp then
      local height = (r.scale_end - y) / span
      local t = (height - ramp.from) / (ramp.full - ramp.from)
      if t > 0 then color = blend(look.color, look.ramp_color, math.min(1, t)) end
    end
    draw.set_color(cr, color, 1.0)
    cairo_move_to(cr, x - half, y)
    cairo_line_to(cr, x + half, y)
    cairo_stroke(cr)
    y = y + (m.dash_width + m.dash_gap) * s
  end
end

-- Triangle with its flat side at base_x. direction: -1 points left, 1 right.
function M.marker(cr, theme, panels, base_x, y, direction)
  local m, s, look = panels.meter, theme.scale, theme.meter
  local half = m.marker_height * s / 2
  draw.set_color(cr, look.marker_color, look.marker_alpha)
  cairo_move_to(cr, base_x + direction * m.marker_width * s, y)
  cairo_line_to(cr, base_x, y - half)
  cairo_line_to(cr, base_x, y + half)
  cairo_close_path(cr)
  cairo_fill(cr)
end

function M.caption(cr, theme, x, r, text)
  local look = theme.meter
  draw.text_center_mid(cr, theme, x, r.text, text, look.caption_font, look.text_size, look.color, 1.0)
end

-- Upright "good" line from the bottom of the scale up to `fraction` of it.
function M.envelope(cr, theme, panels, r, x, fraction)
  local top = r.scale_end - (r.scale_end - r.scale_top) * math.max(0, math.min(1, fraction))
  draw.set_color(cr, theme.meter.range_color, 1.0)
  cairo_set_line_width(cr, panels.meter.pair.range_stroke * theme.scale)
  cairo_move_to(cr, x, top)
  cairo_line_to(cr, x, r.scale_end)
  cairo_stroke(cr)
end

-- Width of a pair meter.
function M.pair_width(theme, panels)
  local m = panels.meter
  return math.max(m.pair.label_width, 2 * m.bar_width + m.bar_gap) * theme.scale
end

-- spec: title, ramp, range = { height, y_offset } or nil, envelope = { left,
-- right } or nil (each { x = offset from the middle, fraction }), and sides =
-- { left, right }, each with caption, value (nil if unknown), max,
-- format(value) and optionally empty (shown instead of "---"). Returns where the captions sit: { x = { left, right }, y }.
function M.pair(cr, theme, panels, x, y, spec)
  local s = theme.scale
  local m, p, look = panels.meter, panels.meter.pair, theme.meter

  local width = M.pair_width(theme, panels)
  local bars_w = (2 * m.bar_width + m.bar_gap) * s
  local center = x + width / 2
  local r = M.rows(theme, panels, y)
  local left_x = x + (width - bars_w) / 2
  local right_x = left_x + (m.bar_width + m.bar_gap) * s

  M.title(cr, theme, panels, x + (width - p.label_width * s) / 2, y, p.label_width * s, spec.title)
  M.brackets(cr, theme, panels, r, left_x, right_x, look.color, 1.0)

  -- Two upright lines marking the good range.
  local stroke = nil
  if spec.range then
    local rx = center - p.range_width * s / 2
    local ry = r.scale_top + ((m.scale_height - spec.range.height) / 2 + spec.range.y_offset) * s
    local rh = spec.range.height * s
    stroke = p.range_stroke
    draw.set_color(cr, look.range_color, 1.0)
    cairo_set_line_width(cr, stroke * s)
    cairo_move_to(cr, rx, ry)
    cairo_line_to(cr, rx, ry + rh)
    cairo_move_to(cr, rx + p.range_width * s, ry)
    cairo_line_to(cr, rx + p.range_width * s, ry + rh)
    cairo_stroke(cr)
  end

  -- With range lines the dashes take their thickness too.
  M.dashes(cr, theme, panels, r, center, spec.ramp, stroke)

  for _, line in ipairs(spec.envelope or {}) do
    M.envelope(cr, theme, panels, r, center + line.x * s, line.fraction)
  end

  local inset = p.marker_inset * s
  local bases = { left_x + m.bar_width * s - inset, right_x + inset }
  local directions = { -1, 1 }

  for i, side in ipairs(spec.sides) do
    local level = M.level(theme, panels, r, side.value and side.value / side.max or 0)
    if side.value then M.marker(cr, theme, panels, bases[i], level, directions[i]) end

    local text = side.value and side.format(side.value) or side.empty or "---"
    local tx = bases[i] - directions[i] * p.value_x_offset * s
    local text_fn = i == 1 and draw.text_left or draw.text_right
    text_fn(cr, theme, tx, level + p.value_y_offset * s, text,
      look.value_font, look.value_size, look.color, 1.0)
  end

  local captions = { left_x + m.bar_width * s / 2, right_x + m.bar_width * s / 2 }
  M.caption(cr, theme, captions[1], r, spec.sides[1].caption)
  M.caption(cr, theme, captions[2], r, spec.sides[2].caption)
  return { x = captions, y = r.text }
end

-- Width of a columns meter.
function M.columns_width(theme, panels)
  return panels.meter.columns.label_width * theme.scale
end

-- spec: title, ramp, captions (five) and levels (five fractions from 0 to 1;
-- a column with none gets no marker). Optional: line = { color, alpha } for the
-- brackets and rails, and envelope = { x = offset from each column, fractions }.
-- Returns where the captions sit: { x = five positions, y }.
function M.columns(cr, theme, panels, x, y, spec)
  local s = theme.scale
  local m, c, look = panels.meter, panels.meter.columns, theme.meter

  local width = M.columns_width(theme, panels)
  local r = M.rows(theme, panels, y)
  local left_x = x
  local right_x = x + width - m.bar_width * s

  local line = spec.line or { color = look.column_line_color, alpha = look.column_line_alpha }
  M.title(cr, theme, panels, x, y, width, spec.title)
  M.brackets(cr, theme, panels, r, left_x, right_x, line.color, line.alpha)

  -- Rails joining the two brackets across the middle three columns.
  local inner_w = c.inner_width * s
  local inner_x = x + (width - inner_w) / 2
  draw.set_color(cr, line.color, line.alpha)
  cairo_move_to(cr, inner_x, r.bars)
  cairo_line_to(cr, inner_x + inner_w, r.bars)
  cairo_move_to(cr, inner_x, r.bars_end)
  cairo_line_to(cr, inner_x + inner_w, r.bars_end)
  cairo_stroke(cr)

  local step = inner_w / 3
  local columns = {
    left_x + m.bar_width * s / 2,
    inner_x + step * 0.5,
    inner_x + step * 1.5,
    inner_x + step * 2.5,
    right_x + m.bar_width * s / 2,
  }
  for _, cx in ipairs(columns) do
    M.dashes(cr, theme, panels, r, cx, spec.ramp)
  end
  if spec.envelope then
    for i, cx in ipairs(columns) do
      M.envelope(cr, theme, panels, r, cx + spec.envelope.x * s, spec.envelope.fractions[i])
    end
  end

  local inset = c.marker_inset * s
  for i, cx in ipairs(columns) do
    if spec.levels[i] then
      local base = cx
      if i == 1 then base = left_x + m.bar_width * s - inset end
      if i == #columns then base = right_x + inset end
      M.marker(cr, theme, panels, base + c.marker_x_offsets[i] * s,
        M.level(theme, panels, r, spec.levels[i]), 1)
    end
  end

  for i, cx in ipairs(columns) do
    M.caption(cr, theme, cx, r, spec.captions[i] or "")
  end
  return { x = columns, y = r.text }
end

return M
