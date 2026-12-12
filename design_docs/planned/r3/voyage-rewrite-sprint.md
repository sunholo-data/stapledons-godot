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
