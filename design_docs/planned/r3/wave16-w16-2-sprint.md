# W16-2 sprint plan · F9 playtest snapshot, sidecar trace and log exporter

**Approved by Mark's attended Wave-16 tranche 2026-12-11: no stop-for-approval pause.** Implementation starts from `ef7746f3` on `mission/stapledon-iter169` (draft PR #543, with all of W16-1). The sprint implements only W16-2, its conflict-surface rows, AC4 and the controller-only AC4b dependency. [Wave-16 design](wave16-live-ai-contact-and-charter-policies.md#sub-milestone-w16-2-f9-laptop--studio-playtest-snapshot--log-exporter)

| Executor run | Outcome | Min · work + reserve | Estimated LOC · code + tests |
|---|---|---:|---:|
| M1 | File logging, bounded redacted rings, pure secret guard and shell parity | 28 + 7 | 240 |
| M2 | F9/button exporter, local bundle, guarded off-thread upload and honest toasts | 29 + 6 | 250 |
| M3 | Studio pull helper, negative-control pull test and Make gate wiring | 24 + 6 | 135 |
| M4 | Judge follow-ups: process-group-bounded uploads, collision-refusing pull and missing killing checks | 29 + 6 | 170 |
| Total | Four 35-minute executor runs | 140 | **795** |

The design estimates ~460 LOC. The 165-line reserve is for the table-driven upload failure matrix, binary/value-guard parity fixtures and the pull-before-publish negative controls. Three runs keep each change and its tests at or below 250 LOC. The implementation reuses `demos/benchmark_upload.gd`'s CLI discovery, `Thread` and Perl alarm pattern, `AiSettings.session_key_path`, the existing `SceneTree` pass/fail harness and `tools/evidence_secret_guard.sh`. The controller runs integration gates and cross-family evaluation after M3; no executor performs a real upload or pull.

Run M1 → M2 → M3. Start each run with its named red tests, implement against fixture-only paths, run its gates in order and record every named mutation going red in an ignored scratch copy. There are no human-decision gates and no open questions.

## Scope and guardrails

- Only W16-2 files in the charter's Wave-16 grant are touched. `tools/evidence_secret_guard.sh` and `export_presets.cfg` are read-only; `ui/ai_indicator.gd` stays untouched. To keep the guard itself inside that explicit grant, `PlaytestSecretGuard` is a pure `RefCounted` **inner class in `ui/playtest_exporter.gd`**, not an additional ungranted `ui/playtest_secret_guard.gd`.
- Every new `.gd` is committed with its `.uid`: `ui/playtest_exporter.gd(.uid)` in M1 and `tests/test_playtest_exporter.gd(.uid)` in M1. Shell fixtures need no UID. Controller owns all commits; executors do no git writes.
- No network, live AI, real `gcloud`, real upload/pull, GPU gate or publish. All cloud tests inject a fixture executable or an explicitly nonexistent fixture path. AC4b is a controller read-only dependency, not an executor step.
- The exporter is inert when Godot is headless or any `AiSettings.AUTOMATION_FLAGS` entry is present. Tests exercise windowed behavior with a subclass/seam that overrides only display/automation predicates, capture image, scratch paths, clock/id and CLI; production defaults remain unchanged.
- Never put key text, environment values, prompt bodies, AI result bodies, cast or segments into a trace or diagnostic. Guard failures report only a candidate name/file and never print a candidate value. Restore all fixture environment variables after each test.
- `make test` gains the Godot playtest target; `ci-fast` does not, because its documented clean-Linux tier has no Godot. Keep all existing targets and failure-name baselines intact.

**AILANG prompt version loaded:** `v0.16.21` via `runtime/bin/ailang prompt --version-active`. The project declaration remains `v1.0.0-rc.5`; the measured bundled binary reports `AILANG v1.0.0`, commit `32083c8`. Godot is `4.7.2.stable.official.ed1daf0bf`. No AILANG source or package change is planned.

| Registry reuse | Decision |
|---|---|
| M1 | `none`. Project-local Godot logging, protocol summaries and a GDScript mirror of the tracked shell guard. |
| M2 | `none`. Reuse Godot `Image`, `FileAccess`, `Thread`, `OS.execute`, existing AI settings and the benchmark uploader pattern. |
| M3 | `none`. Shell glue and the existing read-only evidence guard; no package or online registry query. |

## Gate baselines at `ef7746f3`

The planner ran these from the clone root. A positive Godot result requires exit 0, nonzero passes, zero failures and the suite summary. Existing sandbox write/certificate diagnostics are evidence limitations, not passes. New tests must first fail for the named behavior; preservation checks use their named mutation as the failing-first control.

| Gate | Command | Measured base result |
|---|---|---|
| G0 | `make import AILANG=runtime/bin/ailang` | Exit 0; class cache populated. Emitted macOS CA-certificate, `positions.csv` translation and sandbox-denied external editor-settings write errors. |
| G1 | `AILANG_BIN=runtime/bin/ailang godot --headless --path . --script tests/test_ai_settings.gd` | Exit 0, **`126 passed, 0 failures`**. Sandbox could not write `user://logs/godot.log`; image-load and CA diagnostics remained nonfatal. |
| G2 | `make no-twitch-test AILANG=runtime/bin/ailang` | **Measured red, make rc 2; `26 passed, 10 failures`.** Existing failures include NT3 crew decisions, NT2 commit-dialog setup and NT4 guided-voyage/review setup. Clean-host green baseline is controller evidence; W16-2 must pass every new F9 assertion and add no failing check name. |
| G3 | `make uid-guard` | Exit 0, `uid-guard: ok (567 .uid files)`. |
| G4 | `make script-gate-lint` | Exit 0, 332 `--script` invocations (214 through `$(SCRIPT_GATE)`, 118 baseline), 66 includes, 67 makefiles; all 9 prerequisite pairs hold. |
| G5 | `make python-guard` | Exit 0, 25 allowlisted, 0 awaiting AILANG port. |
| G6 | `make ci-fast AILANG=runtime/bin/ailang` | **UNMEASURED IN SANDBOX**; controller integration gate. It has dependency-lock/checkout recipes and is outside the focused runs. |
| G7 | AC4b read-only bucket check below | **UNMEASURED / CONTROLLER ONLY**. No planner or executor gcloud call is permitted. |

## M1 · Logging, bounded redacted traces and secret-guard parity

**Files.** `project.godot`, `bridge/sim_bridge.gd`, `bridge/ai_relay.gd`, `ui/playtest_exporter.gd`, `ui/playtest_exporter.gd.uid`, `tests/test_playtest_exporter.gd`, `tests/test_playtest_exporter.gd.uid`.

Add `[debug] file_logging/enable_file_logging=true` and `file_logging/max_log_files=5`. Add one bounded helper per bridge retaining exactly the last 100 chronologically ordered summaries. `SimBridge` records outbound intent `k` plus bounded request/entity IDs at `_send`, and inbound status/refusal/event codes plus IDs at `_finish`; `AiRelay` records request/open kind, req/entity IDs, route/outcome/refusal/cancel codes. Expose a duplicate for export, never mutable internal storage. Use explicit allow-listed fields: do not duplicate incoming event/request dictionaries.

In the exporter's pure inner `PlaytestSecretGuard`, mirror the shell guard exactly: `NAME_FILTER='TOKEN|KEY|SECRET|PASSWD|PASSWORD|_PAT|AUTH|CREDENTIAL'`, case-insensitive over valid environment names; `MIN_LEN=8`; strip CR, split lines, trim spaces/tabs and skip PEM BEGIN/END marker lines. Candidates comprise matching environment values, `ai_key_gemini`, `ai_key_openrouter` and every `.ai_key_session_*` file in the injectable settings directory (production `user://`). Provide byte substring scanning over all four bundle files and text scrubbing with the five design regexes: `AIza[0-9A-Za-z_-]+`, `AQ\.[0-9A-Za-z._-]+`, `sk-[0-9A-Za-z_-]+`, `Bearer\s+\S+`, `x-goog-api-key\S*`.

`tests/test_playtest_exporter.gd` extends `SceneTree`, defers its runner, uses `check(label, ok)`, `passes`/`failures`, prints `playtest-exporter: %d passed, %d failures`, and exits nonzero on any failure or harness error. Fixtures live only under `.godot/tmp/playtest-exporter`; no real user key is read.

| Test to write first | Fixture and assertion | One mutation that must turn it red |
|---|---|---|
| M1.1 `file logging is enabled with five rotations` | Load project settings and assert the two exact values; assert no other project setting changed through the focused diff. | Set `max_log_files=1`. |
| M1.2 `sim and AI rings retain 100 code/id summaries only` | Feed 105 synthetic sends/events/outcomes containing canary `prompt`, `body`, `env`, `cast`, `segments` and key fields. Assert size 100, first five evicted, order/allowed keys and bounded IDs; recursively assert no canary field or value occurs. Repeat boundary 99/100/101. | Append without evicting the oldest row. |
| M1.3 `regex scrub removes all five credential shapes` | Plant each shape and multiline Bearer text into `state.json`, `sim_trace.ndjson` and `godot_tail.log`; assert valid JSON/NDJSON where applicable, no regex match and unrelated prose retained. Scrub is deterministic and does not alter PNG bytes. | Remove the `AIza` scrub pattern. |
| M1.4 `guard candidates mirror names, length, lines and key files` | Table-drive matching/nonmatching names, 7/8-byte values, CRLF/multiline/trim/PEM cases, both saved keys and both session keys. Assert candidate identity/count and never log values. | Change `MIN_LEN` from 8 to 7. |
| M1.5 `planted bundles have GDScript/shell verdict parity, including PNG and non-regex values` | For each of the four files, plant `AIzaFAKE_playtest_9f27` supplied by test-only `PLAYTEST_FAKE_KEY` and `ai_key_gemini`; run pre/post-scrub cases. Also plant non-regex `plain-playtest-canary-9f27` in each file, including raw `screenshot.png` bytes. Harness exports identical candidates to `OS.execute("sh", ["tools/evidence_secret_guard.sh", bundle])`; assert both return block on every planted bundle and text scrub alone cannot clear the PNG/value hit. | Make `scan_file` decode text and skip binary/PNG bytes. |
| M1.6 `clean and regex-only scrubbed bundles are positive controls` | With the same candidates present, a clean four-file bundle and a bundle containing only regex-shaped unknown values after scrubbing both pass GDScript and shell guards; assert shell rc 0 and guard true. Also assert a 7-byte value is ignored by both. | Make the GDScript guard reject whenever any candidate exists rather than when bytes match. |

For M1.5/M1.6, the harness may copy fixture candidate values into matching test-only environment names solely so the shell sees the same candidate set. It must restore the parent environment and must never pass values in argv or output.

**Gate order.** G0 → red M1 tests → implement M1 → G1-style direct run of `tests/test_playtest_exporter.gd` → M1.1–M1.6 named mutations → G3 → G4 → G5. M2 remains red/absent until its own run; use `--only` filtering if needed so unfinished M2 cases are not reported as M1 regressions.

## M2 · F9 exporter, local bundle and fixture-tested off-thread upload

**Files.** `ui/playtest_exporter.gd`, `demos/ship_consoles.gd`, `tests/test_playtest_exporter.gd`, `tests/test_no_twitch.gd`, `tests/fixtures/playtest_gcloud.sh`, `tests/fixtures/playtest_gcloud_missing` (a non-executable placeholder documenting the no-CLI case).

Wire one exporter owner into `ShipConsoles.setup`. F9 and a compact top-chrome `📤 F9` button call the same request method. The button participates in `_keep_chrome_z_order`/top-right layout and is hidden whenever `_is_recording_display_audit()` is true, including visibility refreshes. Read AI-panel visibility through the existing `demo.ai_session.indicator.panel` without editing `AiIndicator`; inject that predicate in tests.

Before capture, reject headless/automation without creating a directory or starting a CLI. If the AI settings panel is visible, show exactly `Close AI settings to export a playtest log` and write nothing. Otherwise await `RenderingServer.frame_post_draw`, capture the viewport, and create `user://playtest_exports/<UTC-stamp>-<shortid>/` containing exactly:

- `screenshot.png` (production viewport; a valid 2×2 PNG injection in headless behavioral tests);
- `state.json` with build version, OS summary, active station, clock, journey/orbit, Contact state, charter state, event deck, and key-free `AiSession` status/recent outcome codes;
- `sim_trace.ndjson`, one summary per line from the M1 rings;
- `godot_tail.log`, at most the last 65,536 bytes of `user://logs/godot.log`.

Scrub the three text artifacts, then scan **all four** with `PlaytestSecretGuard`. A hit performs zero CLI calls and shows exactly `⚠ Upload blocked (secret value found), saved locally: user://playtest_exports/<id>`. Keep the local bundle after every outcome.

For an allowed clean bundle, discover gcloud as the benchmark does, with an explicit test override. Upload on one worker `Thread`; poll/join it on the main thread and emit toasts there. Production argv follows `demos/benchmark_upload.gd:47-56`: `/usr/bin/perl -e 'alarm 60; exec @ARGV; exit 127;' /usr/bin/env ... <cli> storage cp ...`; add `-u CLOUDSDK_CONFIG` to the `/usr/bin/env` arguments so neither inherited environment nor argv carries that name. PATH is the benchmark's Homebrew/local prefix plus inherited PATH. First copy the directory to `gs://stapledons-voyage-dev-builds/playtest-logs/<id>/`, then copy a small pointer to `gs://stapledons-voyage-dev-builds/playtest-logs/latest.json`; pointer fields are `id`, `prefix=playtest-logs/<id>/` and `created_utc`. Both rc 0 are required for success. Tests inject `alarm_seconds=1`; production remains 60.

Toasts last 3 seconds, do not block play, and are exactly:

- both rc 0: `✓ Playtest log uploaded: <id>`;
- failure: `⚠ Upload failed (<reason>), saved locally: user://playtest_exports/<id>`, reason `no gcloud`, `not signed in`, `permission denied`, `timeout`, or `exit <rc>`;
- guard: the exact blocked string above.

Map fixture stderr for authentication/permission before generic `exit <rc>`; map the Perl alarm to `timeout`. Never show ✓ for a missing CLI, either copy failing, a timeout or a guard hit. A second request while the worker is alive is refused without another thread. `_exit_tree`/pre-delete stops polling and joins the alarm-bounded worker; no toast targets a freed node.

`tests/fixtures/playtest_gcloud.sh` records argv and a nonsecret environment receipt in a harness-selected scratch log and uses `PLAYTEST_FAKE_GCLOUD_MODE`: `ok`, `auth`, `permission`, `exit42`, or `sleep`. It can fail the first or second `cp`; it never contacts a cloud service. The missing path never falls back to discovery.

| Test to write first | Fixture and assertion | One mutation that must turn it red |
|---|---|---|
| M2.1 `bundle has four bounded key-free artifacts` | Simulate interactive export with 70 KB log, 105 trace rows and state containing prompt/key canaries. Assert UTC-shortid path, exactly four files, valid 2×2 PNG, required state sections, 100 NDJSON rows and 65,536-byte tail; no unredacted regex shapes. | Read the whole Godot log instead of seeking to the final 65,536 bytes. |
| M2.2 `F9 and 📤 F9 share the path and audit hides the button` | Press the button and F9 with distinct injected IDs; assert one export per trigger and identical guards. Toggle `_is_recording_display_audit()` through demo setup and refresh; assert button hidden in every audit layout update. | Hide the button only during initial setup, not subsequent audit refresh. |
| M2.3 `headless and every automation flag are inert` | Table-drive natural headless and each `AUTOMATION_FLAGS` entry. Assert no directory, capture call, worker, CLI receipt or toast. | Remove the automation arm from the inert predicate. |
| M2.4 `visible AI settings refuses before capture` | Make the panel predicate true and use capture/CLI canaries. Assert exact refusal, no directory and no capture; repeat through F9 and button. | Move the panel check after screenshot capture. |
| M2.5 `PNG-only value hit blocks upload and keeps the local bundle` | Plant the non-regex saved-key value only in PNG bytes after text scrub. Assert both guards block, zero fake-gcloud receipts, all four local files remain and exact `Upload blocked` toast. | Run the value guard only over the three text artifacts. |
| M2.6 `success uploads the dev prefix then latest with no Cloud SDK override` | Fixture rc 0 for both copies; export parent `CLOUDSDK_CONFIG` as a sentinel. Assert exact success toast/ID, ordered argv destinations, pointer JSON, Perl alarm 60 default, no `CLOUDSDK_CONFIG` in fake environment or argv, and no bucket other than the dev destination. | Show success after the directory copy without waiting for `latest.json`. |
| M2.7 `every failure toast is honest and the worker has a bounded wait` | Table-drive nonexistent CLI, auth stderr, permission stderr, rc 42 on each copy, and sleeping fixture with 1 s alarm. Poll `poll()` via `await process_frame`/short timer until `thread == null` or `Time.get_ticks_msec() > start + 5000`; on deadline fail and join the already alarm-bounded worker. Assert exact reason/local toast, thread cleanup, no success string in current or prior toast, and elapsed <5 s. | Convert every nonzero rc to `exit <rc>` before classifying `timeout`. |
| M2.8 `tests/test_no_twitch.gd` · `NT6 headless F9 writes no playtest bundle` | Use a per-demo scratch `playtest_export_dir`, valid capture seam and fake CLI solely to make the mutation observable. After the existing F9-containing sweep in each of four states, assert the export directory is absent and CLI receipt/worker count is zero; retain every old assertion. | Make the exporter's headless predicate return false. |

**Gate order.** Red M2.1–M2.8 → implement M2 → `AILANG_BIN=runtime/bin/ailang godot --headless --path . --script tests/test_playtest_exporter.gd` → all M2 mutations, including each failure-matrix row → G2 → G1 → G3 → G4 → G5. G2 acceptance is four new NT6 passes and no new failing name against the measured 26/10 sandbox baseline; the controller also runs its clean-host baseline/green comparison. No success-path test uses the production CLI discovery.

## M3 · Studio pull helper and Make integration

**Files.** `tools/pull_playtest_log.sh`, `tests/test_pull_playtest_log.sh`, `mk/playtest.mk`, `Makefile`.

`tools/pull_playtest_log.sh` is `set -eu` shell with `umask 077`, an injectable `GCLOUD` and destination default `.godot/tmp/playtest-latest`. It downloads `playtest-logs/latest.json` into a private staging directory, parses only the pointer with the platform's existing JSON tool, validates `id` and exact `prefix=playtest-logs/<id>/` (reject empty, `..`, absolute paths and other prefixes), then downloads that bundle into staging. Before publishing the destination, printing bundle contents or invoking any consumer, run the unchanged `tools/evidence_secret_guard.sh` over the staged bundle. Only a clean guard may atomically replace the destination. A download/parse/guard failure leaves the prior destination untouched and removes staging. Never print candidate values.

`mk/playtest.mk` defines:

- `playtest-exporter-test: import`, using `$(SCRIPT_GATE)` with a 180 s outer bound and summary regex `^playtest-exporter: [1-9][0-9]* passed, 0 failures$$` around `$(GODOT_SIM) --headless --path . --script tests/test_playtest_exporter.gd`;
- `pull-playtest-log-test`, running the shell fixture suite with no real CLI;
- `pull-playtest-log`, invoking the production helper for the controller/user, never as a test dependency;
- `test: playtest-exporter-test pull-playtest-log-test`, following `mk/inner-outer-ui.mk`'s headless `make test` pattern. Do not add these to no-Godot `ci-fast`.

`Makefile` only includes `mk/playtest.mk`. `tests/test_pull_playtest_log.sh` uses a local fake `gcloud` that copies fixture pointers/bundles and records call order. Its own counter/summary is `pull-playtest-log: %d passed, %d failures`.

| Test to write first | Fixture and assertion | One mutation that must turn it red |
|---|---|---|
| M3.1 `clean pull guards then publishes the exact latest bundle` | Fake latest and clean four-file bundle with a matching candidate environment. Assert two downloads, guard clean, final path has exactly the staged four files and a consumer marker is created only after guard success. | Publish/move the bundle before invoking the guard. |
| M3.2 `dirty PNG pull is refused before any consumer` | Preseed an old destination; fake a new bundle whose PNG contains the non-regex candidate. Assert guard rc 1, nonzero helper, no new destination/consumer marker, old destination unchanged and no candidate in output. | Run the guard only on `*.json`, `*.ndjson` and `*.log`. |
| M3.3 `bad pointer or missing CLI cannot select another path` | Table-drive `../escape`, absolute/wrong prefix, malformed JSON, missing ID and nonexistent injected CLI. Assert no bundle fetch/publish and a bounded nonzero result. | Accept any pointer prefix beneath the bucket instead of exact `playtest-logs/<id>/`. |

**Gate order.** Red M3.1–M3.3 → implement M3 → `make pull-playtest-log-test AILANG=runtime/bin/ailang` → `make playtest-exporter-test AILANG=runtime/bin/ailang` → M3 mutations → G2 → G3 → G4 → G5. Controller then runs G6 and the relevant `make test` selection on a clean host. Never invoke the real `pull-playtest-log` target in this sprint.

## AC4/AC4b coverage and integration handoff

- **AC4:** M1.1–M1.6 prove logging, bounded redaction, regex scrub, binary/value guard and shell parity; M2.1–M2.8 prove bundle contents, F9/button, automation/headless inertness, settings refusal, exact failure/success toasts, dev destination and no `CLOUDSDK_CONFIG`; M3 proves Studio-side guard-before-read. Final commands are `make playtest-exporter-test no-twitch-test AILANG=runtime/bin/ailang`.
- **AC4b, controller only, before any future real upload:** run `gcloud storage buckets describe gs://stapledons-voyage-dev-builds --format='value(iamConfiguration.publicAccessPrevention)'` and require `enforced`; inspect the described bucket IAM and require no `allUsers` binding. Record the output as external evidence. This is read-only and is not an executor milestone or a license to upload.
- **No real upload happens in W16-2.** Mark's laptop write permission remains intentionally observable only on a later attended export; failure is honest and local. Mark's visual acceptance of the button/toasts remains part of the W16-5 combined dev-build review.
- **Integration:** controller reruns G1–G6 with the pinned runtime and compares G2 failing names to base, verifies both new UIDs, reviews only granted files, then obtains independent cross-family evaluation. No GPU gates or publish are part of this sprint.

## Risks and mitigations

1. **Worker lifetime at quit.** One live worker only; main-thread polling/toasts, 60 s Perl alarm (1 s fixture), bounded 5 s test deadline and explicit join during teardown prevent orphan threads and late UI access.
2. **Headless screenshot.** Production returns before directory/capture when headless; windowed capture waits for `frame_post_draw`; behavioral tests inject a known PNG rather than asking a dummy renderer for pixels.
3. **False success toast.** Both directory and `latest.json` copies must return 0; every nonzero/missing/timeout/guard branch is table-tested and checked for absence of ✓.
4. **Unbounded or sensitive rings.** Fixed capacity 100, oldest eviction, allow-listed codes/IDs and recursive canary tests prevent growth and accidental prompt/key/body capture.
5. **Secret leaks after text scrub.** Value scanning includes raw PNG bytes and non-regex values; shell/GDScript positive and negative controls use identical candidates, and no guard output contains a value.
6. **Cloud configuration accidentally crosses the W16-1 fence.** `/usr/bin/env -u CLOUDSDK_CONFIG` plus fake-environment/argv assertions prove the exporter does not carry it; the AI child's `LIVE_WRAP` remains untouched.
7. **Baseline contamination.** The measured no-twitch sandbox result is already 26/10. Do not claim it green: require all new NT6 checks green and the old failing-name set unchanged, with controller clean-host evidence.

## M4 · Judge follow-ups (rows 7by, 7bz): process-group-bounded uploads and a collision-free pull

**One run, 29 minutes work + 6 reserve, estimated 170 changed LOC.** This is a follow-up to shipped M2/M3, not a new feature surface. All four judge reports named in the charter were readable. Registry reuse is `none`: use Godot's existing `OS.execute`/`Thread`, macOS system `/usr/bin/perl`, shell fixtures and the unchanged evidence guard; there is no package or online lookup.

### Measured M4 baseline at `a64105cf`

The planner ran these from the clone root on `mission/stapledon-iter169`, in this order. These are this planner's measurements, not counts copied from the judges.

| Gate | Command | Exact measured result |
|---|---|---|
| M4-G0 | `make import AILANG=runtime/bin/ailang` | Exit **0**, 3 s. Nonfatal `positions.csv` translation errors and sandbox-denied Godot editor-settings writes remained. |
| M4-G1 | `AILANG_BIN=runtime/bin/ailang godot --headless --path . --script tests/test_playtest_exporter.gd` | Exit **0**, 19 s; **`playtest-exporter: 190 passed, 0 failures`**. |
| M4-G2 | `sh tests/test_pull_playtest_log.sh` | Exit **1**, 3 s; **`pull-playtest-log: 167 passed, 23 failures`**. A manual clean-pull probe showed `evidence-guard: mktemp failed`: this sandbox denies the guard's `/tmp` scratch creation, so every case requiring a clean guard is red here. The judge's clean-host 190/0 is external evidence, **not** this planner's result. Setting `TMPDIR=/tmp` does not fix it (`mktemp ... Operation not permitted`). |

M4 completion requires both suites at exit 0/nonzero passes/**0 failures**. An executor in this same sandbox can use 167/23 to separate pre-existing environmental failures from new ones, but cannot declare M4-G2 green; the controller must supply a clean Studio run. Never relabel the measured 23 failures as a product regression or silently bless a changed failing-name set.

### Binding scope and cuts

- Change only `ui/playtest_exporter.gd`, `tests/test_playtest_exporter.gd`, `tools/pull_playtest_log.sh`, `tests/test_pull_playtest_log.sh`, and the one W16-2 toast-reason line in `design_docs/planned/r3/wave16-live-ai-contact-and-charter-policies.md`. `mk/playtest.mk` needs no edit. No new `.gd`, hence no new `.uid`; the existing two UIDs stay with their scripts.
- `tools/evidence_secret_guard.sh`, `ui/ai_indicator.gd`, `tests/fixtures/playtest_gcloud.sh`, `sim/protocol_civic.ail` and every other existing fixture/source file are read-only. The child-pipe fixture is generated as an executable shell file under `.godot/tmp/playtest-exporter` by the GDScript test. No Python, real `gcloud`, network, upload or pull.
- **7by (a) outside grant:** `demos/benchmark_upload.gd` carries the same N5 alarm/descendant pattern. Do not edit it in M4; leave an explicit note for a later row.
- **Cut to protect the 35-minute/250-LOC budget:** 7bz **(b)** (post-publish TERM/failed-`rm` parking debris has no message) and 7bz **(c)** (the cleanup restore-failure message is unexercised) stay open on row 7bz. Nothing is lost in (b), and (c) is a narrow two-fault diagnostic. Do not partially implement either in this run.

### 7by (a): process-group wrapper contract

Keep `OS.execute("/usr/bin/perl", argv, out, true)` and the two-copy worker unchanged. Replace only the Perl program made by `build_argv`; leave `/usr/bin/env`, `PATH=...`, CLI and storage arguments in their current positions. The program embeds the selected alarm (`%d`, 60 production/1 test) and implements exactly this behaviour (formatting may differ, semantics may not):

```perl
my $p = fork();
exit 125 if !defined $p;
if ($p == 0) {
  setpgrp(0, 0) or exit 125;
  exec @ARGV;
  exit 127;
}
setpgrp($p, $p); # close the pre-exec race; the child also sets its own group
local $SIG{ALRM} = sub {
  kill 15, -$p;
  kill 9, -$p;  # a TERM-ignoring worker cannot keep the pipe open
  exit 142;
};
alarm %d;
waitpid($p, 0);
alarm 0;
my $s = $?;
exit($s & 127 ? 128 + ($s & 127) : $s >> 8);
```

The parent never joins the child's process group. Both parent and child call `setpgrp` so an alarm cannot win the fork/exec race before a private group exists. A negative pid signals the CLI and every ordinary descendant that inherited that group. `142` remains the distinct timeout result, so `RC_ALARM` and the existing timeout toast remain valid. Normal exit status, 126/127 CLI discovery failures and signal status are propagated as before; fork/group setup failure is honest nonzero 125. A fast child must still produce rc 0. Killing the direct child alone is explicitly not an acceptable equivalent because `OS.execute(..., true)` waits for pipe EOF held by descendants.

For the red-first fixture, write and `chmod +x` a test-local script that records one fake receipt, runs `/bin/sleep 30 &`, then `wait`s. Neither shell redirects stdout/stderr, so the sleep holds the inherited `OS.execute` pipe. Add `pipe` and `toast` to the suite's `--only` documentation/dispatch. With `alarm_seconds=1`, the bound is **1 s alarm + 4 s scheduling/process-reap margin = elapsed < 5,000 ms**, well under 30 s. On the old code the new test reaches its 5 s polling deadline; call `shutdown()` to join the doomed old worker and let the 30 s fixture finish, so even the red/mutation run is bounded and leaves no child behind. Use `--only=pipe` for this red/mutation run so the 30 s old behaviour is paid once per mutation, inside the existing 180 s outer gate.

### Red-first tests and mutation contract

Preservation rows are honestly labelled: their behaviour is already correct at the base, so the new check is green on the unmodified base and must first go red under the named mutation. Bug/document/fixture rows are red on the unmodified base for the stated reason. Apply each mutation only to an ignored scratch copy and record the named red check, then revert it.

| Row / test to write first | Assertion and base failure | Code/document change | Named mutation the named test must kill |
|---|---|---|---|
| **M4.1 · 7by(a) `test_pipe`: process-group alarm closes a descendant-held pipe** | Run the 30 s background-child fixture with 1 s alarm. Assert completion and elapsed **<5,000 ms**, exact `timeout` local toast, no success tick, one fixture receipt, worker gone and four local files kept. Red today: the alarm kills only the CLI shell and the sleep holds the pipe for about 30 s (judge measured 30,158 ms). | Install the fork/`setpgrp`/negative-pgid Perl wrapper above. No change to the out-of-grant benchmark. | Replace the new Perl program with `alarm %d; exec @ARGV; exit 127;`: `test_pipe` goes red on its 5 s bound. |
| **M4.2 · 7by(a) existing `test_success` + `test_failures`: wrapper preserves rc and toasts** | Preservation: the existing fast fixture still performs two copies and returns rc 0/exact success; all M2.7 rows still produce exact `no gcloud`, auth, permission, `exit 42` and `timeout` toasts with no ✓. These exercise the new parent, not a mocked status. | Propagate `$?` exactly as above; keep `RC_ALARM=[142]` and classification unchanged. | Make the parent `exit 1` after `waitpid` instead of propagating status: M2.6 fast success and M2.7 sleep/`exit 42` checks go red. |
| **M4.3 · 7by(c) strengthened M2.6: Homebrew/local PATH prefix** | Preservation: for both copies and both Cloud SDK arms, require argv[3] to equal `"PATH=/opt/homebrew/bin:/usr/local/bin:" + OS.get_environment("PATH")`, not merely begin with `PATH=`. Also replace the obsolete exact old-Perl-source assertion with checks for `-e`, embedded `alarm 60`, `/usr/bin/env`, and CLI position. Current D24 survives because only the prefix's absence is untested. | Test-only; production PATH construction is already correct. | Delete `/opt/homebrew/bin:/usr/local/bin:` from the constructed path: strengthened M2.6 goes red. |
| **M4.4 · 7by(c) `test_toast`: three-second expiry** | Preservation, without a real 3 s wait: disable automatic processing on a tree-attached exporter, call `toast("fixture")`, then manually `_process(2.9)` and `_process(0.2)`. Assert visible with the right text initially, still visible at 2.9 s, hidden at 3.1 s. Current D32/D35 survive. | Test-only; `TOAST_S=3.0` and countdown behaviour are already correct. | Set `TOAST_S=30`: the 3.1 s visibility assertion goes red. (Removing only the expiry hide must also be caught by that assertion.) |
| **M4.5 · 7by(b) `design toast reason list includes local error`** | Red-first documentation check: ``grep -F '`local error` (failed pointer write or thread start)' design_docs/planned/r3/wave16-live-ai-contact-and-charter-policies.md`` must succeed. It fails today because the enumerated list stops at `exit <rc>`. Existing N4 tests already pin the honest runtime toast. | In the W16-2 §3 failure bullet only, append **`local error` (failed pointer write or thread start)** to the reason list. Do not rewrite W16-2 §4 or any other design section in this milestone. | Remove the whole `local error` (failed pointer write or thread start) phrase from that line: the named grep goes red. |
| **M4.6 · 7by(d) strengthened `test_review`: B1 stub uses the real civic.contact schema** | Replace invented `state: "listening"` with real keys from `encodeCivicContactJson` (`sim/protocol_civic.ail:965-1000`): **`active_host_id`**, **`active_target_decoding`**, **`last_contact_outcome`**, alongside existing **`known_hosts`**. Use `active_host_id="orb_sol-a:1"`, `active_target_decoding={"status":"no_active_carrier"}`, `last_contact_outcome="radio_silence"`; assert those values and `not contact.has("state")`. Red today before the fixture edit; production B1 source check stays unchanged. | Test fixture/assertion only. Do not edit the AILANG encoder. | Restore the invented `state` key in place of the three named real keys: `test_review` goes red. |
| **M4.7 · 7bz(a) `stale pid parking refuses without nesting or deletion`** | In a same-pid `sh -c` wrapper, pre-create `$(dirname "$PLAYTEST_PULL_DEST")/.playtest-prior.$$/kept.txt`, then `exec sh "$HELPER"` so the helper reuses that pid. Assert nonzero rc and reason `prior parking path already exists`, old destination byte-identical, stale tree byte-identical with no nested destination, no consumer, staging removed and no candidate output. Red today: a clean pull nests then deletes the stale tree; a failed publish can print `destination untouched` over the nested tree. This red run requires a host where the evidence guard can create scratch. | Keep the existing `.playtest-prior.$$` restore machinery, but **before assigning `prior` or moving anything**, refuse if `parked` exists (`-e` or `-L`): `[ ! -e "$parked" ] && [ ! -L "$parked" ] || refuse 'prior parking path already exists'`. The refuse-when-exists option is chosen over `mktemp -d` to avoid changing the proven double-rename/restore lifecycle. | Delete that existence/refusal guard: the stale-pid test goes red and demonstrates the old nesting/deletion. |
| **M4.8 · 7bz(d) `default alarm is 120 for both fetches`** | Preservation: add `$T/fakebin/perl`, which appends shell positional **$3** (after `$1=-e`, `$2=program`) to `PERL_ALARM_LOG` and then `exec /usr/bin/perl "$@"`. Run a clean pull with that fakebin first on PATH; assert rc 0 and a log containing exactly `120\n120\n`. This needs no production flag and follows the existing fake-`mv` pattern. | Test-only; production default remains 120 and production still invokes `perl` by PATH. | Change the helper's default alarm from 120 to 0: the fake-Perl assertion goes red. |

### Per-file budget and execution order

| File | Estimated changed LOC | Work |
|---|---:|---|
| `ui/playtest_exporter.gd` | 18 | Perl wrapper constant/program, `build_argv`, comments; no UI layout change. |
| `tests/test_playtest_exporter.gd` | 85 | Generated pipe fixture and bounded test, toast test, success/PATH/argv updates, real civic keys, runner documentation. |
| `tools/pull_playtest_log.sh` | 4 | Collision refusal and comment only. |
| `tests/test_pull_playtest_log.sh` | 62 | Same-pid stale fixture, fake Perl and default-alarm checks. |
| `design_docs/planned/r3/wave16-live-ai-contact-and-charter-policies.md` | 1 | One toast-reason list amendment. |
| **Total** | **170** | Hard stop at 250; 7bz(b)/(c) are already cut, so do not expand scope. |

1. Run M4-G0 once. Add M4.1, M4.5, M4.6 and M4.7 and show their base-red evidence; add preservation checks M4.2–M4.4/M4.8 and show each named mutation red before reverting. Use focused `--only` runs where available.
2. Implement the wrapper, one-line design amendment, civic fixture and parking refusal. Do not touch deferred/open files.
3. Run the final gates **in this order**:
   - `AILANG_BIN=runtime/bin/ailang godot --headless --path . --script tests/test_playtest_exporter.gd` — exit 0, nonzero passes, 0 failures, including `pipe`, `toast`, success and every M2.7 failure row.
   - `sh tests/test_pull_playtest_log.sh` — exit 0, nonzero passes, 0 failures on a guard-capable host, including stale-parking and both default-120 assertions.
   - `make uid-guard`
   - `make script-gate-lint`
   - `make python-guard`
4. Record every named mutation and its red check in the run notes. Keep fixture output secret-free and restore all environment variables. Executor does no git write.
5. **Controller gate:** `make ci-fast AILANG=runtime/bin/ailang`. The controller also supplies the clean Studio `make test` selection/pull-suite result if the executor saw the measured sandbox `/tmp` failure, then obtains independent evaluation. CI fast is Linux/no-Godot and is not evidence for either fixture suite.

### M4 risks

1. **Perl portability.** `fork`, two-argument `setpgrp` and negative-pgid `kill` are POSIX Perl behaviour used by macOS `/usr/bin/perl`; the planner's local probe confirmed the system Perl accepts the wrapper and returns 142 on alarm, but did not claim Linux Godot coverage. GitHub's fast tier is Linux and runs no Godot suites; the Godot pipe test must stay in the Studio `make test` path. If a Linux Godot host is used later, run `test_pipe` there rather than assuming signal/pipe equivalence. The pull suite itself runs in `make test` on the Studio, not in `ci-fast`.
2. **Godot blocking semantics.** With `read_stderr=true`, `OS.execute` returns only after process exit **and pipe EOF**. A worker can therefore outlive the exec'd CLI and stall `_upload`, `poll()` and `_exit_tree`'s join. Both parent and child `setpgrp` calls plus TERM/KILL of the negative pgid are required; moving the alarm or changing the toast does not fix it. A descendant that deliberately calls `setsid`/creates its own group is outside this fixture and this row.
3. **Status/race regressions.** The parent must disarm a normal alarm and propagate Perl `$?`; otherwise fast success, rc 42, missing CLI or signal classification changes. M2.6/M2.7 are mandatory regression gates, not optional smoke tests.
4. **Red-test runtime.** The unpatched descendant test intentionally takes about 30 s after the 5 s polling failure because teardown joins the worker. Keep the 30 s fixture and 180 s outer bound; do not shorten the child so far that scheduling can false-pass, and do not launch an unbounded wait.
5. **Parking lifecycle.** Refuse before `prior=` ensures EXIT cleanup cannot restore, rename or delete a stale folder it does not own. The existing M3.11 publish/restore/TERM rows must remain green. Deferred 7bz(b)/(c) still leave harmless debris/an unexercised diagnostic and must remain named on the row rather than being claimed fixed.
6. **Baseline honesty and secrets.** This planner measured pull 167/23 because the sandbox blocks the guard's scratch, not 190/0. No new failure name is acceptable on a clean host. All CLI commands remain fixture executables; no candidate values, real credentials, cloud output or network access enter logs.

## M5 · Judge follow-ups (row 7cc): zombie-held group kill, normal-result alarms, surviving mutations, shell-path pin, loud parse failure

**Iteration 177 · one executor run · 25 minutes work + 5 reserve · 135 changed LOC.**
Depends on M4. This extends [W16-2 AC4](wave16-live-ai-contact-and-charter-policies.md#acceptance-criteria) on `mission/stapledon-iter169`, draft PR #544. Registry reuse is `none`. Godot, the existing fixtures and macOS system Perl with core POSIX cover the work.

### Controller baseline at `863143e9`

Measured outside the sandbox at load about 4.5. Use these commands from the clone root for the final gates too.

| Gate | Command | Controller result |
|---|---|---|
| M5-G1 | `AILANG_BIN=runtime/bin/ailang godot --headless --path . --script tests/test_playtest_exporter.gd` | rc 0, `playtest-exporter: 205 passed, 0 failures` in 17 s |
| M5-G2 | `sh tests/test_pull_playtest_log.sh` | rc 0, `pull-playtest-log: 195 passed, 0 failures` |

M4 Opus round 1 scored 81 FAIL on an exited CLI leaving the pipe open. Round 2 scored 88 PASS after the fix. R2-N1's slow first exec is covered by `7e74eabf` for M4.9 and N2. R2-N2 was a separate **40 ms** failure on both directory rc 42 checks (203/2), unreproduced in 15 cold `--only=failures` and 14 cold full runs. Its cause is unknown. A longer alarm removes a competing deadline and makes no claim to fix that incident.

### Binding scope and cuts

- Only `ui/playtest_exporter.gd` and `tests/test_playtest_exporter.gd` change in execution, plus M5 progress in the sprint JSON. Keep the two-copy worker, PATH, inherited environment, guard, classification, local files and toasts. Production stays at 60 s per copy.
- Use only local fake CLIs and ignored scratch under `.godot/tmp`. No new `.gd` or `.uid`, Python work, network, real gcloud, upload, pull, Git writes or other source edits. The controller commits. No human-decision gate.
- Row 7cc(e) descendants that create their own group and (g) `demos/benchmark_upload.gd` are outside scope. Leave the pull helper, 7bz(b)/(c), fixtures, Make gates and design doc alone.

### 7cc(b) · Hold the leader until the final group signal

Use this exact Perl template in `WRAPPER`. This is the text Perl sees after `sh`, with `%d` for `build_argv` to fill. Join lines with spaces if desired. In the GDScript string spell **every** dollar as `\\$` so argv contains `\$`. Keep `OS.execute("/usr/bin/perl", argv, out, true)`. Explain beside the call that the output array selects the double-quoted shell path on this Godot build. Direct execution would pass the backslashes to Perl.

```perl
use POSIX qw(SIG_BLOCK SIG_SETMASK SIGCHLD SIGALRM SA_NOCLDSTOP sigaction sigprocmask sigsuspend);
my $mask = POSIX::SigSet->new();
sigprocmask(SIG_BLOCK, POSIX::SigSet->new(SIGCHLD, SIGALRM), $mask) or exit 125;
my $done = 0;
my $act = POSIX::SigAction->new(sub { $done = 1 }, POSIX::SigSet->new(), SA_NOCLDSTOP);
$act->safe(1);
sigaction(SIGCHLD, $act) or exit 125;
my $p = fork();
exit 125 unless defined $p;
if ($p == 0) {
  setpgrp(0, 0) or exit 125;
  sigprocmask(SIG_SETMASK, $mask) or exit 125;
  exec @ARGV;
  exit 127;
}
setpgrp($p, $p);
$mask->delset(SIGCHLD);
$mask->delset(SIGALRM);
local $SIG{ALRM} = sub { kill 15, -$p; kill 9, -$p; exit 142 };
alarm %d;
sigsuspend($mask) until $done;
alarm 0;
kill 9, -$p;
waitpid($p, 0) == $p or exit 125;
my $s = $?;
exit($s & 127 ? 128 + ($s & 127) : $s >> 8);
```

Block both signals and install the exit handler **before fork**. The parent has one child. `SA_NOCLDSTOP` suppresses stop notifications. The handler sets a flag and never reaps. The child establishes its group and restores the original mask before exec. The parent's second `setpgrp` attempt closes the startup race and may lose to a successful exec. The child's call is mandatory. The wrapper stays outside that group.

`sigsuspend` atomically unmasks CHLD and ALRM while sleeping, so an early exit stays pending and an unrelated wakeup repeats the flag check. On timeout TERM then KILL reaches the group while the leader is still owned, and the handler exits 142. On return the blocked mask is restored. Cancel the alarm with ALRM still blocked through exit, signal the group while the zombie reserves its PID, then reap exactly once. No late handler can signal a recycled ID. Replace the old “or nobody (ESRCH)” claim with that invariant. Setup or fork failure returns 125, failed exec 127, a signal 128 + N, otherwise the CLI status. Capture `$?` immediately after `waitpid`.

### Red-first tests and mutation contract

Run M5-G1 with ` -- --only=<names>` as listed below. Include `wrapper` in the default list and help. For each mutation save the clean file bytes under ignored scratch, change just the named expression in the granted file, run a fresh process, record the failing label and rc, then restore and compare the bytes without Git writes. Require a real assertion failure for each ordinary mutant. A broken script only counts for PARSE.

| Row / command suffix | Test and change | Named mutation → required red check |
|---|---|---|
| **M5.1 · (a)** `failures` | Change `seams` to 10 s. M2.7 inherits 10 for both missing cases, auth, permission and both rc 42 rows. Override sleep to 1. Before launch check `ex.alarm_seconds` against `1 if r[4] == "timeout" else 10`. Keep every 5,000 ms bound, receipt and exact reason. | **SHORT** restore `seams` to 1 → `M5.1 normal alarm` on the rc 42 rows (red at base even on a fast host). **LONG** omit the sleep override → `M5.1 timeout alarm` and M2.7 timeout bound. |
| **M5.1 · (a)** `pipe,termtrap,exitleak,sigkilled` | Set 1 explicitly for `test_pipe`. Give `run_fixture` a 10 s default, pass 1 explicitly for N1 termtrap and keep 10 for M4.9 and N2. Check seconds by fixture name before launch. The separate teardown tests join without a toast and retain 2 s. | **PIPE** omit pipe's override and **TRAP** omit termtrap's, separately → corresponding timeout alarm checks. **FAST** pass 1 to exitleak or sigkilled → fixture normal alarm. |
| **M5.1 · (a)** `success` | Keep M2.6's **existing explicit 60** and check `alarm 60;` in both logged programs for both environment arms. | **LATEST** embed 1 only on the JSON copy → M2.6 second program check. |
| **M5.2 · (b)** `wrapper` | Inspect `Exporter.build_argv("c", ["a"], "d", 60, "p")[1]`. Undo only the dollar escapes and normalize whitespace. Require the CHLD flag loop, then `alarm 0;`, then `kill 9, -$p;`, then the **only** `waitpid($p, 0)`. Check each index is present and strictly ordered. Search for KILL after disarm to exclude the alarm handler. Red at base. | **REAP** move the normal kill below `waitpid` and the status save → `M5.2 kill before reap`. **EARLY** remove the flag loop → the same structural check. PID reuse within microseconds cannot reliably be observed in a runtime test. |
| **M5.2 · (b)** `wrapper` | In the same decoded program pin `exit 125 unless defined $p`, `setpgrp(0, 0) or exit 125` and `exec @ARGV; exit 127`. These structural checks cover branches that the missing-CLI fixture cannot force. | **SETUP** change either setup exit to 1 and **EXEC** change 127 to 1, separately → `M5.2 wrapper failure codes`. |
| **M5.3 · (c) R2-N4** `exitleak` | Add the normal-exit body below with `run_fixture("exitleak_ignore", body, 10)`. Require `done`, elapsed <5,000 ms, exact M4.9 success toast, two receipts and no worker. Keep the existing success and permission cases. | **TERM** change only normal KILL to `kill 15, -$p` → `M5.3 TERM-ignoring orphan after exit 0` fails the bound. Run `exitleak` alone so the behavioral failure stands independently of M5.2. **ONE** skip latest → M5.3 two receipts. **RC** return 1 for a successful child → M5.3 exact success. |
| **M5.4 · (c) R2-N5** `review` | Check `ct.get("known_hosts")` from `ex.build_state()` after `_brief` against an independent literal array of two dictionaries. Require exactly `host_id, trust, relay_favour, perturbed_at_yr` with values `("orb_sol-a:1", 0.5, false, 0.0)` and `("orb_sol-b:2", 0.25, true, 1.5)` in order. Keep the B1 source check. | **STRINGS** replace only the stub array with the two ID strings → `M5.4 known_hosts objects after _brief`. The old size check still passes. |
| **M5.5 · (d)** `wrapper` | On the raw generated program require at least one `\$` and no dollar left after stripping every `\$` pair. Then call real `Exporter._upload` with `g(FAKE_CLI)`, `set_fake(log, "auth")`, scratch arguments and alarm 10. Require rc 1, captured `gcloud auth login` from stderr and one receipt. Clear the fixture. | **DOLLAR** unescape just `$?` in the GDScript program → `M5.5 shell escapes`. **OUT** replace the worker call with `OS.execute("/usr/bin/perl", argv)` → `M5.5 captured auth stderr`. **STDERR** change only `true` to `false` → same capture check. |
| **M5.6 · (f)** M5-G1 with no filter | First reproduce the silent green on a damaged exporter. Replace both compile-time `Exporter`/`Guard` constants with runtime variables. At the start of `run_all` load `res://ui/playtest_exporter.gd` as GDScript. If null or `not Exporter.can_instantiate()`, print the exact line below, `quit(1)` and return before touching guard, demo or tests. Only on success assign `Guard = Exporter.PlaytestSecretGuard`. Use `=` or explicit types for both `var g := Guard.new()` sites so dynamic loading compiles. | **PARSE** append a newline and `func broken(` to the exporter → the direct command must now fail loudly. **SILENT** with the same damage restore the preloads or use `quit(0)` → the negative gate below goes red. |

M5.3 fixture body after the standard receipt line (one shell line). Ignore TERM **before** forking so even an unscheduled child inherits the disposition. Both streams stay open in the child. The CLI exits normally without waiting.

```sh
exec /usr/bin/perl -e '$SIG{TERM}=q(IGNORE); my $c=fork(); exit 125 unless defined $c; exit 0 if $c; sleep 12'
```

M5.6 negative gate, with PARSE applied only for this check. Use a fresh process without a Make wrapper. The judge's base rc 0 fails this gate. Restore the exporter before positive runs.

```sh
(
  rc=0
  msg=$(AILANG_BIN=runtime/bin/ailang godot --headless --path . --script tests/test_playtest_exporter.gd 2>&1) || rc=$?
  test "$rc" -eq 1 &&
    printf '%s\n' "$msg" | grep -Fx 'playtest-exporter: FAIL cannot load res://ui/playtest_exporter.gd' &&
    ! printf '%s\n' "$msg" | grep -Eq '^playtest-exporter: [0-9]+ passed, 0 failures$'
)
```

### Per-file budget and execution order

| File | Estimated changed LOC | Work |
|---|---:|---|
| `ui/playtest_exporter.gd` | 35 | Wrapper, signal ordering and shell contract comments |
| `tests/test_playtest_exporter.gd` | 100 | Runtime load, alarm checks, wrapper test, orphan and host checks |
| **Total** | **135** | Target ≤150 additions plus deletions across both scripts |

1. **8 min** for red M5.1, M5.2 and PARSE. M5.3–M5.5 preserve working behavior. Run M5.5 before adding the M5.2 order assertion so the baseline for capture is green. Demonstrate TERM on the old post-reap kill, STRINGS, DOLLAR and OUT before relying on the new checks.
2. **10 min** for the fixes and focused runs. Repeat TERM on the final normal path. Run each remaining mutation separately. Preserve M4 timeout and signal coverage with `-- --only=pipe,termtrap,sigkilled`. **R5** removing only the handler KILL must fail N1. **R6** dropping the signal mapping must fail N2's exact `exit 137` toast.
3. **7 min** for restored M5-G1 then M5-G2, `make uid-guard`, `make script-gate-lint` and `make python-guard`. Require rc 0 for each, an exporter summary with **more than 205 passes and 0 failures**, all M5.1–M5.5 labels, and unchanged pull 195/0. Any unexpected sandbox difference is **UNINFORMATIVE UNDER SANDBOX**. Record it and require controller evidence outside the sandbox. Never label it a regression. Never count a missing summary as green.
4. **5 min reserve** including joins and recording mutation results. Check `git diff --numstat 863143e9`, `git ls-files --others --exclude-standard` and `jq -e . .ailang/state/sprints/sprint_W16-2.json`. Only the two scripts and sprint artifacts are allowed. Record M5 evidence in its notes for the controller and independent judge.

### M5 risks

- A stopped child must still time out. Keep `SA_NOCLDSTOP`, the pre-fork mask and atomic wait together. A plain sleep after a flag check can miss a fast exit. The order assertion deliberately depends on the program's structure.
- Cold starts can still exceed the separate 5 s test bound. Keep the original rc 42 labels and report any repeat with elapsed time and receipt count, without printing arguments, credentials or environment values.
- `settle` can fail before `shutdown` finishes joining. Retain the join and cleanup, run mutants individually with a 180 s outer bound and allow up to two 12 s sleeps for TERM. Keep the normal 30 s M4 fixtures intact.
- A static exporter reference can prevent the runner itself from compiling. The direct PARSE check must see the suite's own diagnostic and rc, even when Godot prints its own errors. This covers exporter load failure only.

## M6 · Judge follow-ups (row 7ce): setpgrp race, child mask restore, stop path

**One executor run · 30 minutes work + 5 reserve · 150 changed LOC.**
Depends on M5. This extends [W16-2 AC4](wave16-live-ai-contact-and-charter-policies.md#acceptance-criteria) on `mission/stapledon-iter169`. Registry reuse is `none`. Reuse the Godot runner and macOS system Perl with core POSIX.

### Controller baseline at `a937c27d`

Run from the clone root. Use the same five gates after restoration, plus the separate M6 stress run below.

| Gate | Command | Controller result |
|---|---|---|
| M6-G1 | `AILANG_BIN=runtime/bin/ailang godot --headless --path . --script tests/test_playtest_exporter.gd` | rc 0, `playtest-exporter: 229 passed, 0 failures` |
| M6-G2 | `sh tests/test_pull_playtest_log.sh` | rc 0, `pull-playtest-log: 195 passed, 0 failures` |
| G3 | `make uid-guard` | rc 0 |
| G4 | `make script-gate-lint` | rc 0 |
| G5 | `make python-guard` | rc 0 |

The controller saw 9 exits of 125 in 3,000 decoded `/usr/bin/true` trials (37 s, load ~20). The judge saw 0/6,000 with the parent call removed. In a separate planner probe that logged the child's group on failure and stopped at 11 failures, **all 11** had errno 1 and `getpgrp() == $$` (2,467 trials). The guarded program below returned 0 on all 3,000 trials in 55 s. These probes ran in memory on macOS.

### Binding scope and cuts

- Execution changes only `ui/playtest_exporter.gd` and `tests/test_playtest_exporter.gd` plus M6 progress in the sprint JSON. Keep both copies, argv, shell capture, PATH, environment, classification, local files, toasts and the 60 s production alarm per copy. Only a redundant group setup failure changes behavior.
- Cover 7ce(a)–(d). Cut 7ce(e), the pre-existing case of an outside TERM to the wrapper. No forwarding handlers, new tracked fixtures, Make changes, Python, real gcloud, network, bucket access or Git writes. The controller commits.
- Keep generated files under `fresh("m6")` in ignored `.godot/tmp/playtest-exporter`. For gate processes isolate HOME, Godot user data/logs and TMPDIR in private repo scratch or `mktemp -d /tmp/w16-m6.XXXXXX`. Never access the real home or `~/.ailang`. Run serially.

### 7ce(a) · Accept a group the parent already established

Replace only the child setup line. This is the decoded Perl around the change.

```perl
if ($p == 0) {
  setpgrp(0, 0) or getpgrp() == $$ or exit 125;
  sigprocmask(SIG_SETMASK, $mask) or exit 125;
  exec @ARGV;
  exit 127;
}
setpgrp($p, $p);
```

The exact new GDScript string line is `  setpgrp(0, 0) or getpgrp() == \\$\\$ or exit 125;`. Escape **both** dollars. Keep the parent attempt before either `delset` and the alarm. Add a comment explaining the two orders. The child establishes its group or verifies leadership before exec. The parent can establish it even if the child has yet to run. Dropping that attempt opens a window for the alarm to signal a missing group if the child is delayed past the deadline. Blocking CHLD/ALRM until `sigsuspend` protects pending notifications but does not schedule the child.

Both paths signal `-$p`. Keep `SA_NOCLDSTOP`, the flag loop, TERM then KILL on alarm (142), and normal disarm → KILL while the zombie reserves the PID → sole reap. Preserve ordinary status, 128 + signal, 125 for actual setup failures and 127 for exec failure. In `test_wrapper` replace only M5.2's old child literal with the full decoded line above, including the final 125. Keep its fork/exec pins, `M5.2 kill before reap` and M5.5 intact.

### Red-first tests and mutation contract

Add `signals` to the default list and help. Document `groupstress` in help as **opt-in, required for M6**. Keep the 37–55 s serial loop out of the default run. Append ` -- --only=<names>` to M6-G1. Each row has one exact `check` label. Print counts, rc and elapsed separately. Run each mutant alone in a fresh process, require the named assertion and rc 1, restore from scratch and `cmp` before continuing. A crash, parse error or missing summary cannot kill a mutant.

| Row / suffix | Fixture and named check | Mutation → required red |
|---|---|---|
| **M6.1 · (a)** `groupstress` | `M6.1 true x3000 no exit 125` requires driver rc 0 and exactly `runs=3000 ok=3000 setup=0 other=0`. | **RACE** revert just the child line to `setpgrp(0, 0) or exit 125;`. Require ≥1 real 125 in up to three complete batches. Stop after the first red batch. |
| **M6.2 · (a)** `signals` | `M6.2 group leadership required` checks forced failure as leader → 0 and as nonleader → 125, using the two scratch variants below. | **RACE** → leader returns 125 deterministically. **BYPASS** replace `getpgrp() == $$` with `1` → nonleader returns 0. |
| **M6.3 · (b)** `signals` | `M6.3 CLI mask restored` requires clear input, exact `0 0` and rc 42. | **RESTORE** delete the child `sigprocmask(SIG_SETMASK, $mask) or exit 125;` → `1 1`. |
| **M6.4 · (c)** `signals` | `M6.4 inherited CHLD wakes` starts with CHLD blocked, expects `1 0` and immediate exit 42 under a 2 s alarm. | **CHLD** delete only `$mask->delset(SIGCHLD);` → alarm 142. |
| **M6.5 · (c)** `signals` | `M6.5 inherited ALRM fires` starts with ALRM blocked, expects `0 1` and rc 142 under a 1 s alarm, elapsed <5,000 ms. | **ALRM** delete only `$mask->delset(SIGALRM);` → slow CLI exits 42 after 3 s. |
| **M6.6 · (d)** `signals` | `M6.6 stopped CLI times out` requires clear input, `0 0`, the stop marker, rc 142 under a 1 s alarm and elapsed <5,000 ms. | **STOP** replace only the SigAction flags argument `SA_NOCLDSTOP` with `0` → stop wakes the normal path, rc 137 on the planner's Mac. |
| **M6.7 · (d)** `wrapper` | `M6.7 alarm TERM before KILL` requires the contiguous normalized `local $SIG{ALRM} = sub { kill 15, -$p; kill 9, -$p; exit 142 };`. | **NO_TERM** delete the handler TERM. **SWAP** reverse the two kills. Each fails the order check even if the CLI never handles TERM. |

**Driver.** Use `put` to write the decoded `Exporter.build_argv("c", ["a"], "d", seconds, "p")[1].replace("\\$", "$")`, a Perl driver and a Perl fixture to scratch. Use raw GDScript multiline strings for the driver and CLI to preserve Perl's `\n` and plain dollars. Pass only paths and a mode through `OS.execute("/usr/bin/perl", argv, out, true)`. Bind `my ($path, $fixture, $mode) = @ARGV;` in the driver, read the entire file at `$path` into `$w` and run it via list-form Perl exec/system so the shell cannot expand decoded dollars. Use 10 s for ordinary probes unless specified. Capture and compare complete trimmed output including line breaks.

For M6.1 one driver loops 3,000 times over `my $s = system("/usr/bin/perl", "-e", $w, "/usr/bin/true");`. Count raw status 0 as ok, `(125 << 8)` as setup and everything else (including launch errors and signals) as other. Increment the run count on each attempt and print the counts once. Exit nonzero on any failure. No retries inside a batch.

For M6.2 use `exec "/usr/bin/perl", "-e", $w, "/usr/bin/true"`. Replace only `setpgrp(0, 0)` in a decoded copy with this expression. The child waits for the real parent to establish the group, then reports a false return. The 126 sentinel makes a missing group fail the check.

```perl
do { for (1..2000) { last if getpgrp() == $$; select undef, undef, undef, 0.001 } exit 126 unless getpgrp() == $$; 0 }
```

In a fresh nonleader copy remove `setpgrp($p, $p);` and replace `setpgrp(0, 0)` with `0`. Require each substitution to match once. Both arms run against the current guard, including under RACE. Never modify the M6.1 program.

For M6.3–M6.6 seed the caller in the driver immediately before exec. Use modes `clear`, `chld`, `slow` and `stop` respectively. Split the inherited bits across two tests so the other wakeup remains available even under mutation. The child's saved mask must still match the caller's.

```perl
use POSIX qw(SIG_SETMASK SIGCHLD SIGALRM sigprocmask);
my $m = POSIX::SigSet->new();
$m->addset(SIGCHLD) if $mode eq "chld";
$m->addset(SIGALRM) if $mode eq "slow";
sigprocmask(SIG_SETMASK, $m) or exit 126;
exec "/usr/bin/perl", "-e", $w, "/usr/bin/perl", $fixture, $mode;
exit 126;
```

Use this CLI. Query the current mask by blocking an empty set. The stop watchdog inherits the CLI group and pipes. Normal alarm cleanup kills both. If the wrapper misses the stop deadline, the watchdog resumes its own parent so the fixture can finish with the wrong status.

```perl
use POSIX qw(SIG_BLOCK SIGCHLD SIGALRM sigprocmask);
my $m = POSIX::SigSet->new();
sigprocmask(SIG_BLOCK, POSIX::SigSet->new(), $m) or exit 126;
$| = 1;
print 0+$m->ismember(SIGCHLD), " ", 0+$m->ismember(SIGALRM), "\n";
sleep 3 if $ARGV[0] eq "slow";
if ($ARGV[0] eq "stop") {
  my $id = $$;
  my $watch = fork();
  exit 126 unless defined $watch;
  if (!$watch) { sleep 4; kill "CONT", $id if getppid() == $id; exit 0 }
  print "stopping\n";
  kill "STOP", $$ or exit 126;
}
exit 42;
```

### Per-file budget and execution order

| File | Estimated changed LOC | Work |
|---|---:|---|
| `ui/playtest_exporter.gd` | 6 | Child guard and group-order comment |
| `tests/test_playtest_exporter.gd` | 144 | Dispatch, M5.2 pin, scratch driver, CLI, stress and signal assertions |
| **Total** | **150** | Additions plus deletions across both scripts |

1. **10 min** for tests first. On the old wrapper require `M6.2 group leadership required` and the revised `M5.2 wrapper failure codes` red. Record the base stress counts even on a clean batch. Establish M6.3–M6.7 on working behavior.
2. **12 min** for the guard and focused `-- --only=wrapper,signals,pipe,termtrap,exitleak,sigkilled` run. Exercise every table mutation, including RACE on the final guard. Record rc, labels, counts, elapsed and byte restoration in M6 notes.
3. **8 min** for restored M6-G1 (>229 passes, zero failures, M6.2–M6.7 present), M6-G2 (unchanged 195/0), G3–G5 and **M6-G6** (M6-G1 `-- --only=groupstress`, 3,000/3,000 successes). Require rc 0 and both suite summaries. For **M6-G7** run `git diff --numstat a937c27d`, `git ls-files --others --exclude-standard` and `jq -e . .ailang/state/sprints/sprint_W16-2.json`. Only sprint artifacts and the two granted scripts may differ.
4. **5 min reserve** for extra mutant batches and recording evidence. Label sandbox-only differences **UNINFORMATIVE UNDER SANDBOX** and obtain controller evidence outside the sandbox before judging those results.

### M6 risks

- At a constant independent 1/1,000 rate the chance of observing RACE is about 95% in 3,000 and 99.99% in 9,000. Scheduling varies. If all three mutant batches miss, report the stress mutation as inconclusive and retain the mandatory deterministic M6.2 red. Never count unrelated errors as a reproduced race.
- Keep a 180 s outer bound per batch or focused invocation. A simultaneous block of both signals could hang a damaged wrapper. Single-bit probes preserve the alternate exit. The stop marker must precede the timeout, and the fixture must finish within the bound.
- KILL can preempt a TERM trap. Check source order for that pair and retain N1's independent runtime KILL coverage. Keep the M5.5 raw escape and real shell checks alongside the direct Perl tests.

## M7 · Judge follow-ups (row 7cf): mask-restore pin and the RACE stress rule

**One executor run · 10 minutes work + 5 reserve · 8 changed LOC.** Depends on M6. W16-2 AC4, registry reuse `none`. Reuse the default `wrapper` test.

### Baseline at `296040f2`

**G1** is `AILANG_BIN=runtime/bin/ailang godot --headless --path . --script tests/test_playtest_exporter.gd`. Controller gates below all returned rc 0 (G1 235/0 in ~25 s, load ~4).

Planner ran `grep -nE 'sigprocmask|sigaction|waitpid|exit 125' tests/test_playtest_exporter.gd` and G1 in separate scratch projects. **Each** guard deletion below survived at 235/0, rc 0, as did bare `waitpid($p, 0);`. The mask calls in the fixtures guard with 126. With `-- --only=wrapper,signals` or the relevant subset, removing the whole restore failed M6.3–M6.6, removing the reap failed M5.2 kill before reap, and fork-guard deletion, RACE and exec-fallback deletion each failed M5.2 wrapper failure codes. RACE also failed M6.2. The macOS certificate diagnostic is **UNINFORMATIVE UNDER SANDBOX**.

### Binding scope and exact test change

Only `tests/test_playtest_exporter.gd` plus M6/M7 sprint notes and M7 JSON progress. Leave `ui/playtest_exporter.gd` byte-identical throughout. Preserve uploads, toasts, exit mappings, timings and dispatch. No new fixtures, dependencies, real gcloud, network, buckets or Git writes.

In `test_wrapper` immediately after `M5.2 wrapper failure codes`, use the existing decoded, whitespace-normalized `program`. Give each failure its own label and keep M5.2 intact.

```gdscript
	check("M7.1 child mask restore or exit 125",
		program.contains("sigprocmask(SIG_SETMASK, $mask) or exit 125;"))
	check("M7.2 block signals or exit 125",
		program.contains("sigprocmask(SIG_BLOCK, POSIX::SigSet->new(SIGCHLD, SIGALRM), $mask) or exit 125;"))
	check("M7.3 install CHLD handler or exit 125",
		program.contains("sigaction(SIGCHLD, $act) or exit 125;"))
	check("M7.4 reap expected child or exit 125",
		program.contains("waitpid($p, 0) == $p or exit 125;"))
```

**Why structural.** In decoded Perl, changing only the restore operation to `-1` gave EINVAL on this Mac. The guarded wrapper exited 125 without CLI output. Dropping its guard ran the marker CLI and returned 42. The literal checks cover all four sites without extra default processes or dependence on invalid-operation handling. Keep M6.3 as the live success check.

### Red-first tests and mutation contract

In fresh scratch copies drop only the indicated ` or exit 125`, keeping the semicolon and all arguments. Use `G1 -- --only=wrapper`. Require rc 1, the sole named failure and a complete 9/1 summary per mutant.

| Required red check | Single mutation in WRAPPER (base line) |
|---|---|
| `M7.1 child mask restore or exit 125` | **MASK** L364 → `sigprocmask(SIG_SETMASK, $mask);` |
| `M7.2 block signals or exit 125` | **BLOCK** L355 → `sigprocmask(SIG_BLOCK, POSIX::SigSet->new(SIGCHLD, SIGALRM), $mask);` |
| `M7.3 install CHLD handler or exit 125` | **ACTION** L359 → `sigaction(SIGCHLD, $act);` |
| `M7.4 reap expected child or exit 125` | **WAIT** L376 → `waitpid($p, 0) == $p;` |

### Per-file budget and execution order

| File | Changed LOC | Work |
|---|---:|---|
| `tests/test_playtest_exporter.gd` | 8 | Four two-line checks, no deletions |
| `ui/playtest_exporter.gd` | 0 | Read only. Sprint bookkeeping excluded from LOC. |

1. **3 min.** Run serially. Isolate HOME, CFFIXED_USER_HOME, Godot data/logs and TMPDIR under `mktemp -d /tmp/w16-m7.XXXXXX`. Never touch the real home or `~/.ailang`. Build scratch Godot projects with private `.godot/tmp`, copied class/UID caches and a private `ui/` for each mutant. Link unchanged resources and the current tests. Generate each exporter from base with exactly one substitution. Add the checks, run the four reds first, then require pristine `wrapper` 10/0. Log labels, counts, rc and elapsed.
2. **4 min + 5 reserve.** Choose **(i)** to preserve M6's rule. In a separate scratch project replace the child group line with `setpgrp(0, 0) or exit 125;` (**RACE**). Require `G1 -- --only=wrapper,signals` rc 1 with both `M5.2 wrapper failure codes` and `M6.2 group leadership required` red. On that same mutant run **one to three** complete `G1 -- --only=groupstress` batches. Record each batch number, runs/ok/setup/other, rc, label and elapsed. Stop at the first `M6.1 true x3000 no exit 125` red with rc 1, runs=3000, setup≥1, ok+setup=3000 and other=0. Retry only a clean 3000/3000 miss. Three misses are inconclusive. M6's first batch (2991/9/0) already met the stop rule.
3. **3 min.** On the real tree require rc 0 for G1 (`playtest-exporter: 239 passed, 0 failures`, all four labels), G1 `-- --only=groupstress` (1/0, `runs=3000 ok=3000 setup=0 other=0`), `sh tests/test_pull_playtest_log.sh` (unchanged 195/0), `make uid-guard`, `make script-gate-lint` and `make python-guard`. Check `git diff --numstat 296040f2`, `git ls-files --others --exclude-standard`, `git diff --exit-code 296040f2 -- ui/playtest_exporter.gd` and `jq -e . .ailang/state/sprints/sprint_W16-2.json`. Enforce scope above.

### M7 risks

At an independent 0.14% per run, detection is ~98.5% in 3,000 and ~99.9997% in 9,000. Scheduling varies. Keep both deterministic reds mandatory and stress opt-in. Bound each invocation at 180 s. Reject timeouts, parse errors, incomplete counts or other failures as race evidence. Label sandbox-only differences **UNINFORMATIVE UNDER SANDBOX** and obtain controller evidence before judging them.
