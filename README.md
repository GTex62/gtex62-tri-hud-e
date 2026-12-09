# gtex62-tri-hud-e

`gtex62-tri-hud-e` is the core-native conversion of
[gtex62-tri-hud](https://github.com/GTex62/gtex62-tri-hud), built for the shared
[`gtex62-core`](https://github.com/GTex62/gtex62-core) engine model.

Tri-HUD-E is a full-width tactical HUD drawn with Cairo: a calendar strip,
network and system rails, weather and a station model, and bottom arrays. The
suite owns the visual language and panel composition. The engine owns the runtime
model, provider orchestration, normalized cache, and shared setup.

**Status:** version 0.1.0. All panels are converted. See
[docs/conversion-runbook.md](docs/conversion-runbook.md).

## Table of Contents

- [Purpose](#purpose)
- [Screenshots / Design References](#screenshots--design-references)
- [Features](#features)
- [Requirements](#requirements)
- [Installation](#installation)
- [Quick Start](#quick-start)
- [Configuration](#configuration)
- [Runtime Model](#runtime-model)
- [Repository Layout](#repository-layout)
- [Panel Map](#panel-map)
- [Customization](#customization)
  - [Monitor and scale](#monitor-and-scale)
  - [Bottom section](#bottom-section)
  - [Palette](#palette)
  - [Pollen](#pollen)
- [Troubleshooting](#troubleshooting)
- [License](#license)

## Purpose

The older gtex62 suites are self-contained: each suite carries its own config
examples, cache helpers, fonts, icons, provider scripts, and diagnostics.
Tri-HUD-E uses the newer engine split:

- `gtex62-core` owns shared runtime behavior and machine-specific setup.
- `gtex62-shared-assets` owns reusable fonts, wallpapers, icons, and shared
  data assets.
- `gtex62-tri-hud-e` owns only Tri-HUD-specific layout, drawing, suite view
  models, documentation, and Conky entrypoints.

General architecture, provider contracts, cache roots, and bootstrap behavior
are documented in [`gtex62-core`](https://github.com/GTex62/gtex62-core). This
README keeps the suite-level facts close at hand without copying the engine
manual.

## Screenshots / Design References

![tri-hud-e in dark mode with the midnight wallpaper and the atmos bottom section](screenshots/tri-hud-e-main-dark-midnight.jpg)

*Dark mode with the midnight wallpaper and the `atmos` bottom section.*

## Features

- Single full-width Conky window drawn with Cairo.
- Calendar strip, sky line, and network and system rails.
- Weather, METAR/TAF text, and a station model.
- Bottom section with air quality, traffic and solar meters, or two decorative
  animations.
- Optional pfSense traffic meters.
- Dark and light modes with selectable palettes and shared wallpapers.
- Engine-driven cache model using shared provider outputs under
  `~/.cache/gtex62-core/`.

## Requirements

Base runtime:

- Conky with Lua + Cairo support, for example `conky-all`
- `bash`, `jq`, `curl`
- `python3` (3.11 or newer recommended; `jq` and `python3` are checked at launch)
- PyEphem (`python3-ephem`) for the core astronomy and calendar providers
- `lm-sensors` for CPU temperature where available
- `feh` if you want the launcher to apply shared wallpapers

Fonts:

- Install the shared fonts with the core font helper (see
  [Installation](#installation)). `fonts-symbola` and `fonts-urw-base35` supply
  the symbol and monospace faces.
- If you own Eurostile LT Std or Berthold City, the suite uses them
  automatically.

Optional data sources:

- OpenWeather API key for weather and forecast.
- AirNow API key for AQI.
- Aviation station identifiers for METAR/TAF output.
- SSH target for pfSense-backed network data.
- Ookla `speedtest` CLI when manually refreshing speedtest snapshots.
- `nvidia-smi` for NVIDIA GPU data.

Shared repositories expected next to this suite:

```text
~/.config/conky/
├── gtex62-core/
├── gtex62-shared-assets/
└── gtex62-tri-hud-e/
```

## Installation

Install system packages. Debian / Ubuntu / Mint example:

```bash
sudo apt update
sudo apt install -y conky-all jq curl python3 python3-ephem lm-sensors feh fonts-symbola fonts-urw-base35
sudo sensors-detect || true
```

Clone the engine, shared assets, and suite into the Conky config root:

```bash
mkdir -p ~/.config/conky
cd ~/.config/conky
git clone https://github.com/GTex62/gtex62-core.git
git clone https://github.com/GTex62/gtex62-shared-assets.git
git clone https://github.com/GTex62/gtex62-tri-hud-e.git
```

Install fonts from shared assets. Run it once after cloning:

```bash
bash ~/.config/conky/gtex62-core/scripts/install-fonts.sh
```

## Quick Start

Bootstrap the runtime config:

```bash
cd ~/.config/conky/gtex62-tri-hud-e
bash scripts/bootstrap-runtime.sh
```

Edit the main local config file:

```bash
$EDITOR ~/.config/gtex62-core/site.toml
```

Then launch Tri-HUD-E:

```bash
bash ~/.config/conky/gtex62-tri-hud-e/scripts/start-conky.sh
```

The launcher stops any running main suite (SitRep and Doctor keep running), asks
for mode (dark or light), palette and wallpaper, and then delegates to:

```text
~/.config/conky/gtex62-core/bin/gtex62-core-launch --suite tri-hud-e
```

Missing runtime config is created on the first run.

## Configuration

Most local setup belongs in one file:

```text
~/.config/gtex62-core/site.toml
```

Use it for:

- API keys
- home latitude, longitude, and timezone
- primary network interface
- VLAN labels and hosts
- speedtest baseline/fallback tier
- aviation stations
- pfSense SSH target and interface names

Domain profile files still exist under:

```text
~/.config/gtex62-core/profiles/
```

Those profiles are for domain-specific overrides. A normal install should not
require editing a pile of suite-local files.

Runtime suite binding lives at:

```text
~/.config/gtex62-core/suites/tri-hud-e.toml
```

The traffic meters are optional and need a pfSense router. Set `ifaces = true`
under `[providers.pfsense]` in `~/.config/gtex62-core/core.toml`; otherwise they
read `OFF`. Interfaces and scales are in `theme.traffic_meters`.

## Runtime Model

Standard engine roots:

```text
config  ~/.config/gtex62-core/
data    ~/.local/share/gtex62-core/
cache   ~/.cache/gtex62-core/
assets  ~/.config/conky/gtex62-shared-assets/
```

Compatibility environment variables are still exported for older helpers, but
new code should prefer:

- `GTEX62_CONFIG_DIR`
- `GTEX62_CACHE_DIR`
- `GTEX62_CORE_DIR`
- `GTEX62_SHARED_ASSETS`
- `GTEX62_SUITE_ID`

See the core README and docs for provider schemas and cache contracts:

- [gtex62-core README](https://github.com/GTex62/gtex62-core#readme)
- [Core Architecture](https://github.com/GTex62/gtex62-core/blob/main/docs/architecture.md)

## Repository Layout

```text
gtex62-tri-hud-e/
├── suite.toml      # suite identity, entrypoints, shared asset roots
├── README.md
├── docs/           # conversion notes
├── lua/
│   ├── suite/      # Tri-HUD-derived view models over engine cache
│   ├── ui/         # chassis and panel drawing
│   └── widgets/    # Conky Lua entrypoint
├── screenshots/
├── scripts/        # launch and bootstrap helpers only
├── theme/          # layout, panels, palettes, and visual theme
└── widgets/        # Conky config entrypoint
```

## Panel Map

`Calendar strip`
: the calendar row across the HUD.

`Sky line`
: the sky flattened to a strip above the title, with the part above the horizon
  in the middle.

`Top row`
: title and clock, labeled readouts, speed test and CPU temperature.

`Network and system rails`
: network and system meters.

`Weather`
: current weather, METAR/TAF text, and station model.

`Bottom section`
: air quality, traffic and solar meters, plus the `FLORA` and `SPORE` pollen
  meters, or the decorative animations (see [Bottom section](#bottom-section)).

## Customization

Start with these files:

- [theme/tri-hud-theme.lua](theme/tri-hud-theme.lua): monitor, scale, fonts,
  meters, bottom section, and screenshot overrides.
- [theme/panels.lua](theme/panels.lua): panel positions and box geometry.
- [theme/tri-hud-layout.lua](theme/tri-hud-layout.lua): window size and
  placement.
- [theme/tri-hud-palettes.lua](theme/tri-hud-palettes.lua): palettes.
- [widgets/tri-hud-main.conky.conf](widgets/tri-hud-main.conky.conf): Conky
  window and update interval.

Restart the suite after editing a theme file.

### Monitor and scale

- **Monitor:** `theme.monitor_head` in `theme/tri-hud-theme.lua` (`0` primary,
  `1` secondary).
- **Size:** `theme.scale` in the same file.

### Bottom section

`theme.ap_section_mode` in `theme/tri-hud-theme.lua` picks what the bottom
section shows. `"atmos"` shows air quality, traffic and solar meters; `"ap"`
shows two animations, which are decoration only (phrases in
`theme/nexus_array_phrases.csv`).

Before sharing a screenshot, set `theme.screenshot.wan_ip` to a placeholder and
restart, then set it back to `""`. It masks the WAN address only.

### Palette

The launcher asks for mode and palette and remembers the last choice. Palettes
are defined in [theme/tri-hud-palettes.lua](theme/tri-hud-palettes.lua).

Data customization belongs in `~/.config/gtex62-core/site.toml` unless the
change is truly suite-specific.

### Pollen

The `FLORA` and `SPORE` meters show a typical year, not live readings: the table
has one row per day, and the meters show today's. The bundled tables, in
`gtex62-shared-assets/data/pollen/`, are Memphis-area reference data. If you live
somewhere else, make your own:

1. Generate a CSV for your area from local pollen data, or with an AI model and
   the prompt below. An AI-made table is an estimate, so compare it with a local
   pollen calendar.
2. Save it in `~/.config/conky/gtex62-shared-assets/data/pollen/`, for example
   `pollen_portland_or.csv`.
3. In `theme/tri-hud-theme.lua`, set `theme.biome.pollen.files` to your file:
   `files = { "pollen_portland_or.csv" },`
4. Restart the suite. If the meters have no markers, check the file name.

Example prompt (change the place and file name):

```text
Generate a CSV file for a Conky pollen memory table for the Portland, Oregon metro area.

Requirements:
- Output only CSV data, no markdown fences or explanation.
- Include a header row.
- Columns must be: doy,tree,grass,weed,mold
- Provide one row for every day of the year from 1 to 365.
- tree, grass, weed, and mold values should be normalized integers from 0 to 100.
- Use realistic seasonal pollen and mold-spore patterns for Portland, Oregon, with smooth
  transitions rather than abrupt jumps.
- Peak tree pollen should be in spring, grass pollen in late spring to early summer, weed pollen
  later in summer, and spores highest in warmer/damper parts of the year.
- Keep winter values low but not necessarily zero.
- Make the file usable as-is for a local file named pollen_portland_or.csv.
```

## Troubleshooting

Create any missing runtime config from core (existing files are kept):

```bash
bash scripts/bootstrap-runtime.sh
```

Check provider outputs:

```bash
find ~/.cache/gtex62-core/shared -maxdepth 3 -type f | sort
```

If a panel is blank, check the matching core provider cache first. Tri-HUD-E
panels render derived views from engine cache; they should not need suite-local
copies of provider data.

## License

See [LICENSE](LICENSE).
