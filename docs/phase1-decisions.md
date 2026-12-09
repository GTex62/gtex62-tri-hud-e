# Phase 1 — Conversion Decisions: gtex62-tri-hud

Per [legacy-suite-conversion-guide.md](../../gtex62-core/docs/legacy-suite-conversion-guide.md)
§Phase 1. Builds on [phase0-audit.md](phase0-audit.md). Decided with the maintainer on
2026-12-08.

---

## 1.1 Chassis Model — single chassis

| Process | Type | Panels | Rationale |
| --- | --- | --- | --- |
| `tri-hud-main` | Chassis | Everything in the legacy window, including the six traffic meters | The legacy suite is already one window with one coordinate space |

Not ported: `doctor.conky.conf` (replaced by `gtex62-doctor`).

**Bottom section: both modes are kept.** `ap_section_mode` stays a theme setting, `atmos`
(default) or `ap`. `ap` mode is animation only and needs no data.

**Monitor:** the suite ships with `monitor_head = 0`, like the other suites. The maintainer's
local copy uses 1 as an uncommitted change.

---

## 1.2 Domain Mapping

| Core domain | Feeds |
| --- | --- |
| `system` | Title, kernel/board/SPAN, CPU temperature, disk, GPU and CPU meters |
| `time` | Local and UTC time, date |
| `network` | LAN IP, DNS |
| `net` | WAN IP, VPN label, PING and VLAN meters |
| `connectivity` | Speed test snapshot |
| `calendar` | Calendar strip, season band, DST line, event notes |
| `orb` | Celestial line, sunrise and sunset |
| `weather` | Current conditions, forecast tiles |
| `aviation` | Station model, SLP meter, METAR and TAF text |
| `air` | Atmos Array |
| `solar` | Biome Array solar meters |
| `pfsense` | Traffic meters (`ifaces.json`) |

Not used: `astro` (`orb` already carries the legacy sky key names), `media`, `ap`, `vpn`,
`modem`, `mtr`, `alerts`, `airgradient`, `doctor`.

Suite-side data: LIVE throughput, CPU-temperature hi/lo history, today's forecast-high peak,
Nexus phrases, animations.

LIVE throughput follows OSA (`lua/suite/net.lua`): `${upspeedf}` / `${downspeedf}` on the
interface named by `net` `state.vars` `IFACE`. Meter scales stay tri-hud's own.

Pollen follows OSA: `pollen_mem_v2.csv` from `gtex62-shared-assets/data/pollen/`, falling back to
v1. Readings will differ from legacy tri-hud, which uses v1.

---

## 1.3 Decision Log

| Item | Decision | Reason |
| --- | --- | --- |
| All legacy chassis panels | Group (`tri-hud-main`) | Same window today |
| Traffic meters | Group, not a standalone pfSense window | Departs from guide §1.4: a second window would only need aligning. Suite still draws, core still fetches |
| AP Pulse Nodes, Nexus Array | Keep | Decoration, so the SitRep retirement rule does not apply |
| Doctor panel | Retired | → `gtex62-doctor` |
| Advisories block | Dropped | Disabled and its script is missing |
| Horizon arc and other dead code | Dropped | Audit §0.2 |

---

## Carried into Phase 2

- `suite_id = "tri-hud-e"`, directory and name `gtex62-tri-hud-e`
- One instance: `widgets/tri-hud-main.conky.conf`
- Palette catalog: tone ladder, 55 palettes, `dark`/`light` modes; the suite's
  `start-conky.sh` prompts for mode, then palette
- Fonts: core `lua/runtime/fonts.lua`; role table and metric shims in the suite theme
- Binding file: ship `examples/runtime/suites/tri-hud-e.toml.example` in core
- The traffic meters need an explicit disabled/stale state
