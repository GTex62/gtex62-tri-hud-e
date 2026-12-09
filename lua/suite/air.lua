-- lua/suite/air.lua
-- Air quality from core's air domain. No Cairo calls.

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR")
    or (HOME .. "/.config/conky/gtex62-tri-hud-e")

local cache = dofile(SUITE_DIR .. "/lua/suite/cache.lua")

-- Matches the suite binding: air = "home". Core refreshes it every 15 minutes.
local DIR = "/shared/air/home"
local MAX_AGE        = 3600     -- since core last ran
local MODEL_MAX_AGE  = 3 * 3600 -- OpenWeather's hourly estimate
local AIRNOW_MAX_AGE = 2 * 3600 -- AirNow's index, as core limits its readings

local POLLUTANTS = { "pm2_5", "pm10", "o3", "no2", "so2", "co", "nh3" }

-- OpenWeather's 1-5 index on the 0-500 scale.
local MODEL_AQI = { 50, 100, 150, 200, 300 }

local M = {}

local function recent(ts, max_age)
  return ts ~= nil and os.time() - ts <= max_age
end

-- Air quality index category for a value on the 0-500 scale.
local function category(aqi)
  if aqi >= 301 then return "hazardous" end
  if aqi >= 201 then return "very_unhealthy" end
  if aqi >= 151 then return "unhealthy" end
  if aqi >= 101 then return "usg" end
  if aqi >= 51 then return "moderate" end
  return "good"
end

-- { values = by pollutant, airnow = true where the value is AirNow's,
--   aqi = category name or nil }. Empty tables if core has no current data.
function M.read()
  local out = { values = {}, airnow = {} }
  if not cache.fresh(DIR .. "/status.json", MAX_AGE) then return out end
  local json = cache.read(DIR .. "/current.json")

  local selected = cache.object(json, "selected")
  local model = cache.object(json, "openweather")
  local airnow = cache.object(json, "airnow")
  local monitored = cache.object(airnow, "values")
  local model_ok = recent(cache.number(model, "observed_ts"), MODEL_MAX_AGE)

  -- Core's selected values are the model's with AirNow's laid over them.
  for _, key in ipairs(POLLUTANTS) do
    local from_airnow = cache.number(monitored, key) ~= nil
    if from_airnow or model_ok then
      out.values[key] = cache.number(selected, key)
      out.airnow[key] = from_airnow
    end
  end

  -- AirNow's own index if it has a recent one, else the model's.
  local aqi = cache.number(airnow, "aqi")
  if not (aqi and recent(cache.number(airnow, "aqi_ts"), AIRNOW_MAX_AGE)) then
    aqi = model_ok and MODEL_AQI[cache.number(model, "aqi")] or nil
  end
  out.aqi = aqi and category(aqi)
  return out
end

return M
