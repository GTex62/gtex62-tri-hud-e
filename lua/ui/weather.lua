---@diagnostic disable: undefined-global
-- lua/ui/weather.lua
-- Current conditions (icon, temperature, humidity, city, sunrise and sunset)
-- and the forecast tiles.

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR")
    or (HOME .. "/.config/conky/gtex62-tri-hud-e")

local draw    = dofile(SUITE_DIR .. "/lua/ui/draw.lua")
local weather = dofile(SUITE_DIR .. "/lua/suite/weather.lua")
local orb     = dofile(SUITE_DIR .. "/lua/suite/orb.lua")

local ICONS_DIR = SUITE_DIR .. "/../gtex62-shared-assets/icons/"

local M = {}

local images = {} -- path -> surface, or false if it cannot be loaded

local function image(path)
  if images[path] == nil then
    images[path] = false
    local f = io.open(path, "rb")
    if f then
      f:close()
      local surface = cairo_image_surface_create_from_png(path)
      if cairo_surface_status(surface) == 0 then
        images[path] = surface
      else
        cairo_surface_destroy(surface)
      end
    end
  end
  return images[path]
end

-- The icon for a weather code, centered on (cx, cy). False if there is none.
local function draw_icon(cr, theme, code, cx, cy, size)
  local img = code and image(ICONS_DIR .. theme.weather.icon_set .. "/" .. code .. ".png")
  if not img then return false end
  local w, h = cairo_image_surface_get_width(img), cairo_image_surface_get_height(img)
  local k = size / math.max(w, h)
  cairo_save(cr)
  cairo_translate(cr, cx - w * k / 2, cy - h * k / 2)
  cairo_scale(cr, k, k)
  cairo_set_source_surface(cr, img, 0, 0)
  cairo_paint(cr)
  cairo_restore(cr)
  return true
end

local function centered(cr, theme, x, y, text, style)
  draw.text_center(cr, theme, x, y, text, style.font, style.size, style.color, style.alpha)
end

local function boxed(cr, theme, x, y, text, style)
  draw.text_box_center(cr, theme, x, y, text, style.font, style.size, style.color, style.alpha, style.bold)
end

local function draw_forecast(cr, theme, panel, x0, y0, days)
  local s = theme.scale
  local style = theme.weather.forecast
  local f = panel.forecast
  local tile_w, gap = f.tile_w * s, f.gap * s
  local left = x0 - (f.tiles * tile_w + (f.tiles - 1) * gap) / 2 + f.x * s
  local top = y0 + f.y * s

  for i, day in ipairs(days) do
    local cx = left + (i - 1) * (tile_w + gap) + tile_w / 2

    local dow_y = top + style.dow.size * s
    boxed(cr, theme, cx, dow_y, day.dow, style.dow)
    boxed(cr, theme, cx, dow_y + (style.date.size + f.date_gap) * s, day.date, style.date)

    local size = f.icon.size * s
    local icon_y = top + f.icon.y * s + size / 2
    if not draw_icon(cr, theme, day.icon, cx, icon_y, size) then
      local ring = style.missing_icon
      draw.set_color(cr, ring.color, ring.alpha)
      cairo_set_line_width(cr, ring.width)
      cairo_new_sub_path(cr)
      cairo_arc(cr, cx, icon_y, size / 2, 0, 2 * math.pi)
      cairo_stroke(cr)
    end

    local high_y = top + f.temps.y * s
    boxed(cr, theme, cx, high_y, day.high, style.high)
    boxed(cr, theme, cx, high_y + (style.high.size + f.temps.line_gap) * s, day.low, style.low)
  end
end

function M.draw(cr, theme, panels, g)
  local s = theme.scale
  local style, panel = theme.weather, panels.weather
  local data = weather.read(panel.forecast.tiles)
  local x0, y0 = g.cx + panel.x * s, g.cy + panel.y * s
  local function at(offset) return x0 + offset.x * s, y0 + offset.y * s end

  draw_forecast(cr, theme, panel, x0, y0, data.days)

  local divider = panel.divider
  local x, y = at(divider)
  draw.set_color(cr, style.divider.color, style.divider.alpha)
  cairo_set_line_width(cr, divider.width * s)
  cairo_move_to(cr, x, y)
  cairo_line_to(cr, x, y + divider.length * s)
  cairo_stroke(cr)

  local now = data.current
  x, y = at(panel.temp)
  centered(cr, theme, x, y, now.temp_text, style.temp)
  x, y = at(panel.humidity)
  centered(cr, theme, x, y, now.humidity_text, style.humidity)

  x, y = at(panel.city)
  centered(cr, theme, x, y, now.city, style.city)
  local rise, set = orb.sun_today()
  local sun_x, sun_y = x + panel.sun.x * s, y + panel.sun.y * s
  local function clock(ts) return ts and os.date("%H:%M", ts) or "--:--" end
  centered(cr, theme, sun_x, sun_y, "SR " .. clock(rise), style.sun)
  centered(cr, theme, sun_x, sun_y + (style.sun.size + panel.sun.line_gap) * s, "SS " .. clock(set), style.sun)

  x, y = at(panel.icon)
  draw_icon(cr, theme, now.icon, x, y, panel.icon.size * s)
end

return M
