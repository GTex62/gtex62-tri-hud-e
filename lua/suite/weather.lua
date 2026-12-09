-- lua/suite/weather.lua
-- Current conditions and the daily forecast from core's weather domain.
-- No Cairo calls.

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR")
    or (HOME .. "/.config/conky/gtex62-tri-hud-e")

local cache = dofile(SUITE_DIR .. "/lua/suite/cache.lua")

-- Matches the suite binding: weather = "home".
local DIR = "/shared/weather/home"

-- How long after its last successful fetch each part is still shown.
local CURRENT_MAX_AGE  = 3600
local FORECAST_MAX_AGE = 12 * 3600

-- Today's peak temperature, kept across restarts (see today_high).
local PEAK_FILE = cache.root .. "/suites/tri-hud-e/wxr/day0.txt"

local NONE = "---"

local M = {}

local function whole(v)
  return v and math.floor(v + 0.5)
end

-- True if status.json says this part ("current" or "forecast") was fetched
-- within max_age seconds.
local function usable(status, part, max_age)
  local stamp = cache.epoch(cache.string(cache.object(status, part), "last_ok"))
  return stamp ~= nil and os.time() - stamp <= max_age
end

-- In daylight with nothing falling, cloud cover picks the icon.
local function current_icon(json)
  local code = cache.string(json, "icon")
  local wx, clouds = cache.number(json, "wx_code"), cache.number(json, "cloud_percent")
  if not (code and code:match("d$") and wx and wx >= 700 and clouds) then
    return code
  end
  if clouds <= 15 then return "01d" end
  if clouds <= 40 then return "02d" end
  if clouds <= 70 then return "03d" end
  return "04d"
end

local function current(status)
  local json = usable(status, "current", CURRENT_MAX_AGE) and cache.read(DIR .. "/current.json") or nil
  local temp = whole(cache.number(json, "temp_f"))
  local humidity = whole(cache.number(json, "humidity_pct"))
  return {
    city          = cache.string(cache.object(json, "location"), "name") or NONE,
    temp          = temp,
    temp_text     = temp and string.format("%d°", temp) or NONE,
    humidity_text = humidity and string.format("%d%%", humidity) or NONE,
    icon          = json and current_icon(json),
  }
end

-- Forecast days by date, or nil if core has no current forecast.
local function forecast_days(status)
  if not usable(status, "forecast", FORECAST_MAX_AGE) then return nil end
  local json = cache.read(DIR .. "/forecast_daily.json")
  local list = json and json:match('"days"%s*:%s*(%b[])')
  if not list then return nil end
  local days = {}
  for day in list:gmatch("%b{}") do
    local date = cache.string(day, "date")
    if date then
      days[date] = {
        high = cache.number(day, "high_f"),
        low  = cache.number(day, "low_f"),
        icon = cache.string(day, "icon"),
      }
    end
  end
  return days
end

local peak = {} -- { date, temp, reached }

local function load_peak(date)
  peak = { date = date, reached = false }
  local f = io.open(PEAK_FILE, "r")
  if not f then return end
  local saved, temp, reached = (f:read("*l") or ""):match("^(%S+) (%-?%d+) (%d)$")
  f:close()
  if saved == date then
    peak.temp, peak.reached = tonumber(temp), reached == "1"
  end
end

local function save_peak()
  local f = io.open(PEAK_FILE, "w")
  if not f then return end
  f:write(string.format("%s %d %d\n", peak.date, peak.temp, peak.reached and 1 or 0))
  f:close()
end

-- The forecast high for today only covers the hours still to come, so once the
-- day's peak has passed there is no high left to show: it reads "-".
local function today_high(date, high, temp)
  if peak.date ~= date then load_peak(date) end
  if not temp then return high and string.format("%.0f", high) or NONE end

  local before_temp, before_reached = peak.temp, peak.reached
  peak.temp = math.max(peak.temp or temp, temp)
  if high and high > peak.temp then peak.reached = false end
  if temp >= (high or peak.temp) then peak.reached = true end
  if peak.temp ~= before_temp or peak.reached ~= before_reached then save_peak() end

  if peak.reached and temp < peak.temp then return "-" end
  return string.format("%.0f", math.max(high or temp, temp))
end

-- { current = {...}, days = { {dow, date, high, low, icon}, ... } }, the days
-- running from today. Tiles are matched to forecast days by date.
function M.read(count)
  local status = cache.read(DIR .. "/status.json")
  local now = current(status)
  local forecast = forecast_days(status)

  local today = os.date("*t")
  local noon = os.time({ year = today.year, month = today.month, day = today.day, hour = 12 })

  local days = {}
  for i = 1, count do
    local ts = noon + (i - 1) * 86400
    local date = os.date("%Y-%m-%d", ts)
    local f = forecast and forecast[date] or {}
    local day = {
      dow  = os.date("%a", ts),
      date = os.date("%b %e", ts),
      high = f.high and string.format("%.0f", f.high) or NONE,
      low  = f.low and string.format("%.0f", f.low) or NONE,
      icon = f.icon,
    }
    if i == 1 then
      if forecast then day.high = today_high(date, f.high, now.temp) end
      -- During daylight today's icon follows the current conditions.
      if now.icon and (now.icon:match("d$") or not day.icon) then day.icon = now.icon end
    end
    days[i] = day
  end

  return { current = now, days = days }
end

return M
