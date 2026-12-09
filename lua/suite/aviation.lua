-- lua/suite/aviation.lua
-- Core's aviation domain: the station model's observation, parsed from a METAR,
-- and the METAR and TAF as wrapped lines of text. No Cairo calls.

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR")
    or (HOME .. "/.config/conky/gtex62-tri-hud-e")

local cache = dofile(SUITE_DIR .. "/lua/suite/cache.lua")

-- Matches the suite binding: aviation = "home".
local CURRENT = "/shared/aviation/home/current.json"

-- METARs come hourly or more often; one older than this is not shown.
local MAX_AGE = 2 * 3600

local HPA_PER_INHG = 33.8639

----------------------------------------------------------------
-- "WX Symbols" glyphs
----------------------------------------------------------------

-- Sky cover in eighths, 9 = obscured; "unknown" when no group is reported.
local CLOUD = {
  [0] = "\u{E03A}", [2] = "\u{E03C}", [4] = "\u{E03E}", [6] = "\u{E040}",
  [8] = "\u{E042}", [9] = "\u{E043}", unknown = "\u{E044}",
}

local COVER = { FEW = 2, SCT = 4, BKN = 6, OVC = 8 }
local CLEAR_SKY = { SKC = true, CLR = true, NSC = true, NCD = true, CAVOK = true }

-- Present weather: light, moderate, heavy.
local WEATHER = {
  thunder          = { "\u{E004}", "\u{E004}", "\u{E004}" },
  freezing_rain    = { "\u{E016}", "\u{E017}", "\u{E017}" },
  freezing_drizzle = { "\u{E00C}", "\u{E00D}", "\u{E00D}" },
  snow             = { "\u{E01A}", "\u{E01C}", "\u{E01E}" },
  ice_pellets      = { "\u{E01F}", "\u{E01F}", "\u{E01F}" },
  drizzle          = { "\u{E007}", "\u{E009}", "\u{E00B}" },
  showers          = { "\u{E020}", "\u{E021}", "\u{E022}" },
  rain             = { "\u{E011}", "\u{E013}", "\u{E015}" },
  fog              = { "\u{E003}", "\u{E003}", "\u{E003}" },
  smoke            = { "\u{E000}", "\u{E000}", "\u{E000}" },
  haze             = { "\u{E001}", "\u{E001}", "\u{E001}" },
}

local TENDENCY = { rising = "\u{E030}", steady = "\u{E031}", falling = "\u{E032}" }

local FRACTIONS = {
  ["1/8"] = "⅛", ["1/4"] = "¼", ["3/8"] = "⅜", ["1/2"] = "½",
  ["5/8"] = "⅝", ["3/4"] = "¾", ["7/8"] = "⅞",
}

-- The two-letter codes a weather group is built from.
local CODES = {}
for code in ([[MI PR BC DR BL SH TS FZ DZ RA SN SG IC PL GR GS UP BR FG FU VA
               DU SA HZ PY PO SQ FC SS DS]]):gmatch("%a%a") do
  CODES[code] = true
end

----------------------------------------------------------------
-- Parsing
----------------------------------------------------------------

-- Intensity and codes of a weather group. nil unless the whole token is made
-- of weather codes, so a station such as KSNA does not read as snow.
local function weather_group(tok)
  local intensity, body = tok:match("^([-+]?)(.*)$")
  body = body:gsub("^VC", "") -- in the vicinity
  if body == "" or #body % 2 ~= 0 then return nil end
  for code in body:gmatch("..") do
    if not CODES[code] then return nil end
  end
  return intensity, body
end

-- The lower rank wins when several groups are reported.
local function classify(body)
  local function has(code) return body:find(code, 1, true) ~= nil end
  if has("TS") then return 1, "thunder" end
  if has("FZ") and has("RA") then return 2, "freezing_rain" end
  if has("FZ") and has("DZ") then return 2, "freezing_drizzle" end
  if has("SN") then return 3, "snow" end
  if has("PL") then return 4, "ice_pellets" end
  if has("DZ") and not has("RA") then return 5, "drizzle" end
  if has("SH") then return 5, "showers" end
  if has("RA") then return 5, "rain" end
  if has("FG") then return 6, "fog" end
  if has("BR") then return 7, "fog" end
  if has("FU") then return 8, "smoke" end
  if has("HZ") then return 8, "haze" end
end

local function celsius(s)
  local v = tonumber((s:gsub("^M", "")))
  if s:sub(1, 1) == "M" then v = -v end
  return tostring(v)
end

-- Visibility in statute miles: text, or a whole part and a fraction glyph.
local function visibility(out, whole, value)
  if FRACTIONS[value] then
    out.vis_whole, out.vis_fraction = whole or "", FRACTIONS[value]
    return
  end
  local num, den = value:match("^(%d+)/(%d+)$")
  if num then
    local v = (tonumber(whole) or 0) + tonumber(num) / tonumber(den)
    value = string.format("%.2f", v):gsub("0+$", ""):gsub("%.$", ""):gsub("^0%.", ".")
  end
  out.vis = value
end

local function remark(out, tok)
  local slp = tok:match("^SLP(%d%d%d)$") -- sea-level pressure, tenths of hPa
  if slp then out.pressure_code = slp end

  local a, ppp = tok:match("^5([0-8])(%d%d%d)$") -- 3 h pressure tendency
  if a then
    a = tonumber(a)
    local sign, trend = "", "steady"
    if a <= 3 then
      sign, trend = "+", "rising"
    elseif a >= 5 then
      sign, trend = "-", "falling"
    end
    out.tendency = sign .. tonumber(ppp)
    out.tendency_glyph = TENDENCY[trend]
  end

  local precip = tok:match("^6(%d%d%d%d)$") -- 6 h precipitation, 0.01 inch
  if precip then
    out.precip = string.format("%.2f", tonumber(precip) / 100):gsub("^0%.", ".")
  elseif tok == "6////" then
    out.precip = "/"
  end
end

local function parse(metar)
  local out = {}
  local cover, clear, rank, altimeter
  local previous, in_remarks = nil, false

  for tok in metar:gmatch("%S+") do
    if tok == "RMK" then
      in_remarks = true
    elseif in_remarks then
      remark(out, tok)
    else
      if not out.wind_kt then
        local dir, speed = tok:match("^(%d%d%d)(%d+)G?%d*KT$")
        if dir then out.wind_dir, out.wind_kt = tonumber(dir), tonumber(speed) end
        local vrb = tok:match("^VRB(%d+)G?%d*KT$")
        if vrb then out.wind_variable, out.wind_kt = true, tonumber(vrb) end
      end

      local vis = tok:match("^(.+)SM$")
      if vis and not (out.vis or out.vis_fraction) then
        local whole = vis:match("^%d/%d$") and previous and previous:match("^%d+$")
        visibility(out, whole or nil, vis)
      end

      local t, d = tok:match("^(M?%d%d)/(M?%d%d)$")
      if t then out.temp, out.dew = celsius(t), celsius(d) end

      local a = tok:match("^A(%d%d%d%d)$") -- altimeter, 0.01 inHg
      if a then altimeter = tonumber(a) / 100 * HPA_PER_INHG end
      local q = tok:match("^Q(%d%d%d%d)$") -- altimeter, hPa
      if q then altimeter = tonumber(q) end

      -- The most covered layer wins; vertical visibility means obscured.
      if tok:match("^VV") or tok == "OVX" then cover = 9 end
      local layer = COVER[tok:sub(1, 3)]
      if layer then cover = math.max(cover or 0, layer) end
      if CLEAR_SKY[tok] then clear = true end

      local intensity, body = weather_group(tok)
      if body then
        local r, kind = classify(body)
        if r and (not rank or r < rank) then
          rank = r
          local level = intensity == "-" and 1 or intensity == "+" and 3 or 2
          out.weather_glyph = WEATHER[kind][level]
        end
      end
    end
    previous = tok
  end

  out.cloud_glyph = CLOUD[cover or (clear and 0) or "unknown"]

  local code = tonumber(out.pressure_code)
  if code then
    out.pressure_hpa = (code < 500 and 1000 or 900) + code / 10
  elseif altimeter then
    -- Without a sea-level pressure remark, the altimeter setting stands in.
    local tenths = math.floor(altimeter * 10 + 0.5)
    out.pressure_hpa = tenths / 10
    out.pressure_code = string.format("%03d", tenths % 1000)
  end
  if out.pressure_hpa then out.pressure_inhg = out.pressure_hpa / HPA_PER_INHG end
  return out
end

-- When the report was made, from its day-and-time group (UTC), else nil.
local function observed(metar)
  local day, hour, min = metar:match("%f[%S](%d%d)(%d%d)(%d%d)Z%f[%s\0]")
  if not day then return nil end
  local now = os.time()
  local t = os.date("!*t", now)
  local year, month = t.year, t.month
  local function stamp()
    return cache.epoch(string.format("%04d-%02d-%sT%s:%s:00Z", year, month, day, hour, min))
  end
  if stamp() > now + 3600 then -- a day number from last month
    month = month - 1
    if month == 0 then year, month = year - 1, 12 end
  end
  return stamp()
end

-- True until the end of a TAF's valid period ("0821/0924": day and hour, from
-- and to). False if the forecast has no issue time or period.
local function in_force(taf)
  local issued = observed(taf)
  local day, hour = taf:match("%f[%S]%d%d%d%d/(%d%d)(%d%d)%f[%s\0]")
  if not (issued and day) then return false end
  local t = os.date("!*t", issued)
  local year, month = t.year, t.month
  if tonumber(day) < t.day then -- ends next month
    month = month + 1
    if month == 13 then year, month = year + 1, 1 end
  end
  local ends = cache.epoch(string.format("%04d-%02d-%sT%s:00:00Z", year, month, day, hour))
  return os.time() <= ends
end

local function current_metar(metar)
  local stamp = observed(metar)
  return stamp ~= nil and os.time() - stamp <= MAX_AGE
end

-- A report field of current.json as stored, line breaks still escaped.
local function report(json, key)
  return cache.string(json, key) or ""
end

local function newest(raw)
  return raw:match("^(.-)\\n") or raw -- the newest report comes first
end

----------------------------------------------------------------
-- Text wrapping
----------------------------------------------------------------

-- Appends `text` to `lines`, broken at spaces. The first line of the block may
-- be `first` columns wide; later ones `rest`, behind `indent`.
local function wrap(lines, text, first, rest, indent)
  while text ~= "" do
    local width = #lines == 0 and first or rest
    local line, remainder = text, ""
    if #text > width then
      local cut
      for i = width, 2, -1 do
        if text:byte(i) == 32 then
          cut = i
          break
        end
      end
      if cut then
        line, remainder = text:sub(1, cut - 1), text:sub(cut + 1)
      else
        line, remainder = text:sub(1, width), text:sub(width + 1)
      end
    end
    lines[#lines + 1] = (#lines == 0 and "" or indent) .. line
    text = remainder:gsub("^%s+", "")
  end
end

-- At most `max` lines; "…" marks anything left off.
local function cap(lines, max)
  if #lines > max then
    while #lines > max do table.remove(lines) end
    lines[max] = lines[max] .. "…"
  end
  return lines
end

----------------------------------------------------------------
-- Read
----------------------------------------------------------------

local M = {}

-- The METAR as lines, remarks starting on their own. spec: columns, max_lines.
function M.metar_lines(spec)
  local metar = newest(report(cache.read(CURRENT), "metar_raw"))
  if not current_metar(metar) then return { "---" } end
  metar = metar:gsub("^METAR ", ""):gsub("^SPECI ", "")

  local lines = {}
  for part in metar:gsub(" RMK ", "\nRMK "):gmatch("[^\n]+") do
    wrap(lines, part, spec.columns, spec.columns, "")
  end
  return cap(lines, spec.max_lines)
end

-- The TAF as lines, a new one at each change group. spec: columns, indent,
-- max_lines.
function M.taf_lines(spec)
  local taf = report(cache.read(CURRENT), "taf_raw")
  taf = taf:gsub("\\[nrt]", " "):gsub("%s+", " "):gsub("^ ", ""):gsub("[ =]+$", "")
  if not in_force(taf) then return { "---" } end

  for _, group in ipairs({ "FM%d%d%d%d%d%d", "TEMPO", "PROB%d%d", "BECMG" }) do
    taf = taf:gsub(" (" .. group .. ")", "\n%1")
  end

  local lines = {}
  local indent = string.rep(" ", spec.indent)
  for group in taf:gmatch("[^\n]+") do
    wrap(lines, group, spec.columns, spec.columns - spec.indent, indent)
  end

  -- "TAF KXXX ..." reads "KXXX ...", and "TAF AMD KXXX" reads "KXXX AMD".
  lines[1] = lines[1]:gsub("^TAF ", ""):gsub("^AMD (%w%w%w%w) ", "%1 AMD ")
      :gsub("^COR (%w%w%w%w) ", "%1 COR ")
  return cap(lines, spec.max_lines)
end

-- station is core's configured station (nil if there is no data at all).
-- The other fields are nil when there is no current report or it lacks them.
function M.observation()
  local json = cache.read(CURRENT)
  local metar = newest(report(json, "station_model_raw"))
  local out = current_metar(metar) and parse(metar) or { cloud_glyph = CLOUD.unknown }
  out.station = cache.string(cache.object(json, "stations"), "station_model")
  return out
end

return M
