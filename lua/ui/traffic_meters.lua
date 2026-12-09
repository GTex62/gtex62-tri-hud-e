---@diagnostic disable: undefined-global
-- lua/ui/traffic_meters.lua
-- Bottom center: one meter pair per router interface.

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR")
    or (HOME .. "/.config/conky/gtex62-tri-hud-e")

local meter = dofile(SUITE_DIR .. "/lua/ui/meter.lua")
local model = dofile(SUITE_DIR .. "/lua/suite/pfsense.lua")

local M = {}

-- Mbit/s in three or four characters; Gbit/s with one decimal from 1000.
local function format_mbps(v, decimal_below)
  if v == 0 then return "000" end
  if v < 0.01 then return ".01" end
  if v < 1 then return (string.format("%.2f", v):gsub("^0", "")) end
  if v < decimal_below then return string.format("%.1f", v) end
  if v >= 1000 then return string.format("%.1f", v / 1000) end
  return string.format("%03.0f", v)
end

function M.draw(cr, theme, panels, g)
  local s = theme.scale
  local panel = panels.traffic_meters
  local cfg = theme.traffic_meters
  local state, data = model.view(cfg)

  local pair_w = meter.pair_width(theme, panels)
  local count = #cfg.groups
  local x = g.cx - (count * pair_w + (count - 1) * panel.spacing * s) / 2
  local y = g.cy + panel.y * s

  for i, group in ipairs(cfg.groups) do
    local d = data[i]
    local sides = {}
    for j, dir in ipairs({ "in", "out" }) do
      local rate = d[dir .. "_mbps"]
      sides[j] = {
        caption = cfg.captions[j],
        -- The marker follows the smoothed position; the number is the latest rate.
        value  = d[dir .. "_at"],
        max    = 1,
        format = function() return format_mbps(rate, cfg.decimal_below_mbps) end,
        empty  = state == "off" and "OFF" or nil,
      }
    end
    meter.pair(cr, theme, panels, x + (i - 1) * (pair_w + panel.spacing * s), y,
      { title = group.title, sides = sides })
  end
end

return M
