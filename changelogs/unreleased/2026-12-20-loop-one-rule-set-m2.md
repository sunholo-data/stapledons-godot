# Loop lab: one current rule set (compatibility switches folded)

R3-LOOP-ONE-RULE-SET M2 (LL-21, D-224).

### Changed

- Folded the eleven legacy compatibility switches (`hotRadiators`, `beacons`, `chartFinds`,
  `voyageView`, `surveyRules`, `hopSpeeds`, `sweepCards`, `holeHunt`, `counselRules`,
  `societyRules`, `contactRules`) into the single current rule set and removed their legacy
  branches, version selectors and obsolete test fixtures.
- Shrunk `Setup` in `sim/loop/types.ail` from 22 fields to 11 (`setupId`, `universe`,
  `earthClockYears`, `endAge`, `maxCandidates`, `testDilemmaAt`, `life`, `destRank`, `opening`,
  `difficulty`, `stars`), updated `sim/loop/CONTRACT.md`, and wired the read-only structural
  guards (`tools/loop_one_rule.sh noLegacyBranches`) into `make play-quick` and `make ci-loop`.
- Current games are unchanged: `kernelVersion()` (`loop-kernel-0.2.0`), `rulesFingerprint()`
  (`a529491958e80445`) and the committed Sol and canon goldens are byte-identical.
