-- lua/suite/orb.lua
-- Where the sun, moon and planets sit on the sky line, from core's orb domain.
-- No Cairo calls.
--
-- Each body gets an angle: 0 = east (rising), 180 = west (setting), 180-360 =
-- below the horizon. The sun and moon move with time between rise and set,
-- because mapping their azimuth would drop a summer sunrise north of due east.
-- Planets use the azimuth angle (theta) that core computes.

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR")
    or (HOME .. "/.config/conky/gtex62-tri-hud-e")

local cache = dofile(SUITE_DIR .. "/lua/suite/cache.lua")

-- Matches the suite binding: orb = "home". Core refreshes it every minute.
local EPHEMERIS = "/shared/orb/home/ephemeris.vars"
local MAX_AGE   = 180

local PLANETS = { "MERCURY", "VENUS", "MARS", "JUPITER", "SATURN" }

local M = {}

-- 0..180 for how far through the time above the horizon, or 180..360 for how
-- far through the time below it.
local function arc(now, from, to, base)
  local p = (now - from) / math.max(1, to - from)
  return base + math.max(0, math.min(1, p)) * 180
end

local function by_time(now, rise, set, set_prev)
  if not (rise and set) then return nil end

  if set < rise then
    if now <= set then return arc(now, rise - 86400, set, 0) end
    if now <= rise then return arc(now, set, rise, 180) end
    return arc(now, rise, set + 86400, 0)
  end

  if now < rise then
    set_prev = set_prev or (set - 86400)
    if rise > set_prev then return arc(now, set_prev, rise, 180) end
    return nil
  end
  if now <= set then return arc(now, rise, set, 0) end
  return arc(now, set, rise + 86400, 180)
end

-- Today's sunrise and sunset (epoch seconds), each nil if core has none for
-- today. Core's RISE_TS and SET_TS move on to tomorrow once passed, so the one
-- dated today is picked from the previous, current and next times.
function M.sun_today()
  local vars = cache.vars(EPHEMERIS)
  local today = os.date("%Y-%m-%d")
  local function pick(event)
    for _, key in ipairs({ "SUN_PREV_" .. event .. "_TS", "SUN_" .. event .. "_TS", "SUN_NEXT_" .. event .. "_TS" }) do
      local ts = tonumber(vars[key])
      if ts and os.date("%Y-%m-%d", math.floor(ts)) == today then return math.floor(ts) end
    end
  end
  return pick("RISE"), pick("SET")
end

-- Angles by body name. Empty if core has no current data.
function M.angles()
  local vars = cache.vars(EPHEMERIS)
  local function num(key) return tonumber(vars[key]) end

  local now = os.time()
  local stamp = num("TS")
  if not stamp or now - stamp > MAX_AGE then return {} end

  local out = {}
  for _, body in ipairs({ "SUN", "MOON" }) do
    out[body] = by_time(now, num(body .. "_RISE_TS"), num(body .. "_SET_TS"), num(body .. "_SET_PREV_TS"))
        or num(body .. "_THETA")
  end
  for _, body in ipairs(PLANETS) do
    out[body] = num(body .. "_THETA")
  end
  return out
end

return M
