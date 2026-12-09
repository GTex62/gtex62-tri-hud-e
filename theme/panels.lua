-- panels.lua
-- Position and size of each panel inside the main window. Entries are added as
-- panels are ported, in the order given in docs/conversion-runbook.md.

local panels = {}

-- Chassis frame. Pixels at scale 1.0, measured from the window center.
panels.chassis = {
  rail_width            = 2075,
  connector             = { width = 162, height = 260 },
  section_gap           = 20, -- between the top, middle and bottom sections
  bottom_ap_right_inset = 25, -- right connector inset from the rail end, "ap" mode

  calendar = {
    width          = 1380,
    height         = 112,
    y_offset       = -525, -- top edge, from the window center
    top_gap_width  = 780,  -- gap for the day and date strip
    top_gap_offset = 0,
  },

  -- Rail label cutouts. gap_offset is from the window center, except for
  -- metar and taf, where it is from the center of their own short rail.
  labels = {
    network       = { gap_width = 180, gap_offset = -900 },
    system        = { gap_width = 160, gap_offset = 910 },
    environmental = { gap_width = 296, gap_offset = -150 },
    station       = { gap_width = 280, gap_offset = -850 },
    metar         = {
      gap_width = 140, gap_offset = -270,
      rail_width = 745, rail_offset_x = 665,
      rail_offset_y = 20,  -- below the environmental rail
    },
    taf           = {
      gap_width = 85, gap_offset = -295,
      rail_width = 745, rail_offset_x = 665,
      rail_offset_y = 177,
    },
    access        = { gap_width = 300, gap_offset = -840 }, -- "ap" mode
    atmos         = { gap_width = 260, gap_offset = -860 }, -- "atmos" mode
    nexus         = { gap_width = 250, gap_offset = -170 },
    biome         = { gap_width = 250, gap_offset = 864 },  -- "atmos" mode
  },
}

-- Calendar strip, inside the chassis calendar bracket.
panels.calendar = {
  day_strip = { y_offset = -30, row_gap = 0, pad_x = 12 }, -- from the inside of the bracket top
  marker    = { width = 18, height = 12, y_offset = -18 }, -- today, above the day letters

  -- padding: from the bracket's side rails. band_gap: between neighbors.
  month_row  = { gap_above = 5, y_offset = 10, padding = 14, band_gap = 6, band_pad = 4 },
  season_row = { gap_above = 5, y_offset = 12, padding = 14, band_gap = 12, band_y_offset = 10 },
  dst        = { y_offset = 0, padding = 14, gap = 6 }, -- from midway between the two rows

  -- Event notes sit outside the accent outline. y_offset is the baseline of
  -- the lowest line from the outline's top edge (negative = below it).
  events = {
    y_offset = -100, x_pad = 32, line_gap = 4,
    bullet_radius = 4, bullet_gap = 12,
    day_bullet_radius = 4, day_bullet_gap = 8, -- dot above the outline on event days
  },
}

-- Top row. y_offset of title, speed and cpu_temp is from the bottom of the top
-- rail; x_offset of speed and cpu_temp is from the window center.
panels.top_row = {
  -- Readout stacks, centered on the height of the top connectors. The right
  -- stack mirrors the left one.
  stacks   = {
    width = 160, row_height = 24, row_gap = 4, border = 8,
    inner_pad = 16, x_offset = -177, y_offset = -15,
    value_offset = 174, cap_width = 30, cap_gap = 188,
  },
  title    = { y_offset = 90 },
  clock    = { y_offset = 60, gap_time_utc = -6, gap_utc_date = 8 }, -- y_offset from the title
  speed    = { x_offset = -260, y_offset = 200, small_offset = 43 },
  cpu_temp = { x_offset = 260, y_offset = 200, small_offset = 40 },
}

-- Sky line. y_offset is from the title; the line is centered in the window.
panels.celestial = {
  y_offset      = -52,
  length        = 680,
  break_width   = 10,   -- break in the line at each horizon
  day_fraction  = 0.65, -- share of the line above the horizon
  horizon_edge  = 20,   -- plain length at each end of the horizon, before the fade
  label_gap     = 12,   -- from the line ends to the W and E
  body_y_offset = -2,   -- symbols, from the line
  min_spacing   = 12,   -- closest two symbols may sit
}

-- Parts shared by the vertical meters.
panels.meter = {
  label_height = 17.5, label_gap = 4,
  bar_width = 40.2, bar_height = 169.8, bar_gap = 18, bracket_stroke = 1,
  scale_height = 143.5, dash_width = 1, dash_gap = 2, dash_length = 6,
  marker_width = 10, marker_height = 12,
  text_gap = 10, -- bars to captions

  -- Two readings either side of one column.
  pair = {
    label_width    = 97.4,
    marker_inset   = -4,  -- markers into the center gap
    value_x_offset = -42, -- reading, from the marker toward the outside
    value_y_offset = 5,
    range_width    = 11,  -- good-range lines: spacing and thickness
    range_stroke   = 2,
  },

  -- Five columns under one title.
  columns = {
    label_width      = 188.8,
    inner_width      = 94.1,
    marker_inset     = 4,
    marker_x_offsets = { -29, -19, -15, -15, 0 },
  },
}

-- Network meters, left to right: LIVE, PING, VLAN. Centered on the height of
-- the top connectors.
panels.network_meters = {
  right_gap  = 370, -- from the left top connector to the right edge of LIVE
  y_offset   = 5,
  spacing    = 30,
  ping_range = { height = 60, y_offset = 40 },
}

-- System meters, left to right: CONTAINMENT, GPU, CPU.
panels.system_meters = {
  left_gap  = 24, -- from the right top connector
  y_offset  = 5,
  spacing   = 30,
  gpu_range = { height = 80, y_offset = 30 },
  cpu_range = { height = 90, y_offset = 25 },
}

-- Current conditions and forecast tiles. x and y move the whole block from the
-- window center; the parts are measured from there.
panels.weather = {
  x        = 20,
  y        = -120,
  icon     = { x = -260, y = 100, size = 128 },
  temp     = { x = -90, y = 100 },
  humidity = { x = -90, y = 130 },
  divider  = { x = -160, y = 70, length = 60, width = 4 },
  city     = { x = 140, y = 80 },
  sun      = { x = 14, y = 28, line_gap = 2 }, -- from the city name
  forecast = {
    x         = -60, -- middle of the strip
    y         = 180, -- top of the strip
    tiles     = 6,
    tile_w    = 64,
    gap       = 26,
    date_gap  = 6,   -- between the weekday and date lines, plus the date size
    icon      = { y = 50, size = 50 },
    temps     = { y = 115, line_gap = 2 },
  },
}

-- Station model. x and y are its center, from the window center; everything
-- else is measured from there.
panels.station_model = {
  x            = -900,
  y            = 69,
  radius       = 105,
  ring_width   = 8,
  station      = { x = -40, y = -141 },
  tick_radius  = 99, -- inner end of the compass ticks
  ticks        = {
    major     = { length = 12, width = 4 }, -- every 90 degrees
    mid       = { length = 8, width = 3 },  -- every 30
    minor     = { length = 5, width = 2 },  -- every 10
    wind_grow = { length = 1.6, width = 1.2 },
  },
  north_radius = 89,
  wind         = {
    start         = 19, -- from the center
    staff         = 63,
    width         = 3,
    barb          = 22,
    half_barb     = 12,
    barb_angle    = 70, -- degrees clockwise from the staff
    spacing       = 8,
    pennant       = 18,
    pennant_width = 10,
    variable      = { x = -10, y = -52 }, -- "VRB"
  },
  weather      = { x = -44, y = 0 },
  visibility   = { x = -68, y = 0, fraction_x = 4 },
  temp         = { x = -50, y = -42 },
  dew          = { x = -50, y = 38 },
  pressure     = { x = 32, y = -42 },
  tendency     = { x = 32, y = 0, symbol_gap = 4 },
  precip       = { x = 30, y = 38 },
  slp_meter    = {
    x             = 230, -- center of the meter
    y             = 4,
    label_width   = 158,
    bar_width     = 70,
    marker_offset = -5,
    value_gap     = 6,
  },
}

-- METAR and TAF text. x and y are the first baseline, from the window center.
panels.metar_taf = {
  line_gap = 4,
  metar    = { x = 310, y = -47, columns = 66, max_lines = 6 },
  taf      = { x = 312, y = 110, columns = 66, indent = 5, max_lines = 7 },
}

-- Atmos Array, left to right: AEROSOL, OXIDANTS, GASES. Centered on the height
-- of the bottom connectors.
panels.atmos = {
  left_gap = 370, -- left edge of AEROSOL: this plus one pair width left of the connector
  y_offset = 5,
  spacing  = 30,
  envelope = { pair = { -5, 6 }, column = 6 }, -- green lines, from the dashes
  source   = { size = 6, y = -175 },           -- from the caption line
  aqi      = { x = 318, size = 10 },           -- from the left end of the rail
}

-- Biome Array, left to right: SOLAR, FLORA, SPORE.
panels.biome = {
  left_gap = 24, -- from the right bottom connector
  y_offset = 5,
  spacing  = 30,
  ranges   = { { height = 80, y_offset = 30 }, { height = 90, y_offset = 25 } }, -- FLORA, SPORE
}

-- Traffic meters, centered under the chassis.
panels.traffic_meters = {
  y       = 285, -- top edge, below the window center
  spacing = 20,
}

-- "ap" mode, left.
panels.ap_pulse_nodes = {
  x             = -920, -- center of the orrery, from the window center
  orbit_radius  = 110,  -- outermost orbit
  orbit_stroke  = 2,
  sun_radius    = 10,
  planet_radius = 4,
  pies          = { cols = 5, rows = 5, size = 25, gap = 18, left_gap = 40 },
}

-- "ap" mode, center. x and y are the center of the dome's sphere, from the
-- window center; text, chain and squares are placed from that point.
panels.nexus_array = {
  x = 320, y = 660,
  width = 1000, height = 700,
  clip_y = -150, -- the dome is cut off here, from its center
  stroke = 2,
  parallels = 13, meridians = 7, -- meridians on each side of the middle one
  longitude_stretch = 1.12,
  perspective = 2.6,
  samples = 140, -- points per curve
  text    = { x = -700, y = -380, line_gap = 18 },
  chain   = {
    x = -280, y = -250, dot_radius = 6, stroke = 2,
    segments = {
      { angle = -10, length = 190 }, { angle = 35, length = 70 }, { angle = -5, length = 80 },
      { angle = 25, length = 70 },   { angle = 5, length = 130 },
    },
  },
  squares = { x = -650, y = -290, rows = 3, cols = 3, size = 26, gap = 4 },
}

return panels
