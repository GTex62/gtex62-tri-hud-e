---@diagnostic disable: undefined-global
-- lua/ui/system_meters.lua
-- Right of the top connector: CONTAINMENT (disk use), GPU and CPU. The GPU and
-- CPU titles are the model numbers.

local HOME      = os.getenv("HOME") or ""
local SUITE_DIR = os.getenv("CONKY_SUITE_DIR")
    or (HOME .. "/.config/conky/gtex62-tri-hud-e")

local meter = dofile(SUITE_DIR .. "/lua/ui/meter.lua")
local model = dofile(SUITE_DIR .. "/lua/suite/system.lua")

local M = {}

local function whole(v) return string.format("%03.0f", v) end

function M.draw(cr, theme, panels, g)
  local s = theme.scale
  local panel = panels.system_meters
  local cfg = theme.system_meters
  local view = model.view()

  local x = g.top_conn.right_x + g.top_conn.w + panel.left_gap * s
  local y = g.top_conn.y + (g.top_conn.h - meter.height(theme, panels)) / 2 + panel.y_offset * s
  local spacing = panel.spacing * s

  local captions, levels = {}, {}
  for i, disk in ipairs(cfg.disks) do
    captions[i] = disk.caption
    local used = view.disks[disk.label]
    if used then levels[i] = used / 100 end
  end
  meter.columns(cr, theme, panels, x, y, {
    title    = "CONTAINMENT",
    ramp     = cfg.disk_ramp,
    captions = captions,
    levels   = levels,
  })
  x = x + meter.columns_width(theme, panels) + spacing

  meter.pair(cr, theme, panels, x, y, {
    title = view.gpu_name or "GPU",
    ramp  = cfg.load_ramp,
    range = panel.gpu_range,
    sides = {
      { caption = "GPU", value = view.gpu, max = 100, format = whole },
      { caption = "VRM", value = view.vram, max = 100, format = whole },
    },
  })
  x = x + meter.pair_width(theme, panels) + spacing

  meter.pair(cr, theme, panels, x, y, {
    title = view.cpu_name or "CPU",
    ramp  = cfg.load_ramp,
    range = panel.cpu_range,
    sides = {
      { caption = "CPU", value = view.cpu, max = 100, format = whole },
      { caption = "RAM", value = view.ram, max = 100, format = whole },
    },
  })
end

return M
