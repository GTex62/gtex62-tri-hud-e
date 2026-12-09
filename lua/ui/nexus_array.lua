---@diagnostic disable: undefined-global
-- lua/ui/nexus_array.lua
-- Bottom center in "ap" mode: a drifting wireframe dome, status phrases, a
-- chain of dots and a grid of changing squares. Decoration only.

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR")
    or (HOME .. "/.config/conky/gtex62-tri-hud-e")

local draw  = dofile(SUITE_DIR .. "/lua/ui/draw.lua")
local model = dofile(SUITE_DIR .. "/lua/suite/nexus.lua")

local M = {}

-- The top of a perspective-drawn sphere, cut off at panel.clip_y. x, y is the
-- sphere's center, well below what is shown.
local function wireframe(cr, theme, panel, x, y)
  local s, look = theme.scale, theme.nexus_array
  local rx, ry = panel.width * s / 2, panel.height * s / 2
  local clip = y + panel.clip_y * s
  local squash, focal = ry / rx, panel.perspective * rx
  local samples = panel.samples

  draw.set_color(cr, look.line_color, 1.0)
  cairo_set_line_width(cr, panel.stroke * s)

  -- Joins the points that point(i) says to show; a hidden one breaks the line.
  local function trace(point)
    local started = false
    for i = 0, samples do
      local px, py = point(i / samples)
      if not px then
        if started then cairo_stroke(cr) end
        started = false
      elseif started then
        cairo_line_to(cr, px, py)
      else
        cairo_move_to(cr, px, py)
        started = true
      end
    end
    if started then cairo_stroke(cr) end
  end

  -- Outline of the dome.
  trace(function(t)
    local a = t * 2 * math.pi
    local py = y + ry * math.sin(a)
    if py <= clip then return x + rx * math.cos(a), py end
  end)

  -- A curve on the sphere: only its near side, inside the outline.
  local function curve(point)
    trace(function(t)
      local px, py, pz = point(t)
      if pz < 0 then return end
      local k = focal / (focal + pz)
      local sx, sy = x + px * k, y - py * k * squash
      local dx, dy = (sx - x) / rx, (sy - y) / ry
      if dx * dx + dy * dy <= 1.0001 and sy <= clip then return sx, sy end
    end)
  end

  local function meridian(lon)
    curve(function(t)
      local lat = -math.pi / 2 + t * math.pi
      return rx * math.cos(lat) * math.cos(lon) * panel.longitude_stretch,
          rx * math.sin(lat),
          rx * math.cos(lat) * math.sin(lon)
    end)
  end

  -- The meridians move a little on every Conky update.
  local step = look.drift_px / (panel.width / 2 * panel.longitude_stretch)
  local drift = ((tonumber(conky_parse("${updates}")) or 0) * step) % (2 * math.pi)

  meridian(drift)
  local spacing = math.pi / (panel.meridians + 1)
  for i = 1, panel.meridians do
    meridian(i * spacing + drift)
    meridian(-i * spacing + drift)
  end

  for i = 1, panel.parallels do
    local lat = -math.pi / 2 + i * math.pi / (panel.parallels + 1)
    local r, height = rx * math.cos(lat), rx * math.sin(lat)
    curve(function(t)
      local lon = t * 2 * math.pi - math.pi
      return r * math.cos(lon), height, r * math.sin(lon)
    end)
  end
end

-- Four lines that appear one at a time, hold, then clear. The middle two come
-- from the phrase file.
local function phrases(cr, theme, panel, x, y)
  local s, look = theme.scale, theme.nexus_array
  local text = look.text
  local count = 4
  local reveal = count * text.reveal_seconds
  local cycle = reveal + text.hold_seconds + text.clear_seconds
  local now = os.time()

  local row = model.phrase(now // cycle)
  local lines = {
    text.header,
    row and row.diagnosis or text.diagnosis,
    row and row.remediation or text.remediation,
    text.footer,
  }

  local at = now % cycle
  local shown = 0
  if at < reveal then
    shown = at // text.reveal_seconds + 1
  elseif at < reveal + text.hold_seconds then
    shown = count
  end

  for i = 1, shown do
    draw.text_left(cr, theme, x + panel.text.x * s, y + (panel.text.y + (i - 1) * panel.text.line_gap) * s,
      lines[i], text.font, text.size, text.color, 1.0)
  end
end

-- Dots joined by straight runs; one is lit, moving along once a second.
local function chain(cr, theme, panel, x, y)
  local s, look = theme.scale, theme.nexus_array
  local c = panel.chain
  local px, py = x + c.x * s, y + c.y * s
  local lit = os.time() % (#c.segments + 1) + 1

  local function dot(i)
    draw.set_color(cr, i == lit and look.chain_lit_color or look.chain_color, 1.0)
    draw.dot(cr, px, py, c.dot_radius * s)
  end

  dot(1)
  for i, segment in ipairs(c.segments) do
    local a = math.rad(segment.angle)
    local nx = px + segment.length * s * math.cos(a)
    local ny = py + segment.length * s * math.sin(a)
    draw.set_color(cr, look.chain_color, 1.0)
    cairo_set_line_width(cr, c.stroke * s)
    cairo_move_to(cr, px, py)
    cairo_line_to(cr, nx, ny)
    cairo_stroke(cr)
    px, py = nx, ny
    dot(i + 1)
  end
end

local function squares(cr, theme, panel, x, y)
  local s, look = theme.scale, theme.nexus_array
  local q = panel.squares
  local cell, gap = q.size * s, q.gap * s
  local bucket = os.time() // look.square_seconds

  for row = 0, q.rows - 1 do
    for col = 0, q.cols - 1 do
      local i = row * q.cols + col + 1
      local color = (bucket * 1103515245 + i * 12345) % 2147483647 % #look.square_colors + 1
      draw.set_color(cr, look.square_colors[color], 1.0)
      cairo_rectangle(cr, x + q.x * s + col * (cell + gap), y + q.y * s + row * (cell + gap), cell, cell)
      cairo_fill(cr)
    end
  end
end

function M.draw(cr, theme, panels, g)
  local s = theme.scale
  local panel = panels.nexus_array
  local x, y = g.cx + panel.x * s, g.cy + panel.y * s

  cairo_new_path(cr)
  wireframe(cr, theme, panel, x, y)
  phrases(cr, theme, panel, x, y)
  chain(cr, theme, panel, x, y)
  squares(cr, theme, panel, x, y)
end

return M
