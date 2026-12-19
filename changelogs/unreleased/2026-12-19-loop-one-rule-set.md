# Loop lab: one current recording format

R3-LOOP-ONE-RULE-SET M1 (LL-21, D-224).

### Changed

- Loop recordings carry the kernel version (`loop-kernel-0.2.0`), a rules fingerprint and the
  chosen setup, universe and star catalogue in a seven-key header. Only canonical setups can be
  recorded; quiet-crew and customised test games remain available through the unrecorded API.
- The five setup ids are `sol`, `test-dilemma`, `canon-standard`, `canon-hard` and
  `canon-harshest`. Fresh play still defaults to canon-standard.
- Replay, resume and picture adoption refuse recordings from other kernels or fingerprints.
  The original transcripts remain readable. The current Sol and canon games retain their
  outcomes, with updated recording identities.
- `make play-quick` checks the rules probe, and it and `make ci-loop` require a committed kernel
  version bump when the rules fingerprint changes. The guard checks missing history under CI
  and fails if it cannot establish the base.
