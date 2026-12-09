# Phase 0 — Pre-Conversion Audit: gtex62-tri-hud

Per [legacy-suite-conversion-guide.md](../../gtex62-core/docs/legacy-suite-conversion-guide.md)
§Phase 0. Written before any scaffold or code for `gtex62-tri-hud-e`.

Audited on 2026-12-08 against `gtex62-tri-hud` `main` @ `f9c14fd`, with local changes:
`theme.lua` `monitor_head` 0→1 (uncommitted) and six untracked `star-field-*.png` wallpapers.
The legacy repo was only read. IP addresses, coordinates, keys, station codes and the speed
test server ID are deliberately left out of this file.

---

## 0.1 Widget Inventory

| Conf file | Purpose | Conf size | Position | Lifecycle |
| --- | --- | --- | --- | --- |
| `tri-hud.conky.conf` | The whole HUD: one Cairo chassis with every panel. Also runs the fetch scripts from `conky.text` | 1655×924 | `middle_middle`, gap 0,0, `theme.monitor_head` | Always-on; the only window `start-conky.sh` starts |
| `doctor.conky.conf` | Diagnostics text panel (`doctor.sh`) | 460×924 | `middle_left`, gap 50,0 | Manual only. Retires in favor of `gtex62-doctor` |

The README mentions a `font-probe.conky.conf`; no such file exists.

**Window size is not 1655×924 on screen.** With `use_xft`, Conky 1.19 scales minimum sizes by
DPI/96. The factor measured during the tech-hud-e conversion was about 1.40, which would give
about 2310×1290. This fits the drawing (the main rails are 2075 px wide); the conf numbers do
not. Measure the live window before setting the new geometry (guide §6.1).

### Panels inside the one window

Draw order: chassis (`chassis.lua`), calendar strip, weather, station model.

| Zone | Panels |
| --- | --- |
| Top | Event notes, linear calendar strip, NETWORK and SYSTEM rails |
| Upper row | WAN/LAN/DNS stack, title/time/date, celestial line, speed test, CPU temperature with 1 h hi/lo, KERNEL/board/SPAN stack |
| Upper left / right | Network meters (LIVE, PING, VLAN) / system meters (disks, GPU, CPU) |
| Middle | Station model with SLP meter, current weather and forecast tiles, METAR and TAF text |
| Bottom | Set by `theme.ap_section_mode` (below) |

### The two bottom-section modes

| Mode | Bottom left | Bottom center | Bottom right | Live data |
| --- | --- | --- | --- | --- |
| `atmos` (**current default**) | Atmos Array (air quality) | Six pfSense traffic meters | Biome Array (solar, pollen) | Yes |
| `ap` | "AP Pulse Nodes": orbit animation and pie grid | "Nexus Array": wireframe, status phrases | — | **None** |

Despite its name, AP Pulse Nodes reads no access-point data. `ap` mode is decoration only, so
the guide's "retire AP panels to SitRep" rule does not apply to it.

---

## 0.2 Lua Module Inventory

| Module | Lines | Draws / produces | Reads |
| --- | --- | --- | --- |
| `widgets/main.lua` | 47 | Entry hook `conky_draw_tri_hud` | — |
| `ui/chassis.lua` | 1250 | Frame, rails, connectors, top row; dispatches the sub-panels | Conky variables, `speedtest_snapshot.sh`, own CPU-temp history log |
| `widgets/calendar_linear.lua` | 744 | 31-day strip, months, season band, DST line, event notes | `events_cache.txt`, `seasonal.vars`, `owm.vars` |
| `widgets/volvelle.lua` | 607 | Celestial line | `sky.vars`, OWM sunrise/sunset |
| `widgets/owm.lua` | 1636 | Weather data, forecast tiles, METAR/TAF text | OWM JSON, `owm_days.vars`, `metar_ob.sh`, `taf_wrap.sh` |
| `widgets/weather.lua` | 359 | Brackets, current conditions, SR/SS, METAR/TAF blocks | via `owm.lua`; cached icon PNG |
| `widgets/station_model.lua` | 1410 | Station model, SLP meter, season tint; parses METAR | `metar_ob.sh`, `seasonal.vars` |
| `widgets/network_meters.lua` | 671 | LIVE, PING, VLAN meters | `${downspeedf}`/`${upspeedf}`, `execi ping` |
| `widgets/system_meters.lua` | 737 | Disk, GPU, CPU meters | `${fs_used_perc}`, `${swapperc}`, `${cpu}`, `${memperc}`, `nvidia-smi`, `/proc` |
| `widgets/atmos_array.lua` | 740 | Air meters, AQI and source markers | `lib/air_quality.lua`, `atmos_scales.env` |
| `widgets/biome_array.lua` | 467 | Solar and pollen meters | `lib/biome_data.lua` |
| `widgets/nexus_array_pfsense.lua` | 210 | Six traffic meters | `lib/pfsense.lua` |
| `widgets/ap_pulse_nodes.lua` | 209 | Orbit animation, pie grid | Clock only |
| `widgets/nexus_array.lua` | 358 | Wireframe, segmented line, color grid, phrases | `nexus_array_phrases.csv` |
| `widgets/doctor_panel.lua` | 62 | Doctor panel background | — |
| `lib/util.lua` | 399 | Theme hot-reload, text and color helpers | `theme.lua` |
| `lib/theme-core.lua` | 632 | Tone palettes, modes, semantic colors, font detection | `fc-list`, `font_cache.txt` |
| `lib/air_quality.lua` | 101 | Air cache reader | `owm_air.json` |
| `lib/biome_data.lua` | 102 | Solar values and pollen by day of year | `owm_solar.json`, `pollen_mem_v1.csv` |
| `lib/nexus_csv.lua` | 92 | Weighted random phrase picker | CSV |
| `lib/pfsense.lua` | 244 | Rate scaling and formatting | `pfsense_current.json` |

State to preserve: CPU-temp hi/lo history, today's forecast high peak (`owm_day0_peak.vars`),
last-known celestial positions, traffic-meter smoothing, per-cell animation timers.

### Dead code (do not port)

- `owm.lua`: horizon arc, planet drawing and sun labels (nothing calls them), and the
  commented-out `read_forecast_5`.
- Advisories: disabled in the theme, and `airsig_filter.sh` does not exist. `moon_times.sh`,
  also referenced, does not exist either.
- Tech-hud leftovers: `conky_draw_station_model_embed`, `util.embedded_corner_offset`, the
  `embedded_corners` block in `start-conky.sh`, `conky_draw_center_post` in `weather.lua`.

---

## 0.3 Script Inventory

| Script(s) | Called by | Replacement |
| --- | --- | --- |
| `owm_fetch.sh`, `owm_fc_reduce.sh`, `owm_fc_icons.sh`, `owm_current_icon.sh` | conf `execi` | Core `weather`; icons from shared assets |
| `metar.sh`, `metar_ob.sh`, `taf_wrap.sh` | Lua, at draw time | Core `aviation`; line wrapping moves into Lua |
| `owm_air_fetch.sh` | conf `execi` | Core `air` |
| `solar_fetch.sh`, `solar_derive.py` | conf `execi` | Core `solar` |
| `sky_update.py` | conf `execi` | Core `orb` |
| `event_update.py` | conf `execi` | Core `calendar` |
| `pfsense_fetch.sh`, `pfsense_ssh_gate.sh` | conf `execi` (1 s) | Core `pfsense` |
| `speedtest_snapshot.sh` | `chassis.lua` | Core `connectivity` |
| `doctor.sh` | doctor conf | `gtex62-doctor` |
| `launch-tri-hud.sh`, `start-conky.sh` | user | Rewritten per guide §7 |
| `conky-env.sh`, `set-screen-size.sh` | launch scripts | Retired (core) |
| `install-fonts.sh`, `generate_palette_pdf.py` | user | Core's versions |
| `owm_fc_5rows.sh` (commented-out code only), `atmos_read.py`, `solar_read.py`, `detect_iface.sh`, `seasonal_update.py`, `run-time.sh` | nothing | Drop |

Outside the repo, `theme.lua` also calls **`gtex62-clean-suite`'s** `wan_ip.sh` and
`net_extras.sh` for the WAN IP, VPN label and DNS. The legacy suite silently depends on that
sibling being installed.

---

## 0.4 Theme Inventory

| File | Covers | Fate |
| --- | --- | --- |
| `theme.lua` (2096 lines) | Monitor, palette and mode selection, layout, all geometry and per-panel knobs, data sources, stations, interface, hosts, disk paths | Split per Phase 3 |
| `lua/lib/theme-core.lua` | 55 tone palettes (`tone0`–`tone4`), `dark`/`light` modes, semantic and domain colors, font roles and metric shims | Split into the palette catalog and theme file |

- **Palettes:** tone ladder. `light` mode swaps `tone0` and `tone4`. There are 55 palettes and
  two modes (the guide says 60 palettes and dark/light/alt). Core cannot list this shape, so
  the suite's `start-conky.sh` must prompt for mode, then palette, as `launch-tri-hud.sh` does.
  Overrides today: `CONKY_TRI_HUD_PALETTE`, `CONKY_TRI_HUD_MODE`. Defaults: `tactical`, `dark`.
- **Geometry** is split between `theme.lua` and constants inside `chassis.lua` (rail width
  2075, connectors 162×260, offsets). Both must move to the layout and panels files.
  `layout.scale_mode` is `manual` at 1.0.
- **Fonts:** commercial Eurostile and Berthold City with open fallbacks, via `pick_font()`.
  All are installed on this machine. Core's `lua/runtime/fonts.lua` provides the detection;
  the role table and metric shims stay in the suite. Several knobs name `Orbitron`,
  `Rajdhani` or `DejaVu Sans` directly and bypass the role table.
- **Assets:** fonts, weather icon sets (including `owm_maroon`, the one in use) and all the
  wallpapers in use, `star-field-*` included, already exist in `gtex62-shared-assets`.

---

## 0.5 Data Flow Map

Legacy flow is `script or Conky variable → ~/.cache/conky → Lua → Cairo`. The last column is
the core cache to read instead (under `~/.cache/gtex62-core/shared/`).

| Element | Legacy source | Core replacement |
| --- | --- | --- |
| WAN IP, VPN label | clean-suite scripts | `net` `state.vars` (`WAN_IP`, `VPN_STATE`) |
| LAN IP, DNS | `${addr}`, clean-suite script | `network` `current.json` |
| Title, kernel, board, SPAN days | `execi` shell | `system` `current.json` (`os.codename`, `kernel`, `motherboard`, `os.root_birth_ts`) |
| Local and UTC time, date | `${time}`, `${tztime}`, `date` | `time` `current.json` |
| CPU temperature | `${hwmon temp 1}` | `system` `cpu.temperature_c` (a different sensor: fault 6) |
| Speed test | cached manual run | `connectivity` `current.json` `speedtest` |
| LIVE throughput | `${downspeedf}`, `${upspeedf}` | Unchanged, as OSA does; interface from `net` `state.vars` `IFACE` |
| PING | `execi ping` | `net` `state.vars` (`GOOGLE_8888_MS`, `CF_1111_MS`) |
| VLAN latency | `execi ping`, five hosts | `net` `vlan.tsv` (five rows) |
| Disk meters | `${fs_used_perc}`, `${swapperc}` | `system` `storage.json` (all five present) |
| GPU, CPU, RAM | `nvidia-smi`, `${cpu}`, `${memperc}` | `system` `current.json` |
| Calendar events, seasons, DST | `events_cache.txt`, `seasonal.vars` | `calendar` `events.json` |
| Celestial line | `sky.vars` | `orb` `ephemeris.vars` (same key names as `sky.vars`) |
| Sun position, SR/SS | OWM sunrise/sunset | `orb` `SUN_*_TS` (`weather` `current.json` has neither); SR/SS picks the one dated today |
| Weather, forecast | OWM JSON | `weather` `current.json`, `forecast_daily.json` (six days, six tiles) |
| METAR, TAF, station model | `metar_ob.sh`, `taf_wrap.sh` | `aviation` `current.json` (`metar_raw`, `taf_raw`, `station_model_raw`) |
| Atmos Array | `owm_air.json` | `air` `current.json` `selected`; a reading is AirNow's when `airnow.values` has it |
| Solar meters | `owm_solar.json` | `solar` `current.json` `norm` (same five labels) |
| Pollen meters | `config/pollen_mem_v1.csv`, day-of-year | `gtex62-shared-assets/data/pollen/`, as OSA does (no core cache) |
| Traffic meters | `pfsense_current.json` | `pfsense` `ifaces.json` rates (all six interfaces, CAM included) |
| Nexus phrases, animations | CSV, clock | Suite-local |

Seasons and DST come from `events.json`, not `seasonal.json`: that file currently holds only a
timestamp and timezone. `gtex62-tech-hud-e` `lua/suite/calendar_ring.lua` already does this.

**Pollen is shared data, not suite-local.** OSA (`lua/suite/env.lua`) and core's
`airgradient` provider read `pollen_mem_v2.csv` from shared assets (OSA falls back to v1).
Legacy tri-hud reads its own copy of **v1**; both of its copies are byte-identical to the
shared ones, but v1 and v2 differ on most days, so moving to v2 changes the meter values.

No new core provider appears to be needed.

---

## 0.6 Hardcoded Values Inventory

| Value | Location | Disposition |
| --- | --- | --- |
| pfSense host, AP IPs and labels | `conky-env.sh` | Drop; no live reader. Core owns the pfSense target |
| VLAN ping hosts | `theme.lua` `network.meters.vlan` | Core `site.toml` (read `vlan.tsv`) |
| Network interface name | `theme.lua` `network.iface` | Read `IFACE` from `net` `state.vars` |
| Disk mount paths and labels | `theme.lua` `system.meters.containment` | Labels stay in the suite; mounts from `system` |
| Weather station codes | `theme.lua` (station model, METAR, TAF, advisories) | `aviation` profile |
| Speed test server ID and baselines | `theme.lua` `top_row.speedtest` | `connectivity` profile |
| Link capacities per interface | `theme.lua` `nexus_array_pfsense` | Suite theme (display scaling) |
| Board-name and kernel string trimming | `theme.lua` `top_row.containers` | Suite view model |
| Linux Mint codename path | `theme.lua` `top_row.title` | Replaced by `system` |
| Pollen table (regional data) | `config/pollen_mem_v1.csv` | Drop the suite copy; read shared assets |
| Air meter scales | `config/atmos_scales.env` | Suite theme |
| API keys, coordinates, SSH target, interface map | `config/*` (gitignored) | Core `site.toml` and profiles |
| `monitor_head` | `theme.lua` | One suite setting; ships as 0, local copy uses 1 |
| Screenshot WAN IP mask | `theme.lua` `screenshot.wan_ip` | **Keep** — it protects published screenshots |
| Design space 3840×2160 | `theme.lua` `layout` | Layout file |

---

## Faults found in the legacy suite

Context for visual comparison: do not treat these as behavior to reproduce.

1. **Air meters are stale.** `owm_air.json` was last written 2026-09-25. The AirNow observation
   URL now returns HTTP 410, and the script then fails on a missing temp file before writing
   the cache. Core's `air` provider uses a different URL and reports `ok`.
2. **The TAF is stuck.** The saved TAF was issued 2026-07-25 while METAR updates. `taf_wrap.sh`
   asks aviationweather.gov for `hours` and `sep`, which core's aviation provider notes are now
   rejected (HTTP 400), so the last saved copy is shown for ever. Not re-tested here.
3. `start-conky.sh` runs `pkill -x conky`, which also kills SitRep and Doctor.
4. `seasonal.vars` is never regenerated (nothing runs `seasonal_update.py`), so from 2027 the
   calendar falls back to fixed season dates.
5. **The `gtex62-clean-suite` scripts it calls are gone** (§0.3). That folder is not installed,
   so the legacy suite logs `net_extras.sh: not found`, and the WAN IP, VPN label and DNS
   cannot be trusted as a visual reference.
6. **The "CPU temperature" is not the CPU's.** `${hwmon temp 1}` names no device, so Conky takes
   the first hwmon entry. On 2026-12-08 that was an NVMe drive (53 °C against a CPU package
   reading of 33 °C). The numbering can change between boots.
7. **Forecast tiles could show invented temperatures.** With no forecast value a tile read
   `72°` high and `58°` low.
8. **Late in the evening the forecast was a day out** (from the code, not observed). The day
   labels are counted from today, but once today has no forecast hours left the first value in
   the list is tomorrow's.
9. **The station model never checked a report's age,** and with no report the SLP meter's
   markers sat at mid-scale (1000 hPa) as if measured.
10. **Station names could read as weather** (from the code, not observed): the parser looked for
    weather codes inside any word, so `KSNA` would show snow. `KMEM` is not affected.

---

## Guide corrections to make in core

- §3.1: tri-hud has 55 palettes and two modes.
- §1.2 / §1.3a: `seasonal.json` is not a replacement for `seasonal_update.py`; use `events.json`.
- §1.2: the domain table is missing `airgradient`.
- §4.2: for a live throughput meter, OSA uses `${downspeedf}` / `${upspeedf}`, not `/sys` deltas.
