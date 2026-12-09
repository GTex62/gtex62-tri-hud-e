---@diagnostic disable: undefined-global
-- lua/ui/frame.lua
-- Cairo renderer for the main window: background, chassis, then the panels.

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR")
    or (HOME .. "/.config/conky/gtex62-tri-hud-e")

local draw    = dofile(SUITE_DIR .. "/lua/ui/draw.lua")
local chassis = dofile(SUITE_DIR .. "/lua/ui/chassis.lua")
local calendar = dofile(SUITE_DIR .. "/lua/ui/calendar.lua")
local top_row = dofile(SUITE_DIR .. "/lua/ui/top_row.lua")
local celestial = dofile(SUITE_DIR .. "/lua/ui/celestial.lua")
local network_meters = dofile(SUITE_DIR .. "/lua/ui/network_meters.lua")
local system_meters = dofile(SUITE_DIR .. "/lua/ui/system_meters.lua")
local weather = dofile(SUITE_DIR .. "/lua/ui/weather.lua")
local station_model = dofile(SUITE_DIR .. "/lua/ui/station_model.lua")
local metar_taf = dofile(SUITE_DIR .. "/lua/ui/metar_taf.lua")
local atmos = dofile(SUITE_DIR .. "/lua/ui/atmos.lua")
local biome = dofile(SUITE_DIR .. "/lua/ui/biome.lua")
local traffic_meters = dofile(SUITE_DIR .. "/lua/ui/traffic_meters.lua")
local ap_pulse_nodes = dofile(SUITE_DIR .. "/lua/ui/ap_pulse_nodes.lua")
local nexus_array = dofile(SUITE_DIR .. "/lua/ui/nexus_array.lua")

local M = {}

local function draw_background(cr, theme, w, h)
  local bg = theme.background
  if not bg.enabled then return end
  local s = theme.scale
  draw.rounded_rect(cr, 0, 0, w, h, bg.radius * s)
  draw.set_color(cr, bg.fill_color, bg.fill_alpha)
  cairo_fill_preserve(cr)
  draw.set_color(cr, bg.stroke_color, bg.stroke_alpha)
  cairo_set_line_width(cr, bg.stroke_width * s)
  cairo_stroke(cr)
end

function M.draw_main(cr, theme, panels, w, h)
  draw_background(cr, theme, w, h)
  local g = chassis.geometry(theme, panels, w, h)
  chassis.draw(cr, theme, panels, g)
  calendar.draw(cr, theme, panels, g)
  top_row.draw(cr, theme, panels, g)
  celestial.draw(cr, theme, panels, g)
  network_meters.draw(cr, theme, panels, g)
  system_meters.draw(cr, theme, panels, g)
  weather.draw(cr, theme, panels, g)
  station_model.draw(cr, theme, panels, g)
  metar_taf.draw(cr, theme, panels, g)
  if g.bottom.atmos then
    atmos.draw(cr, theme, panels, g)
    biome.draw(cr, theme, panels, g)
    traffic_meters.draw(cr, theme, panels, g)
  else
    ap_pulse_nodes.draw(cr, theme, panels, g)
    nexus_array.draw(cr, theme, panels, g)
  end
end

return M
