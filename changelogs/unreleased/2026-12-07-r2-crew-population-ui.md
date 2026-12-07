### Added

- Cohort society panel in the Crew Console (R2-CREW-POP, `ui/crew_population_panel.gd` wired into `ui/crew_console.gd`): population and generational/department breakdown, 4-band mood and trust stacked bars showing calm vs polarized splits, qualitative unrest bands (D-73 OQ5), featured `cohort_voice` attribution, and confirmed two-press captain `birth_policy` selector (`encourage`, `hold`, `restrict`) with resource-draw context (`tests/test_crew_population_ui.gd`).
- AI.10b Medic 8-emotion portrait-swap and voice timeline workbench (`tests/test_medic_emotion_timeline.gd`, `tools/society_ai_preview_capture.gd`, `mk/ai.mk`): deterministic keyless verification of all 8 canonical emotions, marker parsing, stub voice segments, timed portrait crossfades, and frame-break filtering.
