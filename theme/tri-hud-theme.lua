-- tri-hud-theme.lua
-- Suite-wide settings: active palette and mode, fonts, monitor, scale and the
-- chassis look. Per-panel settings are added as each panel is ported.

local HOME             = os.getenv("HOME") or ""
local CORE_DIR         = os.getenv("GTEX62_CORE_DIR")
    or os.getenv("GTEX62_CONKY_ENGINE_DIR")
    or (HOME .. "/.config/conky/gtex62-core")
local SUITE_DIR        = os.getenv("CONKY_SUITE_DIR")
    or (HOME .. "/.config/conky/gtex62-tri-hud-e")

local catalog          = dofile(SUITE_DIR .. "/theme/tri-hud-palettes.lua")

----------------------------------------------------------------
-- Fonts
----------------------------------------------------------------
-- Detection is core's; which families this suite prefers and falls back to is
-- decided here. Without the core module every role uses its open fallback.
local ok, font_runtime = pcall(dofile, CORE_DIR .. "/lua/runtime/fonts.lua")

local function pick_font(preferred, fallback)
  if ok and type(font_runtime) == "table" then
    return font_runtime.pick_font(preferred, fallback)
  end
  return fallback
end

-- Commercial families, not redistributable; used only if installed.
local PRO_SQUARE_EXT = { "Eurostile LT Std Ext Two" }
local PRO_SQUARE_STD = { "Eurostile LT Std" }
local PRO_CONDENSED  = { "Berthold City Light", "Berthold City" }
local OCR            = { "OCRA", "OCRABold", "OCRACondensed", "OCRAItalic" }

local theme          = {}

----------------------------------------------------------------
-- Machine and launch choices
----------------------------------------------------------------
-- 0 = primary monitor, 1 = secondary. The repository ships 0.
theme.monitor_head   = 0
theme.scale          = 1.0

-- Set wan_ip to a placeholder before taking a screenshot to share, then back to "".
theme.screenshot     = { wan_ip = "" }

local palette        = catalog.get_palette(
  os.getenv("CONKY_TRI_HUD_PALETTE") or catalog.default_tone_palette,
  os.getenv("CONKY_TRI_HUD_MODE") or catalog.default_tone_mode)

theme.palette        = palette
theme.tones          = palette.tones
theme.roles          = palette.roles
theme.semantic       = palette.semantic
theme.domain         = palette.domain

theme.fonts          = {
  title            = pick_font(PRO_SQUARE_EXT, "Orbitron Black"),
  title_b          = pick_font(PRO_SQUARE_EXT, "Roboto Condensed Black"),
  label            = pick_font(PRO_CONDENSED, "Rajdhani"),
  value            = pick_font(PRO_SQUARE_EXT, "Exo 2"),
  value_b          = pick_font(PRO_CONDENSED, "Exo 2"),
  value_c          = pick_font(PRO_SQUARE_STD, "Exo 2"),
  value_mono       = pick_font(OCR, "OCRA"),
  subtle           = pick_font(PRO_CONDENSED, "Exo 2 Light"),
  accent           = pick_font(PRO_SQUARE_EXT, "Orbitron SemiBold"),
  accent_bold      = pick_font(PRO_SQUARE_EXT, "Orbitron Bold"),
  accent_black     = pick_font(PRO_SQUARE_EXT, "Orbitron Black"),
  accent_extrabold = pick_font(PRO_SQUARE_EXT, "Orbitron ExtraBold"),
  mono             = pick_font(OCR, "OCRA"),
  regular          = pick_font(PRO_SQUARE_STD, "Exo 2"),
}

-- Size and baseline corrections for the fallback families.
-- y_offset is in pixels at scale 1.0.
theme.font_profiles  = {
  ["Rajdhani Medium"]        = { y_offset = 0, size_scale = 1.10 },
  ["Roboto Condensed Black"] = { y_offset = 0, size_scale = 1.10 },
  ["Rajdhani"]               = { y_offset = 0, size_scale = 1.10 },
  ["Exo 2"]                  = { y_offset = 0, size_scale = 1.10 },
  ["Exo 2 Light"]            = { y_offset = 0, size_scale = 1.10 },
  ["Orbitron SemiBold"]      = { y_offset = 0, size_scale = 1.10 },
  ["Orbitron Bold"]          = { y_offset = 0, size_scale = 1.10 },
  ["Orbitron Black"]         = { y_offset = 0, size_scale = 1.10 },
  ["Orbitron ExtraBold"]     = { y_offset = 0, size_scale = 1.10 },
}

----------------------------------------------------------------
-- Chassis
----------------------------------------------------------------
theme.background     = {
  enabled      = true,
  radius       = 40,
  fill_color   = theme.roles.bg_fill,
  fill_alpha   = 1.0,
  stroke_color = theme.roles.bg_border,
  stroke_alpha = 0.70,
  stroke_width = 6,
}

theme.chassis        = {
  stroke_thick          = 18,
  stroke_thicker        = 28,
  stroke_color          = theme.roles.chassis,
  stroke_alpha          = 0.95,
  corner_small          = 14,
  corner_large          = 50,
  accent_line_thickness = 2,
  accent_line_gap       = 4,
}

-- Rail labels (positions are in panels.lua).
theme.rails          = {
  font        = theme.fonts.title,
  size        = 21,
  color       = theme.roles.text_primary,
  alpha       = 1.0,
  atmos_color = theme.tones.tone4,
  text        = {
    network       = "NETWORK",
    system        = "SYSTEM",
    environmental = "ENVIRONMENTAL",
    station       = "STATION MODEL",
    metar         = "METAR",
    taf           = "TAF",
    access        = "AP PULSE NODES",
    atmos         = "ATMOS ARRAY",
    nexus         = "NEXUS ARRAY",
    biome         = "BIOME ARRAY",
  },
}

-- Calendar bracket and strip (positions are in panels.lua).
theme.calendar       = {
  stroke_size   = "thicker", -- "thick" or "thicker"
  fill_color    = theme.roles.bg_fill,
  fill_alpha    = 0.10,

  day           = { font = theme.fonts.accent_black, size = 12, color = theme.roles.text_primary, alpha = 0.95 },
  date          = { font = theme.fonts.value_c, size = 14, color = theme.roles.text_primary, alpha = 0.95 },
  weekend_color = theme.tones.tone3,
  marker        = { color = theme.roles.text_secondary, alpha = 0.90 }, -- today

  month         = {
    font          = theme.fonts.value_c,
    size          = 12,
    color         = theme.roles.text_muted,
    alpha         = 0.95,
    current_color = theme.roles.text_primary,
    current_alpha = 1.0,
    bg_color      = theme.roles.bg_fill,
    bg_alpha      = 0.45,
  },

  season        = {
    font        = theme.fonts.value_c,
    size        = 12,
    color       = theme.roles.text_secondary,
    alpha       = 0.85,
    tint_colors = theme.domain.seasons,
    tint_alpha  = 0.12,
  },

  dst           = { color = theme.roles.text_primary, alpha = 0.20, stroke = 3 },

  events        = {
    font           = theme.fonts.value_c,
    size           = 16,
    color          = theme.tones.tone2,
    alpha          = 0.85,
    bullet_color   = theme.chassis.stroke_color,
    bullet_alpha   = 0.90,
    window_days    = 10, -- show events this many days either side of now
    switch_hour    = 12, -- hour an event moves from upcoming to past
    max_lines_past = 0,  -- 0 = no limit
    max_lines_next = 0,
  },
}

-- Top row (positions are in panels.lua).
theme.top_row        = {
  stack            = {
    font         = theme.fonts.title,
    size         = 14,
    fill_color   = theme.roles.panel_fill,
    fill_alpha   = 1.0,
    border_color = theme.roles.panel_text,
    border_alpha = 1.0,
    text_color   = theme.roles.panel_text,
    value_color  = theme.roles.marker,
    cap_alpha    = 0.95,
  },

  title            = { font = theme.fonts.title, size = 24, color = theme.roles.text_primary, alpha = 1.0 },

  clock            = {
    time = { font = theme.fonts.title, size = 32, color = theme.roles.text_muted, alpha = 1.0 },
    utc  = { font = theme.fonts.value_c, size = 15, color = theme.roles.text_secondary, alpha = 0.50 },
    date = { font = theme.fonts.value_c, size = 20, color = theme.roles.text_secondary, alpha = 0.50 },
  },

  -- Speed test and CPU temperature.
  figure           = {
    font        = theme.fonts.title,
    size        = 60,
    color       = theme.tones.tone3,
    small_font  = "Rajdhani",
    small_size  = 14,
    small_color = theme.tones.tone2,
  },

  -- Text removed from the motherboard name to make it fit.
  board_name_strip = { "-DELUXE II" },

  -- CPU temperature high and low: seconds covered and seconds between samples.
  temp_history     = { window = 3600, interval = 60 },

  -- Older speed test results lose their difference from the baseline.
  speed_stale_days = 7,
}

-- Sky line (positions are in panels.lua).
-- Astronomicon draws the symbols on letter keys. Without it, the Unicode
-- astronomical symbols are used instead.
local glyph_font     = pick_font({ "Astronomicon" }, "Symbola")
local astronomicon   = glyph_font == "Astronomicon"

local function body(key, letter, symbol, size, color, alpha)
  return { key = key, glyph = astronomicon and letter or symbol, size = size, color = color, alpha = alpha }
end

theme.celestial      = {
  line = {
    stroke          = 1,
    color           = theme.roles.chrome,
    alpha           = 0.60,
    center_color    = theme.roles.text_primary,
    center_fraction = 0.20, -- share of the horizon at full center color
  },
  labels = { font = theme.fonts.value_c, size = 14, color = theme.roles.marker, alpha = 0.90 },
  glyph_font = glyph_font,
  -- Drawn in this order: later ones sit on top.
  bodies = {
    body("SUN", "Q", "\u{2609}", 34, theme.roles.marker, 0.95),
    body("MOON", "R", "\u{263D}", 26, theme.roles.marker, 0.95),
    body("MERCURY", "S", "\u{263F}", 20, theme.tones.tone3, 0.75),
    body("VENUS", "T", "\u{2640}", 20, theme.tones.tone3, 0.70),
    body("MARS", "U", "\u{2642}", 20, theme.tones.tone3, 0.70),
    body("JUPITER", "V", "\u{2643}", 20, theme.tones.tone3, 0.60),
    body("SATURN", "W", "\u{2644}", 20, theme.tones.tone3, 0.65),
  },
}

-- Vertical meters (positions are in panels.lua).
theme.meter          = {
  color             = theme.tones.tone2, -- title box, brackets, dashes and text
  title_font        = "Orbitron Black",
  title_size        = 13,
  title_color       = theme.tones.tone0,
  caption_font      = theme.fonts.title,
  text_size         = 13,
  value_font        = theme.fonts.value_mono,
  value_size        = 14,
  marker_color      = theme.tones.tone1,
  marker_alpha      = 0.95,
  ramp_color        = theme.semantic.ramp, -- high end of a scale
  range_color       = theme.semantic.good, -- good range
  column_line_color = theme.tones.tone3,   -- brackets of the five-column meters
  column_line_alpha = 0.6,
}

theme.network_meters = {
  down_max_kib = 256, -- top of each LIVE scale, KiB/s
  up_max_kib   = 128,
  ping         = { max_ms = 100, ramp = { from = 0.50, full = 0.95 } },
  vlan         = {
    max_ms   = 0.5,
    ramp     = { from = 0.70, full = 0.95 },
    captions = { "10", "20", "30", "40", "50" }, -- in the order of core's VLAN hosts
  },
}

theme.system_meters  = {
  -- CONTAINMENT columns: which disk in core's system storage list, and its
  -- caption. Core's list is fixed in its system provider.
  disks = {
    { label = "/ROOT", caption = "/R" },
    { label = "/SWAP", caption = "S" },
    { label = "/NAS",  caption = "N" },
    { label = "/EFT",  caption = "E" },
    { label = "/WD",   caption = "WD" },
  },
  disk_ramp = { from = 0.70, full = 0.95 },
  load_ramp = { from = 0.50, full = 0.95 }, -- GPU and CPU
}

-- Current conditions and forecast tiles (positions are in panels.lua).
theme.weather        = {
  icon_set = "owm_maroon", -- folder under gtex62-shared-assets/icons
  city     = { font = theme.fonts.value_c, size = 16, color = theme.tones.tone3, alpha = 0.85 },
  sun      = { font = theme.fonts.value_c, size = 14, color = theme.tones.tone3, alpha = 0.85 },
  temp     = { font = theme.fonts.value, size = 35, color = theme.tones.tone4, alpha = 0.95 },
  humidity = { font = theme.fonts.value_c, size = 20, color = theme.tones.tone4, alpha = 0.85 },
  divider  = { color = theme.tones.tone2, alpha = 1.0 },
  forecast = {
    dow          = { font = theme.fonts.value_c, size = 20, color = theme.tones.tone3, alpha = 1.0, bold = true },
    date         = { font = theme.fonts.value_c, size = 14, color = theme.tones.tone3, alpha = 1.0 },
    high         = { font = theme.fonts.value_c, size = 20, color = theme.tones.tone4, alpha = 1.0, bold = true },
    low          = { font = theme.fonts.value_c, size = 20, color = theme.tones.tone2, alpha = 1.0, bold = true },
    missing_icon = { color = theme.tones.tone3, alpha = 0.6, width = 1.5 }, -- ring
  },
}

-- Station model and its pressure meter (positions are in panels.lua).
theme.station_model  = {
  symbol_font = "WX Symbols", -- installed by core's install-fonts.sh
  ring        = { color = theme.tones.tone0, alpha = 1.0 },
  station     = { font = theme.fonts.title, size = 16, color = theme.tones.tone4, alpha = 1.0 },
  north       = { font = theme.fonts.title, size = 16, color = theme.tones.tone3, alpha = 0.70 },
  ticks       = {
    major_color = theme.tones.tone4, -- N, E, S, W
    minor_color = theme.tones.tone3,
    alpha       = 0.90,
    wind_color  = theme.roles.chassis, -- the tick the wind comes from
    wind_alpha  = 1.0,
  },
  wind        = { color = theme.tones.tone4, alpha = 0.50 },
  cloud       = { size = 30, color = theme.tones.tone2, alpha = 1.0 },
  weather     = { size = 38, color = theme.tones.tone3, alpha = 1.0 },
  value       = { font = theme.fonts.value_mono, size = 16, color = theme.tones.tone4, alpha = 0.85 },
  fraction    = { font = "Nimbus Mono PS", size = 24 },                -- visibility fractions
  variable    = { size = 12 },                                         -- "VRB"
  tendency    = { size = 25, color = theme.tones.tone4, alpha = 1.0 }, -- symbol
  slp_meter   = { title = "SLP", captions = { "inHG", "hPa" }, min_hpa = 950, max_hpa = 1050 },
}

-- METAR and TAF text (positions and wrapping are in panels.lua).
theme.metar_taf      = { font = theme.fonts.value_mono, size = 16, color = theme.tones.tone2, alpha = 0.99 }

-- Atmos Array: air pollutants, in micrograms per cubic metre (positions are in
-- panels.lua). max = top of the scale, good = top of the green line.
local pm25           = { key = "pm2_5", max = 200, good = 12 }
local pm10           = { key = "pm10", max = 300, good = 50 }
local o3             = { key = "o3", max = 300, good = 120 }
local no2            = { key = "no2", max = 200, good = 40 }
local so2            = { key = "so2", max = 50, good = 10 }
local co             = { key = "co", max = 5000, good = 1000 }
local nh3            = { key = "nh3", max = 50, good = 10 }

local function reading(caption, pollutant)
  return { caption = caption, key = pollutant.key, max = pollutant.max, good = pollutant.good }
end

theme.atmos = {
  pairs  = {
    { title = "AEROSOL",  reading("PM2", pm25), reading("O3", o3) },
    { title = "OXIDANTS", reading("PM1", pm10), reading("NO2", no2) },
  },
  gases  = {
    title = "GASES",
    reading("O3", o3),
    reading("NO", no2),
    reading("SO", so2),
    reading("CO", co),
    reading("NH3", nh3),
  },
  ramp   = { from = 0.80, full = 0.95 },
  -- Small square over each reading: from an AirNow monitor, or OpenWeather's model.
  source = { airnow = theme.roles.darkest, model = theme.tones.tone2, alpha = 0.60 },
  -- Square on the rail, in the air quality index color.
  aqi    = { colors = theme.domain.aqi, alpha = 0.50 },
}

-- Biome Array (positions are in panels.lua).
theme.biome = {
  solar  = { title = "SOLAR", captions = { "UV", "VI", "IR", "CL", "RAD" }, ramp = { from = 0.80, full = 0.95 } },
  pollen = {
    -- A typical year for one region (Memphis), from gtex62-shared-assets/data/pollen.
    -- For another region, give the full path of your own table first.
    files = { "pollen_mem_v2.csv", "pollen_mem_v1.csv" },
    ramp  = { from = 0.50, full = 0.95 },
    pairs = {
      { title = "FLORA", { caption = "TR", key = "tree" }, { caption = "GR", key = "grass" } },
      { title = "SPORE", { caption = "WD", key = "weed" }, { caption = "MD", key = "mold" } },
    },
  },
}

-- Traffic meters, left to right: the router interface (as named in core's
-- pfSense profile) and the top of each scale in Mbit/s. DN is traffic into the
-- router on that interface, UP is traffic out of it.
theme.traffic_meters = {
  groups             = {
    { iface = "WAN",   title = "WAN",   in_max_mbps = 500, out_max_mbps = 50 },
    { iface = "HOME",  title = "HOME",  in_max_mbps = 100, out_max_mbps = 100 },
    { iface = "IOT",   title = "IoT",   in_max_mbps = 100, out_max_mbps = 100 },
    { iface = "GUEST", title = "GUEST", in_max_mbps = 50,  out_max_mbps = 100 },
    { iface = "INFRA", title = "INFRA", in_max_mbps = 100, out_max_mbps = 100 },
    { iface = "CAM",   title = "CAM",   in_max_mbps = 100, out_max_mbps = 100 },
  },
  captions           = { "DN", "UP" },
  gamma              = 0.35, -- marker curve: below 1 lifts low rates up the scale
  smoothing          = 0.35, -- how far a marker moves toward each new sample
  decimal_below_mbps = 10,
}

-- "ap" mode, left: a sped-up orrery and pies. Decoration only.
theme.ap_pulse_nodes = {
  orbit_color         = theme.tones.tone1,
  sun_color           = theme.semantic.active,
  planet_colors       = { -- Mercury to Neptune
    theme.tones.tone4, theme.tones.tone3, theme.semantic.good, theme.tones.tone4,
    theme.tones.tone3, theme.tones.tone4, theme.tones.tone3, theme.tones.tone4,
  },
  neptune_period_days = 0.3, -- time for Neptune's lap; the others keep proportion
  pie_colors          = { theme.tones.tone3, theme.tones.tone0, theme.tones.tone4, theme.tones.tone1 },
  intervals           = {    -- how often a pie changes; a higher weight means more pies
    { seconds = 5, weight = 2 }, { seconds = 7, weight = 3 }, { seconds = 10, weight = 6 },
  },
  rotations           = { 0, 45 }, -- degrees
}

-- "ap" mode, center. Phrases are in theme/nexus_array_phrases.csv.
theme.nexus_array = {
  line_color      = theme.tones.tone4,
  drift_px        = 4, -- movement of the meridians on each update
  text            = {
    font           = theme.fonts.title,
    size           = 16,
    color          = theme.tones.tone1,
    header         = "ARRAY STATUS: FAIL!",
    footer         = "ERROR STATE RECONCILIATION",
    -- Used if the phrase file is missing or empty.
    diagnosis      = "INCOMPLETE VARIABLE COLLATION",
    remediation    = "PROBABILITY MATRIX RE-CONFIGURING",
    reveal_seconds = 6, -- between lines
    hold_seconds   = 15,
    clear_seconds  = 5,
  },
  chain_color     = theme.tones.tone3,
  chain_lit_color = theme.tones.tone1,
  square_colors   = { theme.tones.tone3, theme.tones.tone0, theme.tones.tone4, theme.tones.tone1 },
  square_seconds  = 5,
}

-- Bottom section: "atmos" (air, traffic and solar meters) or "ap" (animation).
theme.ap_section_mode = "atmos"


return theme
