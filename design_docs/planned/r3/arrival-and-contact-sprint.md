# R3 · Orbital survey and first contact repair sprint

[Design](arrival-and-contact.md) · Mark approved the scope and the shared private dev update on 13 December 2026. AILANG 1.0.0, installed prompt v0.16.21. Base `10596284`. Keep R0's flight transport and the existing observation and physics packages. Registry searches for observe, worlds, astronomy and contact identified no missing package primitive. The past seven days mix releases and generated files, so budget by verified flight and implementation steps.

## Execution

Begin each area with a failing case. M1 owns the chart and its controls. M2 owns the arrival renderer and artwork. M3 owns the simulation and wire schema. M4 joins their outputs in the live ship. M5 exercises the assembled build in an isolated profile. Estimates include tests, excluding adapting #543.

- [x] **M1 · Reachable course review** (~430 lines). Measure actual viewport hit testing at 1280×720 and 1401×757. Preserve host and planet, reachable footer, explicit refusals, delayed review and separate commitment. Run make arrival-course-test voyage-rewrite-boundaries.

- [x] **M2 · Survey and one consistent body** (~620 lines). Run make arrival-survey-test. Show observed facts only, matching lighting, rings and identity, bounded optional artwork and usable offline inspection.

- [x] **M3 · Authoritative exchange** (~950 lines). Run make contact-reply-test strict parity-v2 replay with real 2.23 requests and old sessions. Verify evidence, missing fields, idempotency, due-time visibility, trust and one dispatch.

- [x] **M4 · Arrival, action feedback and first reply** (~850 lines). Run make arrival-contact-test. Present one survey with next actions, show correct speaker, explicit waiting or refusal and one readable first response. Reopening must preserve the state.

- [ ] **M5 · Playtest and private download** (~350 lines). Check make arrival-flight-test ci-fast strategy-guardrails strategy-illumination-check strategy-game-run, real captures, independent review and staged macOS archive before publishing and verifying private --dev.

## Gameplay checks

No walk gate. Show knowns and risks before a one-way disclosure or journey. Contrast silence, low-risk knowledge sharing and the cost of disclosing a map. Compare ship time, Earth time and trust. Cover the quiet giant, biological clue, actual carrier and repeat visitor. Inspect guardrails, MAP-Elites persona variety and a captain's visible choices without a fun score. Optional recorded AI material cannot establish evidence, move a deadline or choose a route.

A repeatable review starts the same ship offline via `--review-orbit=quiet`, `bio` or `radio`. It submits a real course and advances the crossing in one simulation input. No finding or contact order is injected. The regular flight test also flies each route at normal 4× pace with crew interventions. The two runs may have different histories.

## Findings from review

The first evaluation of `ce222ca3` found two missing transitions. The Crew station could consume the arrival, and a reply that reached a moving ship could reopen a blank receiver. Both have live regression cases. `make arrival-flight-test` now arrives with Crew, Contact and Navigation open, then tests F6 in six stations. `make arrival-moving-reply-test` leaves Proxima before the return window, reads the matching receipt en route and forwards its plans once. A fresh request to a familiar host shows its existing trust. Optional illustration tests have their own `make arrival-illustration-test` gate.

## Release gate

Require a separate evaluator and a staged archive check before changing the private pointer. Keep the prior archive available. Leave unrelated work, public releases, mission control and the design ledger unchanged.
