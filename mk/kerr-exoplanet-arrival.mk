# Wave 10 Slice 3 (W10-2): Spinning 10 M_sun Kerr Black Hole Emergence Backdrop &
# Procedural Photometric Exoplanet Globes Outside Bridge Bow & in Live TelescopeView.
.PHONY: kerr-exoplanet-arrival-test
kerr-exoplanet-arrival-test: import ## Wave 10 W10-2: Kerr emergence/dormant-BH 3D backdrop, procedural exoplanet regimes (~30 deg off bow) & live TelescopeView planet/exoplanet resolution
	@mkdir -p $(SCRATCH)
	@$(SCRIPT_GATE) kerr-exoplanet-arrival-test $(SCRATCH)/kerr-exoplanet-arrival-test.log 600 '^kerr-exoplanet-arrival: [1-9][0-9]* passed, 0 failures$$' -- $(GODOT_SIM) --headless --path . --script tests/test_kerr_exoplanet_arrival.gd
test: kerr-exoplanet-arrival-test
