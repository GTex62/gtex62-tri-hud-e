---@diagnostic disable: undefined-global
-- lua/suite/net.lua
-- Readings for the network meters: live traffic, internet ping and VLAN
-- latency. A reading is nil when there is none. No Cairo calls.
--
-- Pings come from core's net domain. Live traffic stays on Conky's own
-- ${downspeedf} and ${upspeedf}, as in the other suites, on the interface core
-- names.

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR")
    or (HOME .. "/.config/conky/gtex62-tri-hud-e")

local cache = dofile(SUITE_DIR .. "/lua/suite/cache.lua")

-- Matches the suite binding: net = "local".
local NET     = "/shared/net/local"
local MAX_AGE = 180

local M = {}

-- KiB per second, or nil.
local function speed(variable, iface)
  if type(conky_parse) ~= "function" then return nil end
  return tonumber(conky_parse("${" .. variable .. " " .. iface .. "}"))
end

function M.view()
  local view = { vlan = {} }
  local vars = cache.vars(NET .. "/state.vars")

  local iface = vars.IFACE and vars.IFACE:match("^[%w%._:%-]+$")
  if iface then
    view.down = speed("downspeedf", iface)
    view.up = speed("upspeedf", iface)
  end

  if not cache.fresh(NET .. "/status.json", MAX_AGE) then return view end

  view.ping_google = tonumber(vars.GOOGLE_8888_MS)
  view.ping_cloudflare = tonumber(vars.CF_1111_MS)

  -- One row per VLAN gateway, in the configured order: host, ratio, ms.
  local row = 0
  for line in (cache.read(NET .. "/vlan.tsv") or ""):gmatch("[^\r\n]+") do
    row = row + 1
    view.vlan[row] = tonumber(line:match("^[^\t]*\t[^\t]*\t([^\t]*)$"))
  end
  return view
end

return M
