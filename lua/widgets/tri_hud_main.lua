---@diagnostic disable: undefined-global, lowercase-global
-- lua/widgets/tri_hud_main.lua
-- Draw entrypoint for the main window, loaded by widgets/tri-hud-main.conky.conf.

require "cairo"

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR")
  or (HOME .. "/.config/conky/gtex62-tri-hud-e")

local frame, theme, panels

local function ensure_loaded()
  if frame ~= nil then return end
  theme  = dofile(SUITE_DIR .. "/theme/tri-hud-theme.lua")
  panels = dofile(SUITE_DIR .. "/theme/panels.lua")
  frame  = dofile(SUITE_DIR .. "/lua/ui/frame.lua")
end

function conky_draw_main()
  if conky_window == nil then return end
  ensure_loaded()

  local w = conky_window.width
  local h = conky_window.height
  local surface = cairo_xlib_surface_create(
    conky_window.display, conky_window.drawable, conky_window.visual, w, h)
  local cr = cairo_create(surface)

  frame.draw_main(cr, theme, panels, w, h)

  cairo_destroy(cr)
  cairo_surface_destroy(surface)
end
