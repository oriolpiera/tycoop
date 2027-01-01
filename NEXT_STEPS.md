# NEXT_STEPS — LA COMUNA

## Project status
- Overall status: Milestones M0–M13 delivered; first release `v0.1.0` published; GitHub Actions tests and signed Android release green; 109 tests passing.
- Last completed milestone: M13 — Content, polish and release preparation + release follow-up (ComfyUI art, CI/release workflows, first release).
- Current implementation status: Runnable Godot 4.8 with Settlement, Assembly, Research, Federation and Settings views, full milestone systems, onboarding checklist, accessibility/feedback settings, ComfyUI art assets integrated, 109 passing tests.
- Remaining: real-device Android testing/store review (see `docs/RELEASE.md`).

## M13 code delivery
- SettingsStore (`user://settings.cfg`): ui_scale (1.0/1.25), sound_enabled, haptics_enabled, tutorial_enabled; persists locally.
- Settings tab: text size toggle (Window content_scale_factor), sound feedback toggle, haptics toggle, getting started checklist toggle, privacy note.
- Onboarding checklist panel in Settlement auto-checks five steps from game state; completion title when all done; can be hidden via Settings.
- Generated WAV feedback chime on successful actions; mobile haptics guarded.
- Release/privacy/balance docs: docs/RELEASE.md, docs/BALANCING.md M13 review, docs/PLAN_M13.md.

## Tests performed
- `godot --headless --path . -s res://tests/run_tests.gd` → 108 tests, 0 failures (2 new M13 tests + all M1–M12 tests).
- `godot --headless --path . --quit-after 2` → main scene loads and exits 0.

## Remaining release tasks
1. Generate/finish art via ComfyUI and integrate assets (icon, splash, backgrounds/illustrations) with provenance/licence notes.
2. Copy/adapt GitHub Actions from playtycoon for automated tests and Android release build.
3. Publish first release/tag and verify artifacts.
4. Verify Android build on real hardware/lifecycle and complete store/privacy listing review.

## Update rule
After every delivery, update this file with milestone/status, tests, limitations and next task.
