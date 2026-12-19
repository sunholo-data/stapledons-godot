# LL-1 · R3-LOOP-LANDING-M0 · Where the energy lands in air

**Planned 2026-12-17** · [Landing and contact](loop-landing-contact.md) §§2.1, 4.1–4.5, 9, M0 · base `1b8a4012` · PR target `play/loop-lab`.

Give Mark a checked range for local effects, the light reaching the ship and the feasibility of the preset escape. D-203 and D-207 stand. Report any conflict with OQ-L3's premise to Mark. There are no human-decision gates in this spike.

**One headless session, 280 minutes (4 h 40 min).** Five sequential milestones include tests, source checks and mutation drills. Budget about 450 lines of oracle including checks, plus tables and prose. The design estimated 150–250 lines before the two review objections and per-row checks. For scale, the stdlib oracle in `09d53326` alone added 257 lines.

## Scope and evidence

Execution may add only `tools/landing_m0_ref.py`, one tab-separated line `tools/landing_m0_ref.py` then `oracle` in `tools/python-allowlist.txt`, and additions to [the design](loop-landing-contact.md). Extend its verification table after V22 and append **M0 finding** at EOF. Only this plan and [its state](../../../.ailang/state/sprints/sprint_R3-LOOP-LANDING-M0.json) may also change. The controller handles Git writes and the PR. Leave the existing text, [Q181], ledger, canon, packages, sim (including the kernel), UI, builds and fixtures untouched. M1 owns package work. M1–M5 verification backfill, kernel conflicts and ship-loss rules stay out.

Registry reuse is `none` for all five steps. The independent Python 3.14 oracle uses only the standard library, with tables and tests inside it. The pins in `sim/ailang.toml` and the local lore are read-only references. No new package capability, runtime dependency, network at check time or pipeline step.

For each step write named failing checks first, then implement, run G1 and drill its families under G2. Add the corresponding rows as the work progresses. Use independent reference values, hand limits or separately derived bounds with units and justified tolerances for rounding and table spacing. Reject missing, duplicate, nonfinite or untested rows. Never derive the expected result by calling the function under test. If a printed regression disagrees, show the original, residual and reason. Keep the failed control visible until reconciled without widening its tolerance to fit.

Use §9's `ID | Quantity | Value | Unit` format for **each new number** in the finding, including assumptions, side checks and both ends of a range. Give each scalar a fresh proposed HB ID via G4. Cite existing IDs for unchanged values and assert every one re-derived, with subchecks for every field of a compound row. Keep new rows together under `### M0 check values`. G1 must compare the finding's row IDs, values and units with the checked set and print individual names and results before the summary.

## Work in order

### M0.1 · Sources, atmosphere and entry controls · 55 min · ~90 lines

- Run G4 before allocating IDs. Open the sources and start V23 onward using V9–V12's `# | What was checked | How` style. For each give date, link or file and revision, page/table/equation, what was actually read and what it supports. Mark **not opened** for inaccessible originals, name the summary or abstract actually used, and flag each second-hand number at point of use. Record unsupported choices as Design ranges. V12's failed access supplies no equation.
- Cover Blandford & McKee (1976, *Phys. Fluids* 19, 1130), Heitler–Matthews and nuclear superposition, Gaisser–Hillas profiles, measured X_max versus energy and composition, Collins, Melosh & Marcus (2005, *Meteoritics & Planetary Science* 40, 817), and collisionless shock formation including Weibel-mediated ion shocks. Use Collins for comparison within its impact regime. Identify where extrapolation to a relativistic mirror or from pair plasma fails.
- Start the CLI with the empty-suite failure, then the allowlist entry and G3. Use V9's US Standard Atmosphere 1976 PDAS `bigtables.html` and `atmosTable1SI.html`. Pin geometric height, pressure and density knots, sea-level pressure and temperature, units, constant g and log interpolation. Test monotonicity, inverse round trips and coverage. Give a one-sided altitude limit outside the tables or cite additional knots.
- For vertical entry use **1 kg at 0.99c, 1 kg at 0.999999c and 6,892 kg at 0.999999c** throughout. Use R = 100 m, A = πR², rapidity φ, u = sinh φ and stable kinetic energy. Separate the rounded heavy preset from the exact free-mass quotient. Assert HB-160, HB-163, HB-165 and HB-175..HB-178, including columns, heights and the above-200-km inequality. Track the §4.3 u₀/100 marker separately from exact energy loss. Use 1 km/s as the stop proxy and label the remaining slowdown to rest.
- **Pressure side check.** Print and check §2.1 floats from ρV = m for 1 kg, 1 t, 200 t and 6,892 kg, plus the AC5 touchdown mass, at **1.00000 and 1.01325 bar, 288 K**. Use V7's biosphere 0.1.1 normalization `airDensityRel = (pBar/1.01325)(288/T)`. State how the density profile is scaled, distinguish the native 1976 temperature and unscaled reference from this sensitivity test and the isothermal model. Compare OB-229 and HB-151..HB-153 without editing them.

### M0.2 · Bound A and the reflected sheet · 50 min · ~70 lines

- Check the fixed-area limit and energy and longitudinal momentum budgets first. Use §4.3's decline of pocket kinetic energy with column as the source. Distinguish the altitude where the pocket loses energy from where the driven shell slows. Define the transrelativistic threshold and justify the order-unity coefficient in swept mass ~ E/c² from conservation. For each preset solve ∫A_eff dΣ for the transition column and altitude, once with A_eff = A and again with explicit lateral spreading. Give its parameter, launch depth, sensitivity and geometry assumptions. Check the zero-spread limit and the direction of the shift.
- At those heights and along the entry profile bound the reflected-to-ambient number-density ratio from incident flux, pile-up speed, finite sheet age/thickness and dilution. State the frame. For specified ion species, charge and ionisation fraction compute c/ω_pi and shock formation length in ion skin depths and metres. Bracket growth/saturation factors from the source, available overlap time and a weakly ionised case. Check density scaling. Carry this table into M0.3.

### M0.3 · Bound B and the discriminator · 55 min · ~90 lines

- Recover HB-60's head-on scale (~2γ² m_p c², about 9.4 × 10⁵ GeV per nucleon at top speed). Distinguish total and kinetic energy, per-nucleon and nucleus energy, and pole versus sphere. Weight the changing reflected spectrum by energy lost along the track or bound it with explicit limiting spectra. Check energy closure.
- For nitrogen and oxygen use superposition and measured X_max trends over their stated energy range. Flag extrapolation, especially at the slow preset. From each injection height use the remaining depth in g/cm², first interaction and a normalized Gaisser–Hillas profile. Report X_max, height, ground energy fraction and pencil width for all presets. Define the width measure and include initial aperture, angular spread and lateral shower spread. Bound penetrating and invisible energy separately. The profile tail alone measures remaining calorimetric deposition. Test depth conversion, normalization, limiting depths and fractions in [0,1].
- **Discriminator.** In the same altitude bins compare sheet density ratio, shock formation and overlap lengths, nuclear interaction length (convert grammage with local density) and available column. Test both orderings. Label where A or B is supported under which assumptions and where the split remains unconstrained. Give energy shares as bounds without double counting. Keep a full A–B range where necessary.

### M0.4 · The escape after the stop (§4.5) · 60 min · ~90 lines

- Test zero column, the inverse §4.3 law and up/down column closure first. For each preset compute pressure at the stop and independently at the rounded heights. Tabulate Σ_up = p_stop/g and Σ_down = (p_surface − p_stop)/g. Explicitly compare 58, 76 and 87 km with HB-178's 2.92, 0.193 and 0.0306 kg/m² respectively. Settle the review's ~0.03 at 58 km with the table, distinguishing energy loss, u = 1 and stop.
- **Both directions for every stop.** Model a fresh 1 kg, 0.99c launch at rest, upward to space or forward down to the surface. Recompute u₀ and Δ = asinh(1) − asinh(1/u₀). HB-176's 2.80 × 10⁻⁵ kg/m² is a fast-entry control. Check the actual launch column mΔ/A and minimum m_exit = Σ_path A/Δ to retain u ≥ 1. Downward this is a surface-arrival threshold. Neither crossing u = 1 nor reaching the surface establishes escape. Invert for residual speed, compare upward with gravitational escape, locate renewed stopping where applicable, and check re-deposited energy (initial minus residual kinetic energy) for each failed launch. Handle very large columns without overflow.
- Check m_exit against the at-rest floor and ceiling (c), boost cost m_exit φ in free kg against available reserves, and braking separately at residual rapidity. Compare intact air with a depleted wake by reporting the maximum tolerable remaining column. Label instantaneous injection as optimistic. Bound actual initial motion with canon's finite acceleration and §5 drive-hold limit. Discuss a buoyant climb and the column still above the float. Quantify what the 2.65 kg launch, 5.3 kg card allowance and basking at 0.0203 kg/year buy, including the claimed 130 years. Carry feasible and failed trajectories into the light comparison.

### M0.5 · Prompt light and the finding for Mark · 60 min · ~110 lines

- Pin HB-111, HB-159, HB-179 and HB-180 first. Check all three §4.5 inward glow energies, inner mean and 4× bow fluences and the 150 km temperature. Distinguish the document's ε f_in E estimate from ship-frame incident flux K integrated over proper time. State frame and assumptions for each comparison. Keep the unavoidable glow separate from external fireball light and any failed escape's additional deposition.
- Light cannot be outrun. For A's extended nearby source and B's deeper shower, check light travel times and bound the fluence through the wall in the first milliseconds after stopping. Include earlier emission, finite source size, prompt versus delayed radiation and attenuation. Compare staying, the ideal preset and motion allowed by M0.4. State observer frame and geometry. Test causality and dilution limits. Compare with §4.5's Design exposure thresholds and OQ-L11's 30% over 100 s. A total radiated fraction alone cannot fix the early pulse.
- Append a short **M0 finding** for Mark with plain-English conclusions first, compact preset tables, labelled A/B limits, uncertainty, prompt exposure, pressure comparison and an explicit answer about the escape premise in §§4.5–4.6, AC10, basking and D-207/OQ-L3. Recommend what the kernel should show until M5 (labelled local range, total energy for global bands, caveats for crater-only channels). Preserve all rulings. Finish verification rows with methods, sources, commands, actual results and mutation records. Run G1–G5.

## Acceptance gates

Run at the repo root. The commands below the table are part of their named gates.

| Gate | Command | Required evidence |
|---|---|---|
| G1 | `python3 -I tools/landing_m0_ref.py --check` | Exit 0, final line `N passed, 0 failed`, N ≥ number of check rows and positive. Any failed check or empty suite exits non-zero. Print both pressure cases. |
| G2 | `bash` block below, then rerun G1 | Per family change one input constant, see its named failure and non-zero status, restore and pass. Log each mutation, name and red/green result. Also prove empty-suite failure. |
| G3 | `make python-guard` | Base 25 allowlisted. Expect `python-guard: ok (26 allowlisted, 0 awaiting AILANG port)`. |
| G4 | `git grep -ohE "HB-[0-9]+" \| sort -t- -k2 -n \| tail -3` before and after, plus ID audit below | Record both scans, maximum and per-ID absence elsewhere. |
| G5 | `git diff --stat` plus `git diff --stat 1b8a4012` and `git status --short --untracked-files=all` | Only the five permitted paths above, including untracked files. Inspect additions with `git diff 1b8a4012 -- design_docs/planned/r3/loop-landing-contact.md tools/python-allowlist.txt` for append-only evidence and the single role line. |

**G2.** Use single-line numeric inputs with the names below. Give each target check a stable label, e.g. `FAIL entry.energy`. Feed a mutated copy on stdin, so the file stays pristine. Keep the doc path relative to the repo root. Extend the pairs for any further families. Put the marker `# run checks` immediately before iterating the collected checks. A crash or no-op fails the drill.

```bash
bash <<'SH'
set -eu
file=tools/landing_m0_ref.py
drill() {
  if log=$(awk -v key="$1" '
      {print}
      $1==key && $2=="=" {print key " *= 1.1"}
      key=="EMPTY" && /# run checks$/ {sub(/#.*/, "checks.clear()"); print}
    ' "$file" | python3 -I - --check 2>&1); then return 1; fi
  printf '%s\n' "$log" | grep -F "FAIL $2"
  python3 -I "$file" --check
}
drill C_LIGHT entry.energy
drill GRAVITY air.column
drill P_REF_BAR float.height
drill SWEEP_FACTOR shell.transition
drill SKIN_COUNT shock.length
drill SHEET_FACTOR sheet.ratio
drill PROTON_GEV reflection.energy
drill PROFILE_SCALE shower.ground
drill LATERAL_SCALE shower.width
drill INTERACTION_DEPTH regime.length
drill EXIT_U escape.mass
drill BASK_RATE escape.years
drill EPSILON glow.mean
drill RADIATED_SHARE prompt.fluence
drill EMPTY empty-suite
SH
```

**G4.** V2 saw HB-149 in the design repo. At `1b8a4012` the local design reaches HB-182. The raw top three are all HB-99999. V2 and the lore tests identify HB-404, HB-999 and HB-99999 as unresolved-ID controls. Keep them unresolved. Record the physics maximum separately. To clear even the literal grep maximum, allocate above the pre-edit raw maximum. Avoid spelling proposed IDs in either plan file. Before writing, check each candidate with `git grep -nw -e "$id"` (expect status 1). Afterward run the following in addition to the raw scan. Only the new finding and oracle may use these IDs. G1 checks the oracle even while untracked.

```bash
git grep -ohE "HB-[0-9]+" | grep -Ev '^HB-(404|999|99999)$' | sort -t- -k2 -n | tail -3
bash <<'SH'
set -eu
doc=design_docs/planned/r3/loop-landing-contact.md
ids=$(sed -n '/^### M0 check values/,$p' "$doc" | awk '/^\| HB-[0-9]+ \|/ {print $2}')
test -n "$ids"
top=$(git grep -ohE 'HB-[0-9]+' 1b8a4012 | sort -t- -k2 -n | tail -1)
for id in $ids; do
  test "${id#HB-}" -gt "${top#HB-}"
  git grep -nw -e "$id" 1b8a4012 -- && exit 1 || test "$?" = 1
  git grep -nw -e "$id" -- . ":(exclude)$doc" ':(exclude)tools/landing_m0_ref.py' && exit 1 || test "$?" = 1
done
SH
```

## Risks to report

| Risk | Response |
|---|---|
| Inaccessible text, sparse high-altitude tables or incompatible shower data | Record provenance and bounded sensitivity. Retain one-sided limits and label assumptions. |
| A thin ionised sheet, an isolated shower and an impact crater describe different environments | Show the scales and the unresolved interval. Avoid a precise split or crater claim without evidence. |
| A cleared wake, drive limits or emission time changes the exposure | Show conditional results and the threshold that changes each conclusion. Preserve the separation between deceleration, light and the price of leaving. |
| A green count hides dropped rows or an untracked oracle | Cross-check the printed row set, empty run, named mutants, status and diff before reporting. |
