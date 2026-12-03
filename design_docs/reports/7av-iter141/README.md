# Row 7av/7bh, iteration 141: the crew_core 0.6.1 release candidate (M1, judged in M2)

Nothing in this directory is published. It holds the M1 handoff so that a later slot can run
M3–M5 (Appendix C, N1–N8) without rebuilding anything.

- `crew-0.6.1-from-f16eec7.patch`: the whole crew_core 0.6.1 delta against ailang-packages main
  `f16eec7` (12 files). It covers the iteration-140 M1 delta, the seven contract fixes with their
  witness tests, and PR #207's ruleSource hunk. Rebuild it with:
  `git -C <ailang-packages> archive f16eec7 packages/crew-core | tar -x -C T && (cd T && git apply -p1 <patch>)`.
- `crew-0.6.1-tree.sha256`: the SHA-256 of every file in the resulting tree, excluding `.ailang/`
  (33 files). The patch was applied to a fresh archive and compared with this list (identical).
  The executor's tree, the judge's independent rebuild and `.snap/M1` all match it. The
  controller's earlier tree differs only in the lock's `generated_at`, which is not in any release
  hash.
- Release hashes, measured by both v0.56.1 and v0.64.1 `publish --dry-run`, equal the design's
  release table: content `sha256:ec44cb78…3ec4`, interface `sha256:e69f074b…30e4`, tarball
  `sha256:4af785dd…b7b8`.
- Judge: `.ailang/state/evaluations/eval_R1-7AV-PUBLISH-PIN_round_1_sonnet_iter141.json`
  (Sonnet, 91 PASS).
