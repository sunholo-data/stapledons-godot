# Stapledon's Voyage: Godot rebuild

**Godot 4 renders the game. An AILANG simulation runs as a child process and
talks newline-delimited JSON (NDJSON) over stdin/stdout.** See ADR 0001 in the
design repo.

| Repo | Role |
|---|---|
| `../stapledons-design` (sunholo-data/stapledons-design) | **What** the game is: vision, feature designs, the normative physics spec (`physics/relativity-spec.md`), the roadmap (`roadmap/r1-foundations.md`) |
| this repo | **How** it's built: implementation design docs, sprints, code, tests |
| sunholo-data/ailang-packages `packages/relativity` | The `sunholo/relativity` AILANG package, the single source of physics maths |
| `../../stapledons_voyage` | The retired Go/Ebiten version. Reference only; never port code from it without checking the physics spec's audit |

## Commands

```sh
make test      # headless: physics reference, sim vs closed form, VM/interpreter parity, strict-VM core (nightly on main: tools/rig_nightly.sh)
make golden    # GPU shader vs CPU reference, sub-pixel (needs a GPU window; works from the Studio shell)
make capture   # sim-driven voyage → renders/*.png (inspect them; that is the visual check)
make run       # interactive
```

AILANG is pinned to **v1.0.0** (CI, the bundled runtime and the lockfile move together; bump all three at once). Use the same version on `PATH`, or `AILANG=runtime/bin/ailang`. Use `--package-dir sim` for `run`, `--package sim` for
`check`. zsh does not word-split `$flags`, so use `${=flags}`.

**Large assets (D-18).** The sky textures (about 164 MB) aren't in git. `make sky-assets`
fetches them by sha256 from the public bucket `gs://stapledons-voyage-assets/sky/`
(pins in `data/sky/SHA256SUMS`) in seconds, or regenerates them if the bucket lacks
them. `make sky-publish` (maintainers, gcloud) uploads new pins. Dev builds:
`make publish-dev` uploads to the private `gs://stapledons-voyage-dev-builds`, and
Mark installs with `tools/install_review_build.sh --dev`. Releases use GitHub. All
infrastructure is recorded in `infra/gcp/setup.sh` (Terraform-portable).

**One playable dev build (Mark, 2026-11-09).** Combine the active cockpit and AI-panel work before publishing the normal `--dev` update. Mark wants one installed app, updated in place, rather than separate feature builds or branch-specific installation commands. Incorporate current `main` before publication; do not replace the shared channel with a feature build that drops previously delivered work. Keep visual acceptance distinct from publishing a combined review candidate.

**Tags (Mark, 2026-10-15).** A dev tag (`v*-dev.*`, e.g. `v0.4.0-dev.30-crew-replies`)
builds the macOS zip straight away; tag it only after a green local `make test`
(use the pinned runtime: `PATH=$PWD/runtime/bin:$PATH make test`). Any other `v*` tag
is a release: `release.yml` runs the full CI suite first and builds only if it passes.

**Merges (Mark, 2026-11-03; replaces the per-PR rig rule of 2026-10-19).** A PR merges on:
1. the GitHub fast tier, `make ci-fast` (lock, policy lints, strict VM, parity, replay golden, crew parity, about 10 min).
   **Loop lab (D-218, Mark, 2026-12-18: "this needs to be fixed, fast iteration is needed"):** the loop's per-PR checks
   run on the strict bytecode VM only (`make ci-loop`: `loop-test` as `ailang test --strict-bytecode`, replay,
   firewall, chart, TUI goldens and scripted game), as parallel GitHub jobs beside the core job (`make ci-fast
   CI_NO_LOOP=1`), so a loop PR's answer is the longest job, not the sum. The engine comparisons (strict VM vs
   interpreter: `loop-parity`, `loop-tui-parity`, `loop-chart-parity`) and the loop's named tests on the interpreter
   (`loop-interp-test`) run nightly on `play/loop-lab` (`.github/workflows/loop-nightly.yml`), which opens or comments
   on a `loop-nightly` issue when red and closes it when green again; they stay in `make test`;
2. the targeted gates for what it touches, run locally by the executor: headless and quick. **A merge never waits on the GPU or
   a quiet host** (Mark, 2026-11-06: "we shouldn't be using the gpu so much for quick merges"): no `make golden`, no
   rig runs, no reruns under load. A visual change adds its golden case, runs that one case only if the GPU is free
   right then, and otherwise leaves it to the nightly `rig/golden` and Mark's dev build;
3. the cross-family evaluation (generator ≠ judge);
4. for anything visual or audible, Mark's OK on a dev build: `make publish-dev` from the PR's clone, and Mark
   installs with `tools/install_review_build.sh --dev`.

The full `make test` + `make golden` (70+ min) runs once a night on main: `tools/rig_nightly.sh` (launchd
`dev.stapledon.rig-nightly`, `tools/launchd/`) runs it in two halves on main's head: `make test` as `rig/full`
whenever the CPU is free, then `make golden` as `rig/golden` once the GPU is idle too, since local-model evals
hold the GPU most nights (2026-11-06). The nightly runs `make test` with `LOOP_SUITES=off` (D-232 B): the loop-lab suites run on `play/loop-lab`'s loop nightly and in main's `ci-fast`, not in main's night. A red night opens a `nightly-rig` issue: fix forward or
revert first thing. Per-PR runs (serialised, ~70 min each) queued for hours and mostly failed on host load, not
bugs. `tools/rig_check.sh <PR> [--golden]` is still there for a change risky enough to want the whole suite
first. Release tags run the full CI suite. main is not branch-protected.

**GitHub access (Mark, 2026-10-30).** Use the `gh` CLI, not the GitHub app connector.

## Game loop first: the play loop (Mark, 2026-12-14, D-185/D-186)

**Text first, beauty after.** Gameplay is made good in the `sim/loop/` kernel and played in the
terminal (`make play`) before any mechanic gets VFX, a Godot screen or a dev build. Process in full:
`design_docs/planned/r3/loop-lab.md` §7.

- Mark plays from source in the play clone `../stapledons-godot-loop-lab` (herdr on the Studio);
  `make play` compiles at launch, so no CI stands between a change and his next game.
- Agents change rules or screens in their own side clones, test-first, then run **`make play-quick`**
  (about 40 s: the loop type-checks, the kernel's checks pass). Green: **fast-forward the play clone**
  and tell Mark what is new and which seed shows it. Nothing slower stands between a change and his
  next game.
- In the background, before `main`: the full play gates (`AILANG=runtime/bin/ailang make loop-test
  loop-parity loop-firewall loop-replay-test loop-tui-test loop-step-test loop-agent-test
  ai-live-guard-static`, about 5 minutes), push, the GitHub fast tier, the cross-family evaluation.
- His games (`playtests/runs/*.{keys,md,ndjson}` in the play clone) are the feedback: read what he
  pressed and saw as well as his notes.
- New mechanics go into the kernel, never into the frozen campaign drivers (design §9).
- A part Mark calls right is **locked** (the table in §7). Its slice of the client contract freezes,
  and parallel agents may then build its UIs (Godot, the TUI's pictures and sound) against it.

## Development cycle: design doc → sprint plan → execute → evaluate

1. **Design doc.** Write it in `design_docs/planned/<release>/<id>.md`, using the
   format in `design_docs/README.md`.
   - It opens with the **pillar-alignment table**. Use the `game-vision-designer`
     skill to score it.
   - It links to the design-repo feature docs and physics-spec sections it
     implements.
   - Every acceptance criterion must be checkable by a command.
2. **Sprint plan.** Use the `sprint-planner` skill. Output goes to
   `design_docs/planned/<release>/<id>-sprint.md` plus
   `.ailang/state/sprints/sprint_<id>.json`. **Stop for approval** before
   executing.
3. **Execute.** Use the `sprint-executor` skill: test-first, progress in the
   sprint JSON.
4. **Evaluate.** Use the `sprint-evaluator` skill, run by a *different* agent
   or model from the executor (generator ≠ judge). It scores 100 points, 70 to
   pass. Output goes to `.ailang/state/evaluations/`.
5. **Landing.** Move the design doc to `design_docs/implemented/<release>/`,
   update the design repo's roadmap status, and add a changelog entry.

The R1 roadmap is also drafted as a `mission-control` charter
(`design_docs/stapledon-mission.md`). Mark armed the loop on 2026-09-27 and
ratified the charter on 2026-09-28 (ledger D-1). Inspect the current launchd
and issue status before reporting what it is doing; scheduling does not mean
an iteration is running.

## Recording Mark's decisions

The loop asks questions as OPEN rows in the charter's decision ledger
(`design_docs/stapledon-mission.md`, `## Decision ledger`) and lists them on
issue #1. Mark answers through either of two channels, **equal in rank**:

- **Remotely:** comment on issue #1 from his GitHub account.
- **In an attended session:** when Mark states a ruling, record it straight
  into the ledger. Don't send him back to the issue:

  ```sh
  A=~/dev/sunholo-data/ailang/scripts
  $A/mission_answer.sh --id D-n --answer "one line, no leading ANSWERED" \
      --file design_docs/stapledon-mission.md --commit
  $A/mission_decisions.sh --check --file design_docs/stapledon-mission.md && git push
  ```

  If the loop is mid-iteration (`~/.ailang/state/mission-stapledon.pid` is
  alive), do this from a separate worktree on `origin/main` and push. The loop
  rebases onto it.

Only the **unattended** loop is barred from resolving rows itself. This is
`mission-control` gate 0, "ATTENDED LEDGER EDITS".

## Definition of done (gates, in this order)

1. **The GitHub fast tier and the change's targeted gates are green; main's nightly `rig/full` (`make test`) stays green.**
2. **Physics.** Every visual that shows SR or GR has the following, *before*
   it merges:
   - check values from `stapledons-design/physics/relativity-spec.md` asserted
     in `tests/test_physics.gd`;
   - a GPU-vs-CPU golden case in `make golden`;
   - reference renders you have actually opened and looked at.
3. **Physics maths lives in `sunholo/relativity`.** New formulas go into the
   package first: tests, `CHANGELOG`, `[release] kind`, `ailang pkg quality`
   with no gates, then publish. The simulation then pins the new version. GDScript
   and shaders mirror the package; they are never the only copy.
4. **The simulation core stays pure.** `sim/core.ail` must pass
   `--strict-bytecode` (`make strict`). I/O belongs in `sim/ship.ail` only.
   The VM and the interpreter must stay bit-identical (`make parity`).
5. **Precision.**
   - Godot `Vector3` is float32, so physics that needs precision uses float64
     scalars.
   - Take γ and 1−β from the simulation or package; never compute `1.0 - beta`
     near c.
   - Every lookup table must be finite across its whole range, with a test.
6. **Determinism.** The simulation has no hidden state. Given the same seed and
   inputs, it must produce byte-identical output. Every AI output (prose or bounded
   candidate selection) enters the sim solely as a validated, recorded input (`D-7`)
   with a deterministic pure-AILANG fallback offline.
7. **Gameplay mechanics, decision quality & self-play illumination**
   ([design_docs/planned/r3/strategy-playtest-and-spire-director.md](design_docs/planned/r3/strategy-playtest-and-spire-director.md)).
   Never optimize or gate on a single numerical "fun KPI" (Goodhart's Law). Every
   design doc, sprint, and evaluation touching player choices, resources, pacing,
   or events must satisfy four rules:
   - **Strategy-first UX:** `0 ms` point-and-click and hotkey screen access; visual
     character movement and beauty are ambient diorama presentation, never physics-collision
     gates blocking decisions.
   - **Meier/Johnson decision structure:** choices must be *informed* (variables bound on
     the card via `D-21` before confirm, never blind coin flips), trade *incommensurable*
     currencies (crew proper years vs. free mass vs. Earth centuries vs. Archive trust),
     flip *situationally* across ship/star states, and avoid a single dominant strategy.
   - **Three-layer playtesting:** (1) pure-AILANG *pathology guardrails* (catching physics
     or hidden-truth leaks `D-68`, dead/dominant options, and early soft-locks—never
     auto-tuning silently to hit a percentage), (2) *Quality-Diversity (`MAP-Elites`)
     persona illumination* proving distinct Captain archetypes produce distinct viable
     voyages, and (3) *player-visible-only think-aloud game runs* critiqued for real
     dramatic friction.
   - **Diegetic Spire-coupled AI pacing:** AI event guidance selects *only* among
     sim-legal, pre-authored candidates (`D-7`), never overrides player choices, never
     exposes fourth-wall "Director/Orchestrator" UI, and manifests high-resonance nudges
     solely through in-world Spire/Archive tells (light, hum, `ArchivePresenceView`
     sensor-confusion clues).

## Python

**The game is AILANG + Godot.** Simulation, physics, data pipelines and offline
tools are AILANG; image, file and GPU I/O is Godot (a headless `--script` is
fine); shell is for downloads and glue. Python is allowed only as:

- an **oracle**: an independent reference in a second language, which catches
  bugs the VM and the interpreter would share;
- a **harness**: glue that drives AILANG or Godot in a test and checks evidence;
- a **spike**: throwaway exploration, never a pipeline step; port it or delete it.

Every tracked `*.py` is listed with its role in `tools/python-allowlist.txt`,
and `make python-guard` (part of `make test`) fails on anything unlisted. A new
pipeline step in Python is a defect: write it in AILANG, and when AILANG can't
do it, that's an upstream gap to report, not a reason to fall back. Role `port`
marks the remaining Python pipeline steps awaiting their AILANG port.

## Searching the filesystem (agents and evaluators)

Never walk home or root: no unbounded find, grep -r, rg, fd or du over /, ~,
$HOME, /Users/..., /Volumes or ~/dev, and no -maxdepth above 3 on them. On
2026-10-02 such a walk hung the rig. Search inside the repo or your worktree
(git ls-files piped to grep, or find on a repo subdir with -maxdepth 4). Known
paths: AILANG packages in runtime/cache/registry/OWNER/PKG/VER/ (or
~/.ailang/cache/registry/...), star data under data/, the design repo at
../stapledons-design, Blender work at ~/dev/blender. A PreToolUse hook
(.claude/hooks/no-broad-find.sh) enforces this for every agent in a session.

## Checkouts and Godot .uid files

A weekly audit on the Studio (`~/.local/lib/checkout-audit/`) deletes side checkouts
that have been idle 7 days with nothing uncommitted, unpushed or stashed. Leave yours in
a state it can judge:

- **Commit each `.uid` with its script.** Godot 4 writes `foo.gd.uid` beside every
  script and shader, and this repo tracks them. Stage it in the same commit
  (`git add foo.gd foo.gd.uid`). An untracked `.uid` makes every copy look dirty, and
  `make uid-guard` (part of `make test` and `ci-fast`) fails on a missing one. Stray
  `.uid` files from other work go in their own `chore: track .uid files` commit, never
  swept into a sprint commit. If a pull or rebase stops with "untracked working tree
  files would be overwritten" naming only `.uid` files, delete those files and retry: git
  refuses even when they are identical, and the tracked copy is the one to keep.
- **Side checkouts are full clones named `../stapledons-godot-<topic>`.** When the PR
  merges or the work is dropped, delete the clone after checking that `git status
  --porcelain`, `git log --branches --not --remotes` and `git stash list` are all empty.
- **No local-only branches.** Push a `backup/*` or WIP branch, or delete it. A
  commit that exists in one clone keeps that clone (and its gigabytes) alive forever,
  and still leaves the commit one `rm -rf` from gone.

## Project brain (semantic memory)

`.claude/settings.json` wires the AILANG brain, the same embedding search the game's AI layer will
use. On each prompt, `.claude/hooks/brain-prompt.sh` injects up to 3 project-brain matches
scoring at least 0.55. That floor was measured here; ailang's own hook uses 0.70 over both brains,
and that lets a user-brain frame that matches everything through. On each commit, `.claude/hooks/brain-commit.sh` banks the
commit, with the first 2 KB of any design doc or changelog it touches, into the **main checkout's**
`.ailang/state/brain.db`. It does this even when the commit is made in the attended clone. Search
it yourself with `ailang cache search "<question>"`. Backfill with
`.claude/hooks/brain-commit.sh --backfill <range>`. `AILANG_BRAIN_HOOKS=0` disables both hooks.
The brain is local and untracked.

## AILANG

- **Report every AILANG bug or DX problem** with `ailang messages` to inbox
  `user`, `--from stapledons_godot`, with a minimal repro and the version.
  Export `AILANG_STORAGE_MESSAGING=gcp` and
  `AILANG_MESSAGES_PROJECT=ailang-multivac` first; without them the message only
  reaches a local store nobody reads.
- **Workarounds, re-checked on v0.56.1 (re-check again at each bump; still-needed ones reported as ailang#1783):**
  - Fixed and removed on v0.56.0: the VM's `--entry main` ran an imported module's `main` (ailang#2052 class,
    88bf23f89); `sim/tools/star_names.ail` is `main` again (control: v0.54.18 still runs `extract.main`). Also
    fixed upstream in v0.56.0, nothing in-tree: the verifier's float/`sqrt` SMT leaks (the Kerr contracts), the
    formatter's test-block lets, and the registry validator's memory cap (#2057, server side).
  - Skip v0.56.0, use v0.56.1: v0.56.0's open-vs-closed effect-row check (#1958 M2) rejected the nested `! {FS}`
    callbacks in `ai/service.ail` (ailang#2061, 13-line repro); v0.56.1 reverted it (511cb476e). Re-probe
    `ailang check --package ai` if M2 returns.
  - Open (ailang#1827 fixed in v0.54.10, performance): with crew_core 0.5.0 the busy no-hold crew skip
    measures about 11 s on the Studio (was ~40 s), not the 2 s D-82 hoped for; Mark (2026-10-16)
    accepted that, and `crew-perf`'s `crewSkipUnheld` ceiling is 30 s.
  - Kept on purpose: `ailang check --package` beside `ailang test --package`. Since v0.54.13 the
    test runner type-checks every module and exits 1 on a compile error, but only `check` enforces
    STRICT_FALLBACK_001 (an unannotated empty `Ok`; last confirmed on v0.54.18: `test` passes, `check` fails; not re-probed on v0.56.0, kept regardless).
  - Process, not a bug: run `ailang lock` after `ailang install`; on a clean machine `ailang lock`
    also fills the package cache (`make deps`).
  - Language rule since v0.52.0: an explicitly imported name may not also be defined at module
    level (MOD015). Alias the import (`import M (x as mX)`) or rename. Since v0.54.18 an aliased
    constructor import also matches in a pattern (TC_MATCH_001 no longer fires); `sim/tripphase.ail`
    still maps phases to an index, kept as the module boundary that keeps relativity's `Arrived` apart
    from the Journey constructor.
  - Fixed and removed from the tree on v0.54.13/v0.54.14 (byte-identical outputs unless noted):
    every strict-VM list-literal split (ailang#1736, #1865: the ISM efficacy LUT, cloud planes and
    members are single literals; `applyOverride` is one chain; the crew-names table runs strict,
    `make strict` namesVm; the scripted crossing still uses role ids until the crew console sprint
    (D-80) switches it to names and re-records `crossing_hold`); the #1576 doubling in `ai/voice.ail` and the
    tail-recursive lens-table builders; the #1737 named test checks; the v0.52.0 workarounds (#1460,
    #1461, #1465, #1467, #1473, #1478, #1486, #1503, #1505, #1516, #1517, #1419 notes). The arm64
    and x86_64 replay goldens are identical but still kept per architecture.
  - New in v0.54.18 and used by sunholo/audio (our ailang#1930): `std/audio.wavInfo`,
    `pcm16ToFloats` and checked WAV writers; `std/string.formatFixed`.
  - Fixed upstream, nothing in-tree: `std/env.getEnvOr` of an unset variable on the bytecode VM
    (broken in v0.54.13, fixed in v0.54.14, #1864); std/map on the strict VM and `readLineOpt`
    (v0.54.11); the ~20 GB cold compile of crew_core (v0.54.8, #1812). `spawnProcessResult`
    (#1784), sharedindex scan order (#1795) and `std/package.assetPath` (#1772) are unused here;
    every `--entry` names an exported function (#1797); no `CACHE_WRITE_FAILED` (#1601).
- The game is meant to stress-test the AILANG bytecode VM. When the VM and the
  interpreter disagree, that's an upstream bug: shrink it to a minimal repro
  and report it.
