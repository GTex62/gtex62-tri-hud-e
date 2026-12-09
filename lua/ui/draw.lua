---@diagnostic disable: undefined-global
-- lua/ui/draw.lua
-- Cairo helpers shared by the panels. Text helpers apply the per-family size
-- and baseline corrections in theme.font_profiles and scale with theme.scale.

local M = {}

function M.set_color(cr, color, alpha)
  cairo_set_source_rgba(cr, color[1], color[2], color[3], alpha or color[4] or 1.0)
end

function M.rounded_rect(cr, x, y, w, h, r)
  local radius = math.max(0, math.min(r, math.min(w, h) / 2))
  if radius == 0 then
    cairo_rectangle(cr, x, y, w, h)
    return
  end
  cairo_new_sub_path(cr)
  cairo_arc(cr, x + w - radius, y + radius, radius, -math.pi / 2, 0)
  cairo_arc(cr, x + w - radius, y + h - radius, radius, 0, math.pi / 2)
  cairo_arc(cr, x + radius, y + h - radius, radius, math.pi / 2, math.pi)
  cairo_arc(cr, x + radius, y + radius, radius, math.pi, 1.5 * math.pi)
  cairo_close_path(cr)
end

-- Filled right triangle: right angle at (x, y), legs of length dx and dy.
-- The signs of dx and dy give the direction. Uses the current source color.
function M.corner(cr, x, y, dx, dy)
  cairo_move_to(cr, x, y)
  cairo_line_to(cr, x + dx, y)
  cairo_line_to(cr, x, y + dy)
  cairo_close_path(cr)
  cairo_fill(cr)
end

-- Filled dot in the current source color.
function M.dot(cr, x, y, r)
  if r <= 0 then return end
  cairo_new_sub_path(cr)
  cairo_arc(cr, x, y, r, 0, 2 * math.pi)
  cairo_fill(cr)
end

local function profile_for(theme, font)
  local family = tostring(font):match("^%s*([^:]-)%s*:") or font
  return theme.font_profiles and theme.font_profiles[family]
end

-- Select font and color; returns the baseline correction.
local function prepare(cr, theme, font, size, color, alpha, bold)
  local profile = profile_for(theme, font)
  local s = theme.scale
  M.set_color(cr, color, alpha)
  cairo_select_font_face(cr, font, CAIRO_FONT_SLANT_NORMAL,
    bold and CAIRO_FONT_WEIGHT_BOLD or CAIRO_FONT_WEIGHT_NORMAL)
  cairo_set_font_size(cr, size * s * ((profile and profile.size_scale) or 1.0))
  return ((profile and profile.y_offset) or 0) * s
end

local function extents(cr, text)
  local ext = cairo_text_extents_t:create()
  cairo_text_extents(cr, text, ext)
  return ext
end

-- The pixel size a font is drawn at.
function M.font_size(theme, font, size)
  local profile = profile_for(theme, font)
  return size * theme.scale * ((profile and profile.size_scale) or 1.0)
end

-- Vertical middle of the ink of text drawn with its baseline at y.
-- Changes the selected font; the source color is kept.
function M.ink_middle(cr, theme, y, text, font, size)
  local profile = profile_for(theme, font)
  local s = theme.scale
  cairo_select_font_face(cr, font, CAIRO_FONT_SLANT_NORMAL, CAIRO_FONT_WEIGHT_NORMAL)
  cairo_set_font_size(cr, size * s * ((profile and profile.size_scale) or 1.0))
  local ext = extents(cr, text)
  return y + ((profile and profile.y_offset) or 0) * s + ext.y_bearing + ext.height / 2
end

-- Left and right edges of the ink of text centered on x.
-- Changes the selected font.
function M.ink_span(cr, theme, x, text, font, size)
  local profile = profile_for(theme, font)
  cairo_select_font_face(cr, font, CAIRO_FONT_SLANT_NORMAL, CAIRO_FONT_WEIGHT_NORMAL)
  cairo_set_font_size(cr, size * theme.scale * ((profile and profile.size_scale) or 1.0))
  local ext = extents(cr, text)
  local left = x - (ext.width / 2 + ext.x_bearing)
  return left, left + ext.width
end

-- y is the baseline.
function M.text_left(cr, theme, x, y, text, font, size, color, alpha)
  if text == nil or text == "" then return end
  local dy = prepare(cr, theme, font, size, color, alpha)
  cairo_move_to(cr, x, y + dy)
  cairo_show_text(cr, text)
end

-- y is the baseline.
function M.text_right(cr, theme, x, y, text, font, size, color, alpha)
  if text == nil or text == "" then return end
  local dy = prepare(cr, theme, font, size, color, alpha)
  local ext = extents(cr, text)
  cairo_move_to(cr, x - (ext.width + ext.x_bearing), y + dy)
  cairo_show_text(cr, text)
end

-- y is the baseline.
function M.text_center(cr, theme, x, y, text, font, size, color, alpha)
  if text == nil or text == "" then return end
  local dy = prepare(cr, theme, font, size, color, alpha)
  local ext = extents(cr, text)
  cairo_move_to(cr, x - (ext.width / 2 + ext.x_bearing), y + dy)
  cairo_show_text(cr, text)
end

-- y is the middle of the text: the baseline sits half the ink height below it.
function M.text_center_mid(cr, theme, x, y, text, font, size, color, alpha)
  if text == nil or text == "" then return end
  local dy = prepare(cr, theme, font, size, color, alpha)
  local ext = extents(cr, text)
  cairo_move_to(cr, x - (ext.width / 2 + ext.x_bearing), y + dy + (ext.height / 2))
  cairo_show_text(cr, text)
end

-- x is where the text starts; y is the middle of its ink.
function M.text_box_left(cr, theme, x, y, text, font, size, color, alpha)
  if text == nil or text == "" then return end
  local dy = prepare(cr, theme, font, size, color, alpha)
  local ext = extents(cr, text)
  cairo_move_to(cr, x, y + dy - ext.height / 2 - ext.y_bearing)
  cairo_show_text(cr, text)
end

-- x is the right edge of the ink; y is its middle.
function M.text_box_right(cr, theme, x, y, text, font, size, color, alpha)
  if text == nil or text == "" then return end
  local dy = prepare(cr, theme, font, size, color, alpha)
  local ext = extents(cr, text)
  cairo_move_to(cr, x - (ext.width + ext.x_bearing), y + dy - ext.height / 2 - ext.y_bearing)
  cairo_show_text(cr, text)
end

-- Left and right edges of the ink, measured from where the text starts.
-- Changes the selected font.
function M.ink_edges(cr, theme, text, font, size)
  if text == nil or text == "" then return 0, 0 end
  local profile = profile_for(theme, font)
  cairo_select_font_face(cr, font, CAIRO_FONT_SLANT_NORMAL, CAIRO_FONT_WEIGHT_NORMAL)
  cairo_set_font_size(cr, size * theme.scale * ((profile and profile.size_scale) or 1.0))
  local ext = extents(cr, text)
  return ext.x_bearing, ext.x_bearing + ext.width
end

-- (x, y) is the center of the ink.
function M.text_box_center(cr, theme, x, y, text, font, size, color, alpha, bold)
  if text == nil or text == "" then return end
  local dy = prepare(cr, theme, font, size, color, alpha, bold)
  local ext = extents(cr, text)
  cairo_move_to(cr, x - ext.width / 2 - ext.x_bearing, y + dy - ext.height / 2 - ext.y_bearing)
  cairo_show_text(cr, text)
end

return M
