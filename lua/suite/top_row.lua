-- lua/suite/top_row.lua
-- View model for the top row: address and machine readouts, title, clock,
-- CPU temperature and speed test. No Cairo calls.
--
-- A value is "---" when core has none, or when its provider has stopped:
-- an old address or temperature is worse than none.

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR")
    or (HOME .. "/.config/conky/gtex62-tri-hud-e")

local cache = dofile(SUITE_DIR .. "/lua/suite/cache.lua")

-- Profiles match the suite binding.
local SYSTEM       = "/shared/system/local"
local NETWORK      = "/shared/network/local"
local NET          = "/shared/net/local"
local TIME         = "/shared/time/local"
local CONNECTIVITY = "/shared/connectivity/default"

local HISTORY_FILE = cache.root .. "/suites/tri-hud-e/sys/cpu-temp.log"

local MISSING = "---"

local M = {}

----------------------------------------------------------------
-- Addresses
----------------------------------------------------------------
local function addresses(view, opts)
  local vars = cache.fresh(NET .. "/status.json", 180) and cache.vars(NET .. "/state.vars") or {}
  local interface = cache.fresh(NETWORK .. "/status.json", 60)
      and cache.object(cache.read(NETWORK .. "/current.json"), "interface") or nil

  local wan = vars.WAN_IP
  if wan == "-" or wan == "" then wan = nil end
  if opts.wan_ip_override ~= "" then wan = opts.wan_ip_override end

  view.wan_label = vars.VPN_STATE == "ON" and "VPN IP" or "WAN IP"
  view.wan_ip = wan or MISSING
  view.lan_ip = cache.string(interface, "lan_ip") or MISSING
  view.dns = cache.string(interface, "dns") or MISSING
end

----------------------------------------------------------------
-- Machine
----------------------------------------------------------------
local function machine(view, opts)
  local json = cache.fresh(SYSTEM .. "/status.json", 60)
      and cache.read(SYSTEM .. "/current.json") or nil
  local os_info = cache.object(json, "os")

  view.title = cache.string(os_info, "codename") or cache.string(os_info, "name") or "LINUX"
  view.title = view.title:upper()
  view.kernel = cache.string(cache.object(json, "kernel"), "release") or MISSING

  local board = cache.string(cache.object(json, "motherboard"), "name")
  for _, text in ipairs(opts.board_name_strip) do
    local from, to = (board or ""):find(text, 1, true)
    if from then board = board:sub(1, from - 1) .. board:sub(to + 1) end
  end
  view.board = board or MISSING

  -- Days since the root filesystem was made. Core gives 0 where unrecorded.
  local born = cache.number(os_info, "root_birth_ts")
  view.span = born and born > 0
      and string.format("SPAN %04d", math.max(0, (os.time() - born) // 86400))
      or "SPAN ----"

  local temp = cache.number(cache.object(json, "cpu"), "temperature_c")
  view.cpu_temp = temp and temp > 0 and math.floor(temp + 0.5) or nil
end

----------------------------------------------------------------
-- CPU temperature high and low over the last hour
----------------------------------------------------------------
local history = nil

local function load_history()
  local samples = {}
  local f = io.open(HISTORY_FILE, "r")
  if f then
    for line in f:lines() do
      local t, v = line:match("^(%d+)%s+([%d%.]+)")
      if t then samples[#samples + 1] = { t = tonumber(t), v = tonumber(v) } end
    end
    f:close()
  end
  return samples
end

local function save_history(samples)
  local f = io.open(HISTORY_FILE, "w")
  if not f then return end
  for _, s in ipairs(samples) do f:write(string.format("%d %.0f\n", s.t, s.v)) end
  f:close()
end

local function temp_range(view, opts)
  local now = os.time()
  history = history or load_history()
  while history[1] and now - history[1].t > opts.window do table.remove(history, 1) end

  local last = history[#history]
  if view.cpu_temp and (not last or now - last.t >= opts.interval) then
    history[#history + 1] = { t = now, v = view.cpu_temp }
    save_history(history)
  end

  for _, s in ipairs(history) do
    view.temp_high = math.max(view.temp_high or s.v, s.v)
    view.temp_low = math.min(view.temp_low or s.v, s.v)
  end
end

----------------------------------------------------------------
-- Clock
----------------------------------------------------------------
-- The running time is os.date, as in the other suites; the zone name and its
-- offset come from core's time domain so all suites agree.
local function clock(view)
  local block = cache.object(cache.read(TIME .. "/current.json"), "local")
  local zone = cache.string(block, "zone") or os.date("%Z")
  local minutes = cache.number(block, "offset_min")

  local offset
  if minutes then
    local sign = minutes < 0 and "-" or "+"
    local h, m = math.abs(minutes) // 60, math.abs(minutes) % 60
    offset = m == 0 and string.format("%s%d", sign, h) or string.format("%s%d:%02d", sign, h, m)
  end

  view.time = os.date("%H:%M")
  view.utc = "UTC " .. os.date("!%H:%M") .. " (" .. zone .. (offset and (" " .. offset) or "") .. ")"
  view.date = os.date("%Y.%m.%d")
end

----------------------------------------------------------------
-- Speed test
----------------------------------------------------------------
-- Core runs the test; this only reports its last result. A result older than
-- stale_days keeps its figure and age but loses the difference from baseline.
local function speed(view, opts)
  local result = cache.object(cache.read(CONNECTIVITY .. "/current.json"), "speedtest")
  local down = cache.number(result, "download_mbps")
  -- Age from the test's own time: core's age_days stands still if its
  -- provider stops.
  local ran = down and cache.epoch(cache.string(result, "timestamp"))
  local days = ran and math.max(0, (os.time() - ran) // 86400)
      or down and cache.number(result, "age_days")
  local delta = down and cache.number(result, "download_delta_mbps")

  view.speed = down and string.format("%d", down) or MISSING
  view.speed_age = days and string.format("%02d", days) or "--"
  view.speed_delta = delta and days and days <= opts.stale_days
      and string.format("%+04d", delta) or MISSING
end

----------------------------------------------------------------
-- opts: wan_ip_override, board_name_strip, window, interval, stale_days
function M.view(opts)
  local view = {}
  addresses(view, opts)
  machine(view, opts)
  temp_range(view, opts)
  clock(view)
  speed(view, opts)
  return view
end

return M
