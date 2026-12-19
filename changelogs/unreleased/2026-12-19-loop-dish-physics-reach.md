# Loop lab: the dish hears every beacon aimed at the ship's star, to its link budget

R3-LOOP-DISH-PHYSICS-REACH (D-219, D-224; design_docs/planned/r3/loop-dish-physics-reach.md).

### Changed

- **Beacons at their physics reach** (DR-1..DR-3): on the cells catalogues (`reach-100pc-3`, `-4`)
  the builders a rest hears are no longer cut at the dish's leak reach (646.36 ly). Every world in
  the cells' 3,000 ly sphere whose beacon list holds the ship's star may be heard, as its link
  budget allows (`truth.farBeaconLayer`). In every selected and dial universe measured the list is
  shorter than the dish's reach, so nothing changes there and recorded runs replay as played.
- **One memo, Sol-centred where the list is long** (DR-6..DR-8, DR-13, DR-14): in a long-list
  universe the rare-candidate memo grows in disjoint Sol shells to the one radius both the dish and
  the beacon list need, so a game draws the sphere at most once; the dish's list there is in
  world-id order. A replacement under D-224: no catalogue id, `Setup` field or header flag.
- **A cheaper exact draw** (DR-5, DR-6a): the aged rare scan tests a slot's minds first and skips
  leaves inside a shell's inner sphere (`cells.cellRareCandidatesNearShellWith`,
  `lab_source.cellCandidatesShellAged`); its results are unchanged.
- **Firewall** (DR-11): R10 also bars clients from naming `farBeaconLayer`, `farNeedLy` and
  `cellCandidatesShell*`, with a control.
- **`make loop-far-beacons`** (DR-12): per seed 1..12 in select and pure universes, the list
  radius, the dish's reach, whether the far region is empty, the far builders and the far `QBeacon`
  records at the opening (probe `farbeacons`), then the pure openings' cost (probe `farcost`).
