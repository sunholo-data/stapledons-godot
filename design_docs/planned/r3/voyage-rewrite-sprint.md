# Voyage rewrite · R0 comparison sprint

Mark approved proceeding on 12 December 2026 with review in six hours. [Design and gates](voyage-rewrite.md). Base `3a4fbc06` includes the Dispatch and Wave 16 review. Keep the prior app intact. This is a local review, with no change to default distribution, gameplay economics or physical law. R1–R4 require the review.

## 12 December · 15:19–21:19 UTC

| Work | Evidence before and after |
|---|---|
| M1 · Release pairing (~130 lines) | Run exact release and rc.5 on the same recorded inputs. Verify runtime pin, strict VM, parity, replay, crew and finder. |
| M2 · Live trace (~350 lines) | Opt-in local frame and input trace with headless controls. No upload or provider dependency. |
| M3 · Late heartbeat trial (~215 lines) | Preserve synchronous callers, record late opportunities and allow a local control. Exercise partial replies, timeouts and orders. |
| M4 · Paired measurements (~445 lines) | Replay identical gameplay requests and compare both runtimes and scheduling modes, decoded and raw controls. Record actual sample scope and limitations. |
| M5 · Review artifact (~120 lines) | Stage one offline-capable combined macOS application and verify launch, runtime and interaction paths. Report unmeasured native gates. |

M1, M2 and M3 can progress independently. Combine M1 and M3 for M4. Package M5 after integration. The estimate excludes inherited PR #511 fixtures. The last week's 108,633 additions across 460 files include generated data and offer no reliable hourly forecast. Reserve the final hour for packaging and reporting. Run existing baseline gates first, then failing controls before each implementation. No new AILANG formulas or packages. Load the syntax prompt before any AILANG edit.

Use A0–A4 of the design. Run targeted headless checks and the fast tier. Prefer captured data to synthetic measurements. Separate trace validation, real-sidecar performance, Studio rendering and laptop results. No GPU tests during training. No claim of native acceptance before Mark's playthrough. If the machine or a gate is unavailable, ship the local test path and identify the missing measurement. Keep the prior build and an explicit control mode for rollback.

## Result for review

**Ready for the local comparison. Hold merge and release.** [Measurements](../../reports/voyage-rewrite-r0.md) · [Instructions](../../reports/voyage-r0/reproduce.md) · [Retrospective](../../../docs/sprint-retros/R3-VOYAGE-R0-retro.md)

| Milestone | Outcome | Evidence |
|---|---|---|
| M1 | ✅ Runtime pairing | Both release archives verified. The historical 2,427 replies, strict VM and parity gates, twelve replays and six crew recordings matched. Finder missed twice and passed in the isolated run at 5.97 ms per click. [Pins and hashes](../../reports/voyage-r0/runtime.json) |
| M2 | ✅ Local trace | 56 checks per mode, plus paired overhead calculations. A synthetic key is timed to the next frame submission. No provider or upload is used by the comparison shortcuts. [Observer](../../reports/voyage-r0/observer.tsv) · [Chart recheck](../../reports/voyage-r0/chart-check.md) |
| M3 | ✅ Late heartbeat experiment | The trial retained one pending step. The 12 late-reply, 52 transport and 67 boundary checks covered fragmented replies, guided timing, pause and stale confirmation. The broader A2 goal is partial because orders can still block. [Injected delays](../../reports/voyage-r0/delays.tsv) |
| M4 | ✅ Measurements complete | 72 matched host replays, native and headless rendering controls, six traced outbound flights and twelve full native menu sessions. The 4× target was missed. A3 laptop and A4 rig remain unmeasured. [Ordinary crew panels](../../reports/voyage-r0/panel-runs.tsv) · [Reproduction](../../reports/voyage-r0/flight-probe.md) |
| M5 | ✅ Review copy ready | The ad hoc signed, offline-tested app at `45e9c9a7` shares a folder with the flight guide, recorder and four shortcuts under `build/voyage-r0`. The previous `build/macos` matched its pre-test copy. [Flight guide](../../reports/voyage-r0-review.html) |

The [first local evaluation](../../../.ailang/state/evaluations/eval_R3-VOYAGE-R0_round_1.json) scored 85/100. The follow-up fixes tighten the validators and start chart timing before dispatch. The local fast tier passed again at 20:16 UTC. The [second local evaluation](../../../.ailang/state/evaluations/eval_R3-VOYAGE-R0_round_2.json) scored 89/100. We corrected the guide's handling of empty samples and verified the extracted app was byte-identical.

Mark's playthrough, cross-family assessment and the unresolved gates remain open. No upstream submission, promotion, new law, economy, director or campaign rewrite was performed. The next proposal is a narrow performance pass subject to Mark's decision.
