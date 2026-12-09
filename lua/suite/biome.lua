-- lua/suite/biome.lua
-- Solar readings from core's solar domain and today's typical pollen from the
-- shared pollen table. No Cairo calls.

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR")
    or (HOME .. "/.config/conky/gtex62-tri-hud-e")
local SHARED    = os.getenv("GTEX62_SHARED_ASSETS") or os.getenv("GTEX62_CONKY_SHARED_ASSETS")
    or (SUITE_DIR .. "/../gtex62-shared-assets")

local cache = dofile(SUITE_DIR .. "/lua/suite/cache.lua")

-- Matches the suite binding: solar = "home".
local DIR = "/shared/solar/home"
local MAX_AGE         = 3600     -- since core last ran
local WEATHER_MAX_AGE = 2 * 3600 -- the weather the readings are derived from

local SOLAR = { "UV", "VI", "IR", "CL", "RAD" }

local M = {}

-- Five levels from 0 to 1 (UV, visible, infrared, cloud, radiation); a nil
-- entry means no current reading. Core takes UV and radiation from Open-Meteo
-- and estimates them from the weather when that fails; the rest always come
-- from the weather.
function M.solar()
  local out = {}
  if not cache.fresh(DIR .. "/status.json", MAX_AGE) then return out end
  local json = cache.read(DIR .. "/current.json")
  local weather = cache.epoch(cache.string(json, "provider_updated_at"))
  local weather_ok = weather ~= nil and os.time() - weather <= WEATHER_MAX_AGE
  local open_meteo = cache.string(cache.object(json, "meta"), "uv_source") == "open-meteo"

  local norm = cache.object(json, "norm")
  for i, key in ipairs(SOLAR) do
    if weather_ok or (open_meteo and (key == "UV" or key == "RAD")) then
      out[i] = cache.number(norm, key)
    end
  end
  return out
end

local pollen = {} -- last read: { key, values }

local function read_table(path, day)
  local f = io.open(path, "r")
  if not f then return nil end
  local found
  for line in f:lines() do
    local d, tree, grass, weed, mold = line:match("^(%d+),([%d%.]+),([%d%.]+),([%d%.]+),([%d%.]+)")
    if d and tonumber(d) == day then
      found = { tree = tonumber(tree), grass = tonumber(grass), weed = tonumber(weed), mold = tonumber(mold) }
      break
    end
  end
  f:close()
  return found or {}
end

-- { tree, grass, weed, mold } from 0 to 100 for today, from the first of
-- `files` that exists. Names are relative to the shared pollen folder unless
-- absolute. Empty if there is no table.
function M.pollen(files)
  local day = math.min(os.date("*t").yday, 365) -- the table has no day 366
  local key = day .. " " .. table.concat(files, " ")
  if pollen.key == key then return pollen.values end

  local values
  for _, name in ipairs(files) do
    local path = name:sub(1, 1) == "/" and name or (SHARED .. "/data/pollen/" .. name)
    values = read_table(path, day)
    if values then break end
  end
  if not values then return {} end -- look again next time

  pollen = { key = key, values = values }
  return values
end

return M
