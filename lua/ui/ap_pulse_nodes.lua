---@diagnostic disable: undefined-global
-- lua/ui/ap_pulse_nodes.lua
-- Bottom left in "ap" mode: a sped-up orrery and a grid of changing pies.
-- Decoration only; it reads no access-point data.

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR")
    or (HOME .. "/.config/conky/gtex62-tri-hud-e")

local draw = dofile(SUITE_DIR .. "/lua/ui/draw.lua")

local M = {}

local J2000 = 946728000 -- 2000-01-01 12:00 UTC

-- Orbital periods in days, Mercury to Neptune.
local PERIODS = { 87.9691, 224.70069, 365.25636, 686.97959, 4332.589, 10759.22, 30685.4, 60190.03 }

-- Which quarters of a pie are filled, one bit each: singles, opposite pairs,
-- three quarters and full.
local MASKS = { 1, 2, 4, 8, 5, 10, 7, 11, 13, 14, 15 }

local function orrery(cr, theme, panel, x, y)
  local s, look = theme.scale, theme.ap_pulse_nodes
  local outer = panel.orbit_radius * s
  local count = #PERIODS

  draw.set_color(cr, look.orbit_color, 1.0)
  cairo_set_line_width(cr, panel.orbit_stroke * s)
  for i = 1, count do
    cairo_arc(cr, x, y, outer * (i / count), 0, 2 * math.pi)
    cairo_stroke(cr)
  end

  draw.set_color(cr, look.sun_color, 1.0)
  draw.dot(cr, x, y, panel.sun_radius * s)

  local days = (os.time() - J2000) / 86400
  local speed = look.neptune_period_days / PERIODS[count]
  for i, period in ipairs(PERIODS) do
    local r = outer * (i / count)
    local angle = math.rad((360 * (days / (period * speed))) % 360 - 90)
    draw.set_color(cr, look.planet_colors[(i - 1) % #look.planet_colors + 1], 1.0)
    draw.dot(cr, x + r * math.cos(angle), y + r * math.sin(angle), panel.planet_radius * s)
  end
end

-- Each cell has its own interval and changes color, filled quarters and
-- rotation when it comes round. The sequence is fixed by the clock.
local function pies(cr, theme, panel, x, y)
  local s, look = theme.scale, theme.ap_pulse_nodes
  local cell, gap = panel.pies.size * s, panel.pies.gap * s
  local radius = cell / 2

  local total = 0
  for _, item in ipairs(look.intervals) do total = total + item.weight end

  local now = os.time()
  for row = 0, panel.pies.rows - 1 do
    for col = 0, panel.pies.cols - 1 do
      local i = row * panel.pies.cols + col + 1

      local fixed = (i * 1103515245 + 12345) % 2147483647
      local roll, sum, interval = fixed % total, 0, 1
      for _, item in ipairs(look.intervals) do
        sum = sum + item.weight
        if roll < sum then
          interval = item.seconds
          break
        end
      end

      local bucket = (now + fixed % interval) // interval
      local color = (bucket * 1103515245 + i * 12345) % 2147483647 % #look.pie_colors + 1
      local mask = MASKS[(bucket * 214013 + i * 2531011) % 2147483647 % #MASKS + 1]
      local turn = (bucket * 1664525 + i * 1013904223) % 2147483647 % #look.rotations + 1

      local cx = x + col * (cell + gap) + radius
      local cy = y + row * (cell + gap) + radius
      draw.set_color(cr, look.pie_colors[color], 1.0)
      for q = 0, 3 do
        if (mask >> q) & 1 == 1 then
          local from = q * 90 + look.rotations[turn]
          cairo_move_to(cr, cx, cy)
          cairo_arc(cr, cx, cy, radius, math.rad(from), math.rad(from + 90))
          cairo_close_path(cr)
          cairo_fill(cr)
        end
      end
    end
  end
end

function M.draw(cr, theme, panels, g)
  local s = theme.scale
  local panel = panels.ap_pulse_nodes
  local x = g.cx + panel.x * s
  local y = g.bottom.conn.y + g.bottom.conn.h / 2

  cairo_new_path(cr)
  orrery(cr, theme, panel, x, y)

  local p = panel.pies
  local height = (p.rows * p.size + (p.rows - 1) * p.gap) * s
  pies(cr, theme, panel, x + (panel.orbit_radius + p.left_gap) * s, y - height / 2)
end

return M
