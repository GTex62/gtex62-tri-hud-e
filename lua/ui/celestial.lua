---@diagnostic disable: undefined-global
-- lua/ui/celestial.lua
-- The sky line above the title: the sky flattened to a strip, with the part
-- above the horizon in the middle (E on the right, W on the left) and the part
-- below it split across the two ends.

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR")
    or (HOME .. "/.config/conky/gtex62-tri-hud-e")

local draw  = dofile(SUITE_DIR .. "/lua/ui/draw.lua")
local model = dofile(SUITE_DIR .. "/lua/suite/orb.lua")

local M = {}

-- Segment ends, measured from the center of the line.
local function segments(panel, s)
  local total = panel.length * s
  local gap = panel.break_width * s
  local visible = total - 2 * gap
  local day = visible * panel.day_fraction
  local night = (visible - day) / 2
  local left = -total / 2
  return {
    total       = total,
    gap         = gap,
    day         = day,
    night       = night,
    left        = left,
    left_end    = left + night,
    day_start   = left + night + gap,
    day_end     = left + night + gap + day,
    right_start = left + night + 2 * gap + day,
    right_end   = left + total,
  }
end

-- Position of an angle along the line.
local function place(angle, seg)
  angle = angle % 360
  if angle < 180 then
    return seg.right_start - (angle / 180) * (seg.day + 2 * seg.gap)
  end
  local p = (angle - 180) / 180
  if p < 0.5 then return seg.left_end - (p / 0.5) * seg.night end
  return seg.right_end - ((p - 0.5) / 0.5) * seg.night
end

local function line(cr, x1, x2, y)
  cairo_new_path(cr)
  cairo_move_to(cr, x1, y)
  cairo_line_to(cr, x2, y)
  cairo_stroke(cr)
end

-- The horizon fades from the line color to center_color toward the middle.
local function draw_line(cr, theme, panel, seg, x, y)
  local look = theme.celestial.line
  local function plain() draw.set_color(cr, look.color, look.alpha) end
  local edge = panel.horizon_edge * theme.scale

  cairo_set_line_width(cr, look.stroke * theme.scale)
  cairo_set_line_cap(cr, CAIRO_LINE_CAP_BUTT)

  plain()
  line(cr, x + seg.left, x + seg.left_end, y)
  line(cr, x + seg.day_start, x + seg.day_start + edge, y)

  local from, to = x + seg.day_start + edge, x + seg.day_end - edge
  local fade = (1 - look.center_fraction) / 2
  local pattern = cairo_pattern_create_linear(from, y, to, y)
  local function stop(at, color)
    cairo_pattern_add_color_stop_rgba(pattern, at, color[1], color[2], color[3], look.alpha)
  end
  stop(0, look.color)
  stop(fade, look.center_color)
  stop(1 - fade, look.center_color)
  stop(1, look.color)
  cairo_set_source(cr, pattern)
  line(cr, from, to, y)
  cairo_pattern_destroy(pattern)

  plain()
  line(cr, x + seg.day_end - edge, x + seg.day_end, y)
  line(cr, x + seg.right_start, x + seg.right_end, y)
end

-- Bodies with a known angle, spread so that no two are closer than
-- min_spacing, in the order the theme lists them.
local function positions(theme, panel, seg, angles)
  local placed = {}
  for _, body in ipairs(theme.celestial.bodies) do
    if angles[body.key] then
      placed[#placed + 1] = { body = body, x = place(angles[body.key], seg) }
    end
  end

  local across = {}
  for i, p in ipairs(placed) do across[i] = p end
  table.sort(across, function(a, b) return a.x < b.x end)

  local spacing = panel.min_spacing * theme.scale
  local prev = nil
  for _, p in ipairs(across) do
    if prev and p.x - prev < spacing then p.x = prev + spacing end
    p.x = math.max(seg.left, math.min(seg.right_end, p.x))
    prev = p.x
  end
  return placed
end

function M.draw(cr, theme, panels, g)
  local panel = panels.celestial
  local look = theme.celestial
  local s = g.s
  local x = g.cx
  local y = g.top_rail.y + g.top_rail.h + (panels.top_row.title.y_offset + panel.y_offset) * s
  local seg = segments(panel, s)

  draw_line(cr, theme, panel, seg, x, y)

  local label = look.labels
  local gap = panel.label_gap * s
  draw.text_center_mid(cr, theme, x + seg.left - gap, y, "W", label.font, label.size, label.color, label.alpha)
  draw.text_center_mid(cr, theme, x + seg.right_end + gap, y, "E", label.font, label.size, label.color, label.alpha)

  for _, p in ipairs(positions(theme, panel, seg, model.angles())) do
    local body = p.body
    draw.text_center_mid(cr, theme, x + p.x, y + panel.body_y_offset * s, body.glyph,
      look.glyph_font, body.size, body.color, body.alpha)
  end
end

return M
