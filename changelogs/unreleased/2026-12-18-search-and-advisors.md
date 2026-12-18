# Loop lab: the hunt for lone black holes and the crew's counsel, together

R3-LOOP-SEARCH (D-217, design_docs/planned/r3/loop-search-and-advisors.md), Mark, 2026-12-18
("yep combine and merge in so I can play test").

- **The watch for dark lenses** (H1-H4, H6): the hidden truth holds the literature's population of
  lone black holes; at rest `O` opens the watch card (H1, H5, H10: both clocks, the mass, the ship's
  forecast with its range); a found hole is a destination and, once reached, a sweep site; the
  voyage lens shows the coverage. Header `"hole_hunt":1`, `Setup.holeHunt`.
- **The crew's counsel** (H9, H13, H14): the five featured crew (and a named apprentice) each back a
  legal key by their agenda, from the View only; the strip shows by itself on search cards and on
  `C` elsewhere; taking or passing over counsel on a search card moves their departments a little.
  Header `"counsel":1`, `Setup.counselRules`.
- **Counsel on the watch**: the watch card is a search card (`counsel.cardFor` kind `"watch"`), so
  the strip shows under it: the engineer is for it (no drive mass), the medic weighs the crew's years
  and the captain's milestones, the analyst the forecast's finds per year, the pilot getting on our
  way, the counselor the calm of a ship at rest.
- **Five voices, not one**: each advisor says how sure they are in their own words for every
  confidence band and claim (no digits); no two advisors on one card share a clause
  (`counsel_test counselVoicesDiffer`). The strip's agendas line up under keys of any length.
- **Where a found hole is**: its card shows the fitted distance with its range from the fit's own
  error ("28 ly (21–40)", two standard deviations of the parallax; records only, D-68) and a line
  that a single sighting places it roughly; its chart row shows the range. Seen where it is, the
  range closes.
- **Firewall**: R8 keeps the lone-hole population to truth.ail and step.ail; R9 keeps the counsel
  to the View; every control of both is kept.
- Runs recorded before either header flag replay as played (`make play-replay`).
