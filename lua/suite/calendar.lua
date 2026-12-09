-- lua/suite/calendar.lua
-- View model for the calendar strip: the days around today, nearby events,
-- month and season spans and the DST range. No Cairo calls.
--
-- Events, equinoxes, solstices and DST dates all come from core's calendar
-- events.json (its seasonal.json holds no dates). Without it there are no
-- events, seasons use fixed dates and DST is read from the system clock.

local HOME  = os.getenv("HOME") or ""
local CACHE = os.getenv("GTEX62_CACHE_DIR") or os.getenv("GTEX62_CONKY_CACHE_DIR")
    or (HOME .. "/.cache/gtex62-core")

-- Matches the suite binding: calendar = "local", orb = "home".
local EVENTS_PATH    = CACHE .. "/shared/calendar/local/events.json"
local EPHEMERIS_PATH = CACHE .. "/shared/orb/home/ephemeris.vars"

local RELOAD_SEC     = 60
local DAYS_EACH_SIDE = 15

local WEEKDAYS = { "S", "M", "T", "W", "T", "F", "S" }
local MONTHS   = { "JAN", "FEB", "MAR", "APR", "MAY", "JUN",
  "JUL", "AUG", "SEP", "OCT", "NOV", "DEC" }

local M = {}

----------------------------------------------------------------
-- Dates
----------------------------------------------------------------
local function noon(year, month, day)
  return os.time({ year = year, month = month, day = day, hour = 12 })
end

local function day_of_year(year, month, day)
  return os.date("*t", noon(year, month, day)).yday
end

-- Day of year of a "YYYY-MM-DD" string, or nil if it is not in `year`.
local function doy_in_year(ymd, year)
  local y, m, d = tostring(ymd):match("^(%d+)%-(%d+)%-(%d+)$")
  if tonumber(y) ~= year then return nil end
  return day_of_year(year, tonumber(m), tonumber(d))
end

----------------------------------------------------------------
-- Caches
----------------------------------------------------------------
local events = { list = {}, read_at = nil }

local function load_events(now)
  if events.read_at and now >= events.read_at and now - events.read_at < RELOAD_SEC then
    return events.list
  end
  events.read_at = now

  local p = io.popen(string.format(
    "jq -r '.events[]? | [.date, .name] | @tsv' %q 2>/dev/null", EVENTS_PATH))
  if not p then return events.list end
  local list = {}
  for line in p:lines() do
    local date, name = line:match("^(%d%d%d%d%-%d%d%-%d%d)\t(.+)$")
    if date then list[#list + 1] = { date = date, name = name } end
  end
  p:close()

  -- Keep the last good list if the file is missing or unreadable.
  if #list > 0 then events.list = list end
  return events.list
end

local southern = nil

local function in_southern_hemisphere()
  if southern ~= nil then return southern end
  local f = io.open(EPHEMERIS_PATH, "r")
  if not f then return false end
  for line in f:lines() do
    local lat = tonumber(line:match("^LAT%s*=%s*([%-%d%.]+)"))
    if lat then
      southern = lat < 0
      break
    end
  end
  f:close()
  return southern or false
end

local system_dst = {} -- per year

-- First and last DST changes the system clock makes in `year`.
local function system_dst_range(year)
  if system_dst[year] then return system_dst[year] end
  local range, prev = {}, nil
  for day = 1, 366 do
    local t = os.date("*t", noon(year, 1, day))
    if t.year ~= year then break end
    if prev ~= nil and t.isdst ~= prev then
      local key = t.isdst and "start_doy" or "end_doy"
      range[key] = range[key] or t.yday
    end
    prev = t.isdst
  end
  system_dst[year] = range
  return range
end

----------------------------------------------------------------
-- Spans
----------------------------------------------------------------
-- Season names by the astronomical moment that starts them.
local function season_spans(list, year)
  local found = {}
  for _, e in ipairs(list) do
    local doy = doy_in_year(e.date, year)
    if doy then found[e.name] = doy end
  end
  local mar = found["Vernal Equinox"] or day_of_year(year, 3, 20)
  local jun = found["Summer Solstice"] or day_of_year(year, 6, 21)
  local sep = found["Autumnal Equinox"] or day_of_year(year, 9, 22)
  local dec = found["Winter Solstice"] or day_of_year(year, 12, 21)

  local names = in_southern_hemisphere()
      and { "summer", "autumn", "winter", "spring" }
      or { "winter", "spring", "summer", "autumn" }

  local spans = {
    { start_doy = dec, end_doy = mar },
    { start_doy = mar, end_doy = jun },
    { start_doy = jun, end_doy = sep },
    { start_doy = sep, end_doy = dec },
  }
  for i, span in ipairs(spans) do
    span.key = names[i]
    span.label = names[i]:upper()
  end

  local dst = {}
  if found["DST Start"] and found["DST End"] then
    dst.start_doy, dst.end_doy = found["DST Start"], found["DST End"]
  else
    local sys = system_dst_range(year)
    dst.start_doy = found["DST Start"] or sys.start_doy
    dst.end_doy = found["DST End"] or sys.end_doy
  end
  if not (dst.start_doy and dst.end_doy) then dst = nil end

  return spans, dst
end

----------------------------------------------------------------
-- View
----------------------------------------------------------------
-- opts: window_days and switch_hour for event notes, max_past and max_next
-- (0 = no limit).
function M.view(opts)
  local now = os.time()
  local today = os.date("*t", now)
  local year = today.year
  local list = load_events(now)

  local view = {
    year_days = os.date("*t", noon(year, 12, 31)).yday,
    today_doy = today.yday,
  }

  -- Events within window_days either side of now. An event moves from the
  -- upcoming side to the past side at switch_hour on its day.
  local window = math.abs(opts.window_days) * 86400
  local past, upcoming, marked = {}, {}, {}
  for _, e in ipairs(list) do
    local y, m, d = e.date:match("^(%d+)%-(%d+)%-(%d+)$")
    local ts = os.time({ year = tonumber(y), month = tonumber(m), day = tonumber(d), hour = opts.switch_hour })
    if ts and now >= ts - window and now <= ts + window then
      marked[e.date] = true
      local side = now < ts and upcoming or past
      side[#side + 1] = { ts = ts, name = e.name }
    end
  end
  table.sort(upcoming, function(a, b) return a.ts < b.ts end)
  table.sort(past, function(a, b) return a.ts > b.ts end)

  local function names(side, max)
    local out = {}
    for i, e in ipairs(side) do
      if max > 0 and i > max then break end
      out[#out + 1] = e.name
    end
    return out
  end
  view.past_events = names(past, opts.max_past)
  view.next_events = names(upcoming, opts.max_next)

  -- Day strip, today in the middle.
  view.days = {}
  local base = noon(year, today.month, today.day)
  for offset = -DAYS_EACH_SIDE, DAYS_EACH_SIDE do
    local t = os.date("*t", base + offset * 86400)
    view.days[#view.days + 1] = {
      letter  = WEEKDAYS[t.wday],
      number  = string.format("%02d", t.day),
      weekend = t.wday == 1 or t.wday == 7,
      today   = offset == 0,
      event   = marked[string.format("%04d-%02d-%02d", t.year, t.month, t.day)] == true,
    }
  end

  view.months = {}
  for m = 1, 12 do
    view.months[m] = {
      label     = MONTHS[m],
      start_doy = day_of_year(year, m, 1),
      end_doy   = m < 12 and day_of_year(year, m + 1, 1) or view.year_days + 1,
      current   = m == today.month,
    }
  end

  view.seasons, view.dst = season_spans(list, year)

  for _, span in ipairs(view.seasons) do
    local d, a, b = view.today_doy, span.start_doy, span.end_doy
    if (a <= b and d >= a and d < b) or (a > b and (d >= a or d < b)) then
      view.season = span
    end
  end

  return view
end

return M
