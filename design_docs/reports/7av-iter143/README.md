# Row 7av M3–M5 evidence (iterations 142–143, 2026-12-03)

Design: `design_docs/planned/r1/m4-7av-publish-and-pin.md` (Appendix B and C). Raw logs stay in the controller's scratch (`~/scratch_i141/ctl142/` on the Studio).

- `registry-social_dynamics.json`, `registry-crew_core.json`: the registry's metadata for 0.4.1 and 0.6.1, extracted from `/api/packages/sunholo/<name>` after each upload. Both equal the design's Appendix A release table.
- `final-gates-summary.txt`: the final paired package gates on the merged trees (social `a9c9d2f`, crew `b3d679b`), pinned v0.56.1 and registry validator v0.64.1: test counts, file counts, `no gates`, dry-run hashes.
- `reply-identity.sha256`: Appendix B reply check on the iteration-108 input: old pins (`f0c15e4b`) and new pins (`1fa82674`) give the same 640-line reply.
- `decision-<pair>-<old|new>.log`: Appendix B decision-day series (tick 460, 50 calls; control tick 459), each with its one-minute load.

| Pair | Old pins (ms/call) | New pins (ms/call) | Old − new |
|---|---|---|---|
| 1 | 118.44 | 80.20 | 38.24 |
| 2 | 113.64 | 84.72 | 28.92 |
| 3 | 108.16 | 73.34 | 34.82 |
