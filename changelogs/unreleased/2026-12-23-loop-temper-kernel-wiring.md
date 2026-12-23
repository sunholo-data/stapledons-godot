# Loop lab: who calls out and who falls silent follows from each world's mind

R3-LOOP-TEMPER-KERNEL-WIRING (LL-20 AM3, D-68, D-220, D-221, D-224;
`design_docs/planned/r3/loop-temper-kernel-wiring.md`).

### Changed

- A beacon is heard only from a world whose drawn temperament builds one, from the year it is built.
  Before, one technological world in ten beaconed by a coin flip, all its life. A world that hushes now
  drops to its faint residual leakage, in the light that left after it hushed.
- Each universe has a hidden darkness that makes every mind in it more or less wary. Neither it nor a
  world's reasons ever reach the View. A miss at a known world reads the same whether the world is empty
  or has gone quiet.
- A world's society and its radio now share one mind: `society.ail`'s second copy of the draw is gone.
- Rules changed: `loop-kernel-0.4.0`, with a third fingerprint probe (seed 9 hears a beacon and confirms
  it). Runs recorded on older kernels are refused (D-224); their transcripts still read.

### Added

- Checks TW-1 to TW-15, a wider D-68 firewall rule R16 with three new controls, and
  `make loop-temper-test`. That target and `loop-mind-test` now run in `ci-loop`.

### Fixed

- `make loop-rules-refusal` passes again: its recorded voices run still carried a 0.2.0 header, so the
  corpus check refused it.
