# Conversion Runbook: gtex62-tri-hud-e

Working record for the conversion. Background: [phase0-audit.md](phase0-audit.md),
[phase1-decisions.md](phase1-decisions.md), and core's
[legacy-suite-conversion-guide.md](../../gtex62-core/docs/legacy-suite-conversion-guide.md).

---

## Phase 2 — scaffold (2026-12-08)

| Item | State |
| --- | --- |
| `suite.toml`, README, LICENSE, `.gitignore` | Done |
| Binding template `gtex62-core/examples/runtime/suites/tri-hud-e.toml.example` | Done, not committed in core |
| `scripts/bootstrap-runtime.sh`, `scripts/start-conky.sh` | Done |
| Palette catalog (55 palettes, dark/light) | Done |
| Theme, layout, panels files; window conf; placeholder renderer | Done |

**Checked:** shell and Lua syntax; bootstrap into a scratch config folder; `start-conky.sh` with
stubbed `pkill`, `feh` and launcher (choices remembered, palette override, bad override,
companions left running); offscreen render in two palettes and both modes.

**Real desktop (2026-12-08):** the maintainer launched the suite. The main window and the core
provider loops started, the shared caches were updating (including `pfsense` `ifaces.json`), and
the window sat on monitor 1. Transparency has not been checked.

---

## Panels, in order

Each one: audit the legacy code, wire the core data, move geometry to `panels.lua`, port the
drawing, handle missing and stale data, compare with legacy, then mark it Done.

| # | Panel | Core data | State |
| --- | --- | --- | --- |
| 1 | Chassis frame: rails, connectors, accent lines, rail labels | — | Done; checked on desktop |
| 2 | Calendar strip, season band, DST line, event notes | `calendar` | Done; checked on desktop |
| 3 | Top row: stacks, title, time, date, CPU temperature, speed test | `system`, `network`, `net`, `time`, `connectivity` | Done; checked on desktop |
| 4 | Celestial line | `orb` | Done; checked on desktop |
| 5 | Network meters: LIVE, PING, VLAN | `net` | Done; checked on desktop |
| 6 | System meters: disks, GPU, CPU | `system` | Done; checked on desktop |
| 7 | Weather: current, forecast, sunrise and sunset | `weather`, `orb` | Done; checked on desktop |
| 8 | Station model and SLP meter | `aviation` | Done; checked on desktop |
| 9 | METAR and TAF text | `aviation` | Done; checked on desktop |
| 10 | Atmos Array | `air` | Done; checked on desktop |
| 11 | Biome Array: solar and pollen | `solar`, shared pollen CSV | Done; checked on desktop |
| 12 | Traffic meters | `pfsense` | Done; checked on desktop |
| 13 | `ap` mode: Pulse Nodes and Nexus Array | — | Done; checked on desktop |

**Panel 1 (2026-12-08):** `lua/ui/chassis.lua` draws the frame, `lua/ui/draw.lua` holds the shared
helpers, and positions are in `panels.chassis`. Offscreen renders matched the legacy chassis code
pixel for pixel (legacy top-row text and meters removed from the copy) in tactical dark (`atmos`
and `ap`), cobalt_term light (`atmos`) and midnight light (`ap`). Later panels take their anchor
points from `chassis.geometry()`. Legacy paints the Atmos and Biome meters *before* the bottom
connectors, so check for overlap when porting panels 10 and 11.

**Panel 2 (2026-12-08):** `lua/suite/calendar.lua` reads core `calendar` `events.json` (re-read
every 60 s); `lua/ui/calendar.lua` draws it. Core's event list matched the legacy one, and legacy
had no extra events of its own. Offscreen renders matched legacy pixel for pixel on five 2026
dates (year boundary, DST start, summer, autumn, today), against a legacy copy with one fix:

- Legacy counted dates inside DST one day early, which shifted those month, season and DST marks
  by a day (about 4 px). The port uses the correct day of year.

Also changed: season names flip in the southern hemisphere (latitude from `orb`, as
`gtex62-tech-hud-e` does). Without `events.json` there are no event notes, seasons use fixed
dates and DST comes from the system clock.

**Panel 3 (2026-12-08):** `lua/suite/top_row.lua` (data) and `lua/ui/top_row.lua` (drawing);
`lua/suite/cache.lua` reads core's caches without starting processes and is for later panels too.
Given the same made-up values, offscreen renders matched legacy pixel for pixel in cobalt_term
light and tactical dark (celestial line and meters excluded).

- CPU temperature is now core's average of the CPU cores. Legacy showed another sensor (audit,
  fault 6), so figures read lower than before.
- A readout shows `---` when core has no value or its provider has stopped.
- Speed test: core runs it (`connectivity` profile). A result more than 7 days old keeps its
  figure and age but shows no difference from baseline; legacy showed the 500 fallback as if
  measured.
- The CPU high/low history is now `~/.cache/gtex62-core/suites/tri-hud-e/sys/cpu-temp.log`.

**Panel 4 (2026-12-08):** `lua/suite/orb.lua` (positions; panel 7 will want its rise and set
times) and `lua/ui/celestial.lua`. Offscreen renders matched legacy pixel for pixel in
cobalt_term light: day, before dawn, evening, bunched planets, and a moon that sets before its
next rise. The legacy copy had its OpenWeather sunrise lookup switched off, because the sun now
comes from `orb` like the moon. Symbols are hidden if `orb` data is over three minutes old.
Without the Astronomicon font, Unicode symbols are used (legacy would have drawn letters). The
unused planet-circle and debug options were not ported.

**Panel 5 (2026-12-08):** `lua/suite/net.lua` (readings), `lua/ui/network_meters.lua`, and
`lua/ui/meter.lua` with the meter parts for panel 6 and later. Given the same readings, offscreen
renders matched legacy pixel for pixel: normal, off-scale and zero readings, light and dark.

- A failed or stale ping now has no marker (PING shows `---`). Legacy drew it as 0 ms, the best
  possible reading.
- VLAN columns follow the order of core's VLAN hosts. The `10`-`50` captions are in the theme.
- LIVE traffic reads Conky's own counters, which cannot be exercised offscreen: check it moves.
- The PING dashes are 2 px thick, the others 1 px, as legacy drew them.

**Panel 6 (2026-12-08):** `lua/suite/system.lua` (readings) and `lua/ui/system_meters.lua`. The
two meter shapes moved into `lua/ui/meter.lua`, shared with panel 5. Given the same readings,
offscreen renders of panels 5 and 6 matched legacy pixel for pixel, light and dark.

- A disk that is missing or not mounted, a missing GPU, or a stopped provider now leaves no
  marker (GPU shows `---`). Legacy drew 0.
- GPU readings follow core's one-second refresh; legacy asked `nvidia-smi` every 10 s.

**Panel 7 (2026-12-08):** `lua/suite/weather.lua` (data), `lua/ui/weather.lua` (drawing), and
`orb.sun_today()` for sunrise and sunset. Icons come from `gtex62-shared-assets`
(`owm_maroon`, identical to the legacy copies). Given the same made-up conditions, offscreen
renders matched legacy pixel for pixel in four cases, light and dark. Today's high and the
daytime icon follow the same rules as `gtex62-tech-hud-e`.

- Current conditions show `---` an hour after core's last good fetch; the forecast after 12 hours.
- Missing forecast values show `---` (a lone `-` still means today's high has passed). Legacy
  could show invented or day-shifted figures (audit, faults 7 and 8).
- Late in the evening core's list has no entry for today and only five later days, so today's
  low and the sixth tile can read `---`.
- Weather refreshes every five minutes (core's `weather` profile); legacy fetched every ten.
- The legacy title and brackets for this block were switched off and are not ported.

**Panel 8 (2026-12-08):** `lua/suite/aviation.lua` (parsing; panel 9 will add the METAR and TAF
text) and `lua/ui/station_model.lua`. The pressure meter reuses `lua/ui/meter.lua` with wider
bars. Given the same reports, offscreen renders matched legacy pixel for pixel: calm,
thunderstorm, snow with variable wind, and a 65 kt wind, light and dark.

- The station comes from core (`aviation` profile or `site.toml`); legacy fixed it in its theme.
- A report more than two hours old is not shown: the fields read `/`, and the meter has no
  markers or figures (audit, fault 9).
- Weather codes must make up a whole word (audit, fault 10).
- Without a sea-level pressure remark the altimeter setting stands in, as in legacy.
- Legacy options that were switched off (season tint, outer ring, calm circle, labels) are not
  ported.
- OCR-A draws "4" and "7" taller than the other digits. The maintainer chose to keep the font.

**Panel 9 (2026-12-08):** the text and its wrapping are in `lua/suite/aviation.lua` (replacing
the legacy shell scripts), drawn by `lua/ui/metar_taf.lua`. Given the same reports, offscreen
renders matched legacy pixel for pixel: plain, long remarks, an amended TAF with every change
group, an over-long TAF and very wide groups, light and dark.

- A METAR over two hours old, or a TAF past its valid period, shows `---`.
- "…" appears only when lines were left off; legacy also added it to a TAF that just fit.
- The advisories block was switched off in legacy and is not ported.

**Panel 10 (2026-12-08):** `lua/suite/air.lua` and `lua/ui/atmos.lua`, drawn only in `atmos`
mode. `lua/ui/meter.lua` gained the green "good" lines. Scales and green limits (legacy
`config/atmos_scales.env`) are in `theme.atmos`. Given the same data, offscreen renders matched
legacy pixel for pixel: normal, off-scale and model-only readings, light and dark, with no
overlap with the connectors.

- A missing or stale reading has no marker and no source square (the pairs show `---`). Legacy
  drew the gas columns at 0.
- The index square uses AirNow's index for up to two hours (legacy: one, which hourly data often
  exceeds), else OpenWeather's. Legacy would have misread an AirNow index of 5 or less.
- PM1 is PM10, as in legacy; the captions are shortened.

**Panel 11 (2026-12-08):** `lua/suite/biome.lua` and `lua/ui/biome.lua`, drawn only in `atmos`
mode, using the existing meter shapes. Given the same figures, offscreen renders matched legacy
pixel for pixel: day, night and full-scale, light and dark.

- Pollen follows OSA: `pollen_mem_v2.csv` from `gtex62-shared-assets`, else v1. Legacy read v1,
  so the pollen figures differ from the old suite.
- Missing or stale solar readings, or a missing pollen table, leave no marker (pairs show
  `---`). Legacy drew 0.
- The pollen table is a typical year for Memphis, not a measurement.
- UV and radiation are Open-Meteo's, as in OSA, with core's weather-based estimate as the
  fallback. Legacy estimated both itself, and its UV ignored cloud and season (11 at any clear or
  cloudy noon), so UV now reads lower than in the old suite.

**Panel 12 (2026-12-08):** `lua/suite/pfsense.lua` (rates from `ifaces.json`),
`lua/ui/traffic_meters.lua`, and `lua/suite/core_flag.lua` (copied from `gtex62-tech-hud-e`).
The meters are the same pair shape as panel 5. Scales per interface are in
`theme.traffic_meters`. Given the same rates, offscreen renders matched legacy pixel for pixel,
light and dark, with smoothing off on both sides; smoothing was checked separately.

- Core works out the rates, so the suite no longer subtracts byte counters or runs `jq`.
- Poller switched off (`ifaces` in `core.toml`) or profile disabled: readings show `OFF`.
- Sample over 10 s old, SSH gate tripped or an error: `---` and no markers. Legacy showed `000`
  before the first sample and held the last figures when fetching stopped.
- `DN` is traffic into the router on that interface, as legacy had it. For WAN that is
  download; for the five VLANs it is what their devices are sending. So `DN` is pfSense's "in"
  and `UP` its "out"; checked against the pfSense Traffic Graphs.
- No per-interface color roles (guide 1.4): all meters share the meter tones.

**Panel 13 (2026-12-08):** `lua/ui/ap_pulse_nodes.lua`, `lua/ui/nexus_array.lua` and
`lua/suite/nexus.lua` (phrases). The phrase file moved to `theme/nexus_array_phrases.csv`.
Neither reads core data. Offscreen renders matched legacy pixel for pixel at six moments of the
animation, light and dark.

- Planet positions are not matched to legacy by the clock: its time arithmetic was six hours out
  (matched in the test only). They are decoration at any speed.
- Legacy options that had no effect or were off were not ported (planet starting angles, pie
  outlines, a second drawing of the equator, the "rotate" animation mode).

---

## Core issues found

Fixed in core on 2026-12-08 (changelog, "Unreleased"): the system collector reported the root
disk's figures for an unmounted disk, and a hung network share could stall its other readings.
This suite keeps its own mount check.

Not changed; for the maintainer to decide:

- The system collector's disk list (`/ROOT`, `/SWAP`, `/EFT`, `/NAS`, `/WD`) is fixed in code with the maintainer's
  mount paths, so other users cannot choose their disks.
- `lua/runtime/fonts.lua` remembers which fonts are installed in `runtime/font_cache.txt` for
  good, and `scripts/install-fonts.sh` does not clear it. Someone who launches a suite before
  installing the fonts keeps the fallbacks until the file is deleted.

---

## Faint items, left as legacy draws them

Darker light-mode colors were tried on 2026-12-08 and removed: the maintainer finds them not too
bad and will revisit later.

- Calendar weekend days and season name (light mode)
- Top row UTC line and date (light mode)
- Sky line planet symbols (light mode)
- VLAN and CONTAINMENT meter brackets and rails (light mode)
- Weather icons, city, sunrise and sunset, forecast weekdays and dates (light mode)
- Station model "N", small compass ticks and present-weather symbol (light mode)
- Speed test and CPU temperature figures, in some light palettes
- Atmos AirNow source squares are black, so they do not show on a dark background (dark mode)
- `ap` mode phrases and orbit rings, dim where the accent is dark (tactical dark)

---

## Final scan (2026-12-08)

The guide's Phase 8 checklist and
[suite-conversion-final-scan.md](../../gtex62-core/docs/suite-conversion-final-scan.md).

| Panel | Core-sourced | Colors from palette | Geometry | Dead code | Verdict |
| --- | --- | --- | --- | --- | --- |
| 1 Chassis | — | Yes | Matched legacy | None | Pass |
| 2 Calendar | Yes | Yes | Matched legacy | None | Pass |
| 3 Top row | Yes | Yes | Matched legacy | None | Pass |
| 4 Sky line | Yes | Yes | Matched legacy | None | Pass |
| 5 Network meters | Yes (LIVE: note a) | Yes | Matched legacy | None | Pass |
| 6 System meters | Yes | Yes | Matched legacy | None | Pass |
| 7 Weather | Yes | Yes | Matched legacy | None | Pass |
| 8 Station model | Yes | Yes | Matched legacy | None | Pass |
| 9 METAR/TAF | Yes | Yes | Matched legacy | None | Pass |
| 10 Atmos Array | Yes | Yes | Matched legacy | None | Pass |
| 11 Biome Array | Yes (pollen: note b) | Yes | Matched legacy | None | Pass |
| 12 Traffic meters | Yes | Yes | Matched legacy | None | Pass |
| 13 `ap` mode | — (decoration) | Yes | Matched legacy | None | Pass |

- a: LIVE reads Conky's own counters, as OSA does.
- b: pollen comes from the shared CSV, as in OSA.

Checked:

- All 12 profiles installed; every domain with a `status.json` reads `ok` (`orb` writes none).
- Bootstrap into an empty folder creates the binding and profiles; a second run changes nothing.
  A new install has the pfSense poller off, so the traffic meters read `OFF`.
- Offscreen renders ran without errors in both modes and both bottom sections, with the live
  cache, an empty cache and a bare font set.
- With only the fonts core installs (no Eurostile) the layout holds. `WX Symbols` is required for
  the station model.
- No addresses or secrets in the folder; no unused modules or copied assets; `conky.text` blank.
- Launcher: by reading the code and the PID files. It was not run from the sandbox.

Conky run from a terminal on the desktop (midnight light) printed no errors.

Also checked: a palette passed in `GTEX62_CONKY_PALETTE_OVERRIDE` is used, and an unknown one
warns and prompts. A dry run of `gtex62-conkystart` lists the suite and passes it the wallpaper;
it asks for its own mode and palette, because core cannot list a tone-ladder catalog. Doctor's
binding already covers every domain used here.

| Phase 8 group | Result |
| --- | --- |
| Data | Met (exceptions: notes a and b above) |
| Theme | Met |
| Rendering | Met, except the window position has not been re-measured |
| Launch | Met, except the running Conky processes have not been counted |
| Cleanup | Met |

Both open items, with the suite running:

```bash
xwininfo -root -tree | grep -i conky; pgrep -af conky
```

Expected: one process for `tri-hud-main.conky.conf`, with a 2322×1302 window centered on its
monitor.

---

## Measured values

| Item | Value |
| --- | --- |
| Legacy window | 2322×1302 at +759+429 on a 3840×2160 monitor (`xwininfo`, 2026-12-08) |
| Main window frame | 2312×1292; Conky adds 10 px each way, giving 2322×1302 |
| Placement | `middle_middle`, gap 0,0 (centered, as legacy) |

The first launch used a 2310×1290 frame (window 2320×1300). Restart after any layout change.

To measure the legacy window (starts only that window, then stops it):

```bash
d=$HOME/.config/conky/gtex62-tri-hud
CONKY_SUITE_DIR=$d conky -c $d/widgets/tri-hud.conky.conf & p=$!; sleep 5
xwininfo -root -tree | grep -i conky; kill $p
```

---

## Committing

The repository ships `theme.monitor_head = 0`. The maintainer's working copy uses 1, so
`git status` shows `theme/tri-hud-theme.lua` as changed; leave that line out of commits.
