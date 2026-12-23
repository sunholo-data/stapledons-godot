# Judge report: iteration 213, row 7bq (PR #585, ac727035 on base de54b8fb)

Verdict: **PASS, 96/100. No blocking findings.**
Compiler: runtime/bin/ailang v1.0.0 (32083c8). Judge clone judge-1, left clean at ac727035.

## Score
| Category | Points | Note |
|---|---|---|
| Tests pass | 18/20 | All named gates green; sound-test not green as a whole target on this host (also red on base) |
| Lint clean | 10/10 | ailang check (inside sound-synth-check), uid-guard, python-guard |
| Acceptance | 30/30 | D-183 A: published, pinned, locked, 44 hashes reproduce |
| Code quality | 15/15 | 4 files, minimal; no waiver |
| Documentation | 13/15 | Fragment true and plain; no design doc or status move in this PR (queue row) |
| Design fidelity | 10/10 | |

## Claims
1. **No publish needed: CONFIRMED.** Private HOME, `ailang pkg add sunholo/audio@0.6.2` and `ailang lock` in an empty
   project; `diff -r` of the download against `git archive origin/main packages/audio` (71539d9, fetched) shows only
   "Only in ...: LICENSE, README.md, ailang.lock". content_hash c47d3a34... equals the repo lock. `pkg versions`: 0.6.2
   published 2026-12-15T02:19:27Z. Extra: `ailang pkg quality` on the merged source with v1.0.0: 273 tests passed, smoke
   passed, 0 refuted, "no gates". (`pkg provenance` says none recorded; "Published By" is blank.)
2. **Red on base, green at head: CONFIRMED.** Base tools/audio restored from de54b8fb: `make sound-synth-check` rc 2,
   TC_MATCH_002 at audio/0.6.0/recipe.ail:237:14 (no JInt arm) in review_main, synth_main, synth_test. Head: rc 0,
   "synth-ok 28ee28 VM = interpreter; 44 sounds regenerate byte for byte". Also `cmp` of every regenerated WAV against
   assets/audio/synth: 0 differ; 44 committed WAV sha256s match the manifest.
3. **Manifest: CONFIRMED.** `jq del(generator, generator_sha256)` gives identical shasum on base and head; all 44 rows
   read `sunholo/audio@0.6.2 c47d3a34...`, equal to the lock content_hash. `git diff --stat` on assets/audio/synth: empty.
   Regenerated part.json equals the committed one except the output path.
4. **Lock: CONFIRMED.** generator "ailang lock v1.0.0". A second `ailang lock` changed nothing (kept generated_at); a
   lock from scratch (file deleted, private HOME) moved only generated_at. `make deps` resolves 0.6.2.
5. **Teeth: CONFIRMED** (table below).
6. **Scope: CONFIRMED.** 4 files; no game code, no sound file, no waiver. The only game-read file touched is
   assets_synth.json, and the loader checks provenance fields for presence only (audio/sound_data.gd). Remaining "0.6.0"
   mentions are history (recipes.json / review_takes.json "about" text, synth_main.ail "since 0.6.0", implemented design
   docs, logs). tests/test_sound.gd's "sunholo/audio@0.5.0" is a synthetic fixture. The changelog fragment is accurate.

## Other gates
sound-levels rc 0 (47/0, strict VM = interpreter); sound-levels-parity rc 0 (40 cues, 5 guards, 0 differences);
sound-assets-check rc 0 (44 files, 0 failures); uid-guard rc 0 (566); python-guard rc 0 (25 allowlisted).
PR CI "fast tier": SUCCESS; mergeable.

## sound-test
Run alone each time (no other job of mine; host load 5 to 17 from other work).
- Head: 9 target runs, none rc 0. In several runs one of the two processes was 84/0. Failures: S2 beacon carrier
  (e.g. true D 0.070888 29.6 Hz want 28.4; receiver D 14.107 411.1 Hz want 400) and S2 pip timing.
- Base (tools/audio and data/audio from de54b8fb): 3 runs, one rc 0 (84/0 twice, cue log identical, 19 cues), two rc 2
  with the same S2 carrier failure.
- Judgment: this diff cannot plausibly cause it. The test does not use tools/audio, no WAV changed, and the manifest
  change is two provenance strings checked only for presence. The same failure reproduces on base. Head was never green
  here, so a green head sound-test is UNMEASURED; the sample is too small to compare failure rates.

## Mutations (`make sound-synth-check` unless noted)
| # | Mutation | Result |
|---|---|---|
| M1 | manifest sha256 of spire_hum | KILLED (rc 2) |
| M2 | recipe spire_hum layer 0 freq 55 to 56 Hz | KILLED (rc 2) |
| M3 | pin 0.6.0 with the new 0.6.2 lock | SURVIVES synth-check (rc 0); KILLED by `make deps` (rc 2, in ci-fast and test) |
| M4 | lock content_hash corrupted | KILLED (rc 2 at the check step) |
| M5 | manifest generator_sha256 zeroed on all rows | SURVIVES synth-check |
| M6 | one byte of committed spire_hum.wav | KILLED by `make sound-assets-check` (synth-check does not read committed WAVs) |
| M7 | last manifest row removed | KILLED (rc 2) |
| M8 | manifest loop.end - 1 on spire_hum | SURVIVES synth-check |

## Findings
Blocking: none.

Non-blocking (the first three are gate gaps that predate this diff):
1. sound-synth-check compares only id and sha256, so stale or wrong provenance (M5) passes it; nothing I ran checks that
   generator_sha256 equals the lock hash. A one-line jq comparison would close it.
2. It does not compare loop points or other manifest fields (M8). Whether another gate catches M8: UNMEASURED
   (only sound-synth-check was run against it).
3. Pin/lock drift is caught only by `make deps`, not by the gate itself (M3).
4. sound-test's mixer checks S2 (carrier, pip timing) are flaky on base and head on this host; worth a queue row.
   The PR body's description of this is fair.
