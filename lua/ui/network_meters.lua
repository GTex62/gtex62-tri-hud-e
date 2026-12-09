---@diagnostic disable: undefined-global
-- lua/ui/network_meters.lua
-- Left of the top connector: LIVE traffic, internet PING and VLAN latency.

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR")
    or (HOME .. "/.config/conky/gtex62-tri-hud-e")

local meter = dofile(SUITE_DIR .. "/lua/ui/meter.lua")
local model = dofile(SUITE_DIR .. "/lua/suite/net.lua")

local M = {}

local function whole(v) return string.format("%03.0f", v) end

-- KiB/s, switching to MiB/s with one decimal from 1000.
local function rate(v)
  if v >= 1000 then return string.format("%.1f", v / 1024) end
  return whole(v)
end

function M.draw(cr, theme, panels, g)
  local s = theme.scale
  local panel = panels.network_meters
  local cfg = theme.network_meters
  local view = model.view()

  local pair_w = meter.pair_width(theme, panels)
  local x = g.top_conn.left_x - panel.right_gap * s - pair_w
  local y = g.top_conn.y + (g.top_conn.h - meter.height(theme, panels)) / 2 + panel.y_offset * s
  local step = pair_w + panel.spacing * s

  meter.pair(cr, theme, panels, x, y, {
    title = "LIVE",
    sides = {
      { caption = "DN", value = view.down, max = cfg.down_max_kib, format = rate },
      { caption = "UP", value = view.up, max = cfg.up_max_kib, format = rate },
    },
  })

  meter.pair(cr, theme, panels, x + step, y, {
    title = "PING",
    ramp  = cfg.ping.ramp,
    range = panel.ping_range,
    sides = {
      { caption = "8.8", value = view.ping_google, max = cfg.ping.max_ms, format = whole },
      { caption = "1.1", value = view.ping_cloudflare, max = cfg.ping.max_ms, format = whole },
    },
  })

  local levels = {}
  for i = 1, 5 do
    if view.vlan[i] then levels[i] = view.vlan[i] / cfg.vlan.max_ms end
  end
  meter.columns(cr, theme, panels, x + 2 * step, y, {
    title    = "VLAN",
    ramp     = cfg.vlan.ramp,
    captions = cfg.vlan.captions,
    levels   = levels,
  })
end

return M
