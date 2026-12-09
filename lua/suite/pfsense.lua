-- lua/suite/pfsense.lua
-- Router interface rates for the traffic meters, from the core `pfsense`
-- provider's ifaces.json (about one sample a second; core works out the rates).
-- No Cairo calls here.

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR")
    or (HOME .. "/.config/conky/gtex62-tri-hud-e")

local cache = dofile(SUITE_DIR .. "/lua/suite/cache.lua")
local flag  = dofile(SUITE_DIR .. "/lua/suite/core_flag.lua")

-- Matches [profiles] pfsense in the suite binding.
local IFACES = "/shared/pfsense/main_router/ifaces.json"

-- Older than this, a sample is treated as missing (SSH down, loop stopped).
local STALE_SEC = 10

-- The fast poller is an opt-in flag in core.toml.
local POLLING = flag("providers.pfsense", "ifaces")

local M = {}

-- Smoothed marker positions by interface and direction, and the time of the
-- sample each last moved on.
local smooth = {}

local function position(key, rate, stamp, max_mbps, gamma, alpha)
  if not rate then
    smooth[key] = nil
    return nil
  end
  local target = math.max(0, math.min(1, rate / max_mbps)) ^ gamma
  local s = smooth[key]
  if not s then
    s = { value = target, stamp = stamp }
    smooth[key] = s
  elseif stamp ~= s.stamp then
    s.value, s.stamp = alpha * target + (1 - alpha) * s.value, stamp
  end
  return s.value
end

-- spec is theme.traffic_meters. Returns the state ("ok", "off" if the poller or
-- the profile is switched off, "no_data" if nothing current) and one entry per
-- spec.groups: { in_mbps, out_mbps, in_at, out_at }, as seen by the router.
-- Anything unknown is nil.
function M.view(spec)
  local json = POLLING and cache.read(IFACES) or nil
  local state = cache.string(json, "state")
  local interfaces = state == "ok" and cache.object(json, "interfaces") or nil
  local now = os.time()

  local groups, current = {}, false
  for i, group in ipairs(spec.groups) do
    local body = cache.object(interfaces, group.iface)
    local stamp = cache.number(body, "fetched_at")
    if not stamp or now - stamp > STALE_SEC then body = nil end

    local out = {}
    for _, dir in ipairs({ "in", "out" }) do
      local bytes = cache.number(body, dir == "in" and "rate_ibytes_per_sec" or "rate_obytes_per_sec")
      local rate = bytes and bytes * 8 / 1e6
      out[dir .. "_mbps"] = rate
      out[dir .. "_at"] = position(group.iface .. "." .. dir, rate, stamp,
        group[dir .. "_max_mbps"], spec.gamma, spec.smoothing)
      current = current or rate ~= nil
    end
    groups[i] = out
  end

  if not POLLING or state == "disabled" then return "off", groups end
  return current and "ok" or "no_data", groups
end

return M
