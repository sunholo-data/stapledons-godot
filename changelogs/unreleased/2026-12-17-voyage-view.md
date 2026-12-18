# Loop lab: arrival results on the chart, and the voyage lens

Mark, 2026-12-17: "when we visit a planet and see its reality, does the star chart etc update so we
know e.g minds % go to 0 when we know there isn't - and we get an icon saying we visited? I guess we
need a way to track the ships route over time to get an idea on what we have surveyed or not".

- **What arriving found** (`FindView.found`, `types.FoundView`, from the ship's own arrival report:
  D-68). A world the ship arrived at no longer shows the light's odds in its life and minds columns:
  life `✓ found` or `none seen`; minds `◆ found` (minds with or without technology), `gone` (only
  their end was seen: ruins, an ecocide, a departure) or `none seen`. The row says `◎ visited` (`◎`
  below 72 columns), the √-distance strip has a `◎ visit` row, the destinations' plot draws the
  visited worlds within its scale (`◎`, at 100 % where life was found), and a picked visited find
  shows both, labelled: "what arriving found" and "the light says now".
- **The interest order** (`Interest.visit`): a world where minds were found leads; one where none
  were seen follows every world not visited. The galaxy-wide minds estimate already learns from
  arrivals (`arrivals_learned`) and is unchanged.
- **The voyage lens** (`View.voyage`, `types.VoyageView`): the chart's last lens (`k`), or `V` from
  any panel (again: the destinations). A summary ("swept 60% of the sky to 300 ly from the hole ·
  2 lens looks · 2 worlds visited · 1,100 finds"), two top-down braille maps (the route at true scale with
  the stops numbered, the worlds looked at by lens and the ship; the reach with Sol at the centre on a
  √ scale, each sweep's circle dense where it has swept and dotted where not), then every stop, sweep
  and lens look in Earth's order with both clocks. Sweeps now record where and when they began
  (`SweepDone.from`, `shipYears`, `earthYears`) and lens looks the ship's clock (`LensLook.shipYears`).
- **Versioned**: `Setup.voyageView`, header `"voyage_view":true` in every new game. A run recorded
  before it replays with none of it, byte for byte (`make play-replay`).
- Help (`?`) lists `V` and `◎ visited`; the moving-about row offers `V voyage`.
