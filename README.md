# gtex62-tri-hud-e

The core-native conversion of [gtex62-tri-hud](https://github.com/GTex62/gtex62-tri-hud), a
full-width tactical HUD drawn with Cairo, with its data supplied by
[gtex62-core](https://github.com/GTex62/gtex62-core).

![tri-hud-e in dark mode with the midnight wallpaper and the atmos bottom section](screenshots/tri-hud-e-main-dark-midnight.jpg)

**Status:** version 0.1.0. All panels are converted. See [docs/conversion-runbook.md](docs/conversion-runbook.md).

## Requirements

- [gtex62-core](https://github.com/GTex62/gtex62-core) and
  [gtex62-shared-assets](https://github.com/GTex62/gtex62-shared-assets), cloned into
  `~/.config/conky/` beside this repo
- Conky with Lua and Cairo support (`conky-all` on Debian, Ubuntu and Mint)
- `jq` and `python3`
- `feh` to set a wallpaper at launch (optional)
- Fonts: run `~/.config/conky/gtex62-core/scripts/install-fonts.sh`. If you own Eurostile LT Std
  or Berthold City, the suite uses them automatically.

## Launch

```bash
scripts/start-conky.sh
```

It stops any running main suite (SitRep and Doctor keep running), asks for mode (dark or
light), palette and wallpaper, then starts this one. Missing runtime config is created on the
first run.

## Settings

- **Monitor:** `theme.monitor_head` in `theme/tri-hud-theme.lua` (`0` primary, `1` secondary).
- **Size:** `theme.scale` in the same file.
- **Bottom section:** `theme.ap_section_mode` in the same file. `"atmos"` shows air quality,
  traffic and solar meters; `"ap"` shows two animations, which are decoration only (phrases in
  `theme/nexus_array_phrases.csv`).
- **Traffic meters:** optional, for a pfSense router. Set `ifaces = true` under
  `[providers.pfsense]` in `~/.config/gtex62-core/core.toml`; otherwise they read `OFF`.
  Interfaces and scales are in `theme.traffic_meters`.
- **Screenshots:** before sharing one, set `theme.screenshot.wan_ip` to a placeholder and restart,
  then set it back to `""`. It masks the WAN address only.
