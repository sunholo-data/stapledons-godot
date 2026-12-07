### Added

- Playable Reasons to Travel (R3-REASONS RT2b, RT4a/RT4b, RT5b/RT5c): protocol 2.19 `evidence` section carrying ship beliefs, ship needs, belief-weighted world offers propagated to arrival (enforcing D-11 with zero fit score or recommendation field), and leg costs leading with Earth years and ship years before mass.
- Galaxy map finder overlay (`ui/finder_overlay.gd`, wired into `ui/galaxy_map.gd`): evidence-kind marks fading with light age, picture/signal/resource filters, time-prominent reach rings, and Earth-time-first sorting with no "best" sort.
- Reason card wired into Navigation selection and commit preview (`ui/reason_card.gd`) with True/Processed spectrum toggle and ship-need rings, plus headless preview capture (`tools/finder_preview_capture.gd`) and tests (`make evidence-d68`, `make finder-ui-test`).

### Changed

- `bridge/sim_bridge.gd` and `sim/protocol.ail` advance session minor to `2.19` while keeping sessions at `2.18` and below byte-identical.
