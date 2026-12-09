-- lua/suite/nexus.lua
-- Status phrases for the Nexus Array, from theme/nexus_array_phrases.csv:
-- id,diagnosis,remediation,severity,weight,enabled (no commas inside a field).
-- Decoration only; none of it reports real faults. No Cairo calls here.

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR")
    or (HOME .. "/.config/conky/gtex62-tri-hud-e")

local PATH = SUITE_DIR .. "/theme/nexus_array_phrases.csv"

local M = {}

local function load()
  local rows = {}
  local f = io.open(PATH, "r")
  if not f then return rows end
  for line in f:lines() do
    local fields = {}
    for field in (line .. ","):gmatch("([^,]*),") do
      fields[#fields + 1] = field:match("^%s*(.-)%s*$")
    end
    -- The header and comment lines have no "1" in the enabled column.
    if tonumber(fields[6]) == 1 and fields[1] ~= "" and fields[1]:sub(1, 1) ~= "#" then
      local weight = tonumber(fields[5]) or 1
      rows[#rows + 1] = {
        id = fields[1], diagnosis = fields[2], remediation = fields[3],
        weight = weight > 0 and weight or 1,
      }
    end
  end
  f:close()
  return rows
end

-- Weighted random choice, never the same phrase twice running.
local function pick(rows, last_id)
  local choices, total = {}, 0
  for _, row in ipairs(rows) do
    if row.id ~= last_id then
      choices[#choices + 1] = row
      total = total + row.weight
    end
  end
  if #choices == 0 then return rows[1] end
  local roll, sum = math.random() * total, 0
  for _, row in ipairs(choices) do
    sum = sum + row.weight
    if roll <= sum then return row end
  end
  return choices[#choices]
end

local current = {}

-- The phrase for a display cycle, or nil if the file has none. The file is read
-- once per cycle, so edits show without a restart.
function M.phrase(cycle)
  if current.cycle ~= cycle then
    current = { cycle = cycle, row = pick(load(), current.row and current.row.id) }
  end
  return current.row
end

return M
