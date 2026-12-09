-- lua/suite/system.lua
-- Readings for the system meters, from core's system domain: disk use, GPU and
-- video memory, CPU and RAM. A reading is nil when there is none. No Cairo
-- calls.

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR")
    or (HOME .. "/.config/conky/gtex62-tri-hud-e")

local cache = dofile(SUITE_DIR .. "/lua/suite/cache.lua")

-- Matches the suite binding: system = "local".
local SYSTEM  = "/shared/system/local"
local MAX_AGE = 60

local M = {}

-- Mount points currently in use. Core reports a disk that is not mounted with
-- the figures of the filesystem holding its empty folder.
local function mounted()
  local out = {}
  local f = io.open("/proc/mounts", "r")
  if not f then return out end
  for line in f:lines() do
    local path = line:match("^%S+%s+(%S+)")
    if path then
      out[path:gsub("\\(%d%d%d)", function(oct) return string.char(tonumber(oct, 8)) end)] = true
    end
  end
  f:close()
  return out
end

-- Percent used by core's disk label.
local function disks()
  local out = {}
  local json = cache.read(SYSTEM .. "/storage.json")
  local list = json and json:match('"filesystems"%s*:%s*(%b[])')
  local present = nil
  for disk in (list or ""):gmatch("%b{}") do
    local label = cache.string(disk, "label")
    local size = cache.number(disk, "size_bytes")
    local usable = label and size and size > 0
    if usable and cache.string(disk, "kind") ~= "swap" then
      present = present or mounted()
      usable = present[cache.string(disk, "mount")] == true
    end
    if usable then out[label] = cache.number(disk, "use_percent") end
  end
  return out
end

-- "Intel(R) Core(TM) i9-7940X CPU @ 3.10GHz" -> "7940X"
local function short_cpu(name)
  if not name then return nil end
  local upper = name:upper()
  local model = upper:match("I%d%-([A-Z0-9]+)")
  if model then return model end
  for _, word in ipairs({ "INTEL", "CORE", "%(TM%)", "%(R%)", "AMD", "RYZEN", "THREADRIPPER",
    "PROCESSOR", "CPU", "@.*", "%d+%-CORE", "%d+CORE", "[^A-Z0-9]" }) do
    upper = upper:gsub(word, "")
  end
  return upper ~= "" and upper or nil
end

-- "NVIDIA GeForce RTX 3080 Ti" -> "3080TI"
local function short_gpu(name)
  if not name then return nil end
  local upper = name:upper()
  for _, word in ipairs({ "NVIDIA", "GEFORCE", "RTX", "GTX", "%s+" }) do
    upper = upper:gsub(word, "")
  end
  return upper ~= "" and upper or nil
end

function M.view()
  local view = { disks = {} }
  if not cache.fresh(SYSTEM .. "/status.json", MAX_AGE) then return view end

  view.disks = disks()

  local json = cache.read(SYSTEM .. "/current.json")
  if not json then return view end

  local cpu = cache.object(json, "cpu")
  view.cpu_name = short_cpu(cache.string(cpu, "model"))
  view.cpu = cache.number(cpu, "usage_percent")

  -- "memory" names both RAM and, inside "gpu", video memory.
  local gpu = cache.object(json, "gpu")
  for block in json:gmatch('"memory"%s*:%s*(%b{})') do
    if block:find('"used_bytes"', 1, true) then view.ram = cache.number(block, "usage_percent") end
  end

  -- Without a GPU core leaves the model empty and the figures at zero.
  view.gpu_name = short_gpu(cache.string(gpu, "model"))
  if view.gpu_name then
    view.gpu = cache.number(gpu, "usage_percent")
    local vram = cache.object(gpu, "memory")
    local used, total = cache.number(vram, "used_mb"), cache.number(vram, "total_mb")
    if used and total and total > 0 then view.vram = math.floor(used / total * 100 + 0.5) end
  end

  return view
end

return M
