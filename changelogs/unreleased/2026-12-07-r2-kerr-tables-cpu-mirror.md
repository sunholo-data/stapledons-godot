### Added

- Boundary-fixed equatorial Kerr lens table format and AILANG generator/evaluator (R2-KERR K1.2, `tools/kerr_table/kerr_table.ail`): split hi+lo Float32 critical-edge boundary encoding and hybrid boundary-adapted coordinate with 4-point Cubic Lagrange interpolation on regularised deflection/twist channels over `sunholo/relativity` 0.14.0.
- Float64 CPU mirror of `sunholo/relativity` Kerr modules and K1.2 table evaluator (`physics/kerr.gd`, R2-KERR K1.3) with headless physics test suite (`tests/test_kerr_physics.gd`, `mk/kerr.mk`) and preview capture generator (`tools/kerr_preview_capture.gd`).
