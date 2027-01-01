# M13 — Content, Polish and Release Preparation

## Scope delivered
- SettingsStore (`user://settings.cfg`) with persisted UI scale (1.0/1.25), sound feedback toggle, haptics toggle and getting-started checklist toggle.
- Settings view/tab with:
  - Text size switch (applies Window content scale factor when in scene tree).
  - Sound effects toggle with generated WAV feedback chime on successful actions.
  - Haptics toggle (mobile vibration guarded).
  - Getting started checklist visibility toggle.
  - Privacy statement: local saves/settings only; no accounts, analytics, ads or network.
- Onboarding checklist in Settlement: build Forestry/Quarry, build Workshop, build Learning centre + research, build Assembly hall, complete Federation council project; auto-checks from state and shows completion title.
- Release/privacy/balance docs (`docs/RELEASE.md`, `docs/BALANCING.md` M13 review, updated DEVELOPMENT/README/NEXT_STEPS/DECISIONS).
- Automated tests for SettingsStore round trip/persistence, tutorial progress and settings UI toggles.

## Verification
- `godot --headless --path . -s res://tests/run_tests.gd` → 109 tests, 0 failures (including shared settlement scroll, failed-settings warning and vibrate-permission checks).
- `godot --headless --path . --quit-after 2` → main scene loads and exits 0.
- Settings/tutorial test verifies toggles persist and checklist steps check/complete.

## Release follow-up (after M13 code PR)
- Art generated via local ComfyUI (Flux2 Klein) into `assets/ui/`: game icon, portrait splash, settlement banner and launcher icon derivatives; integrated into project config/UI.
- GitHub Actions test and Android release workflows copied/adapted from playtycoon, with release keystore secrets configured; local signed release APK build verified; first release published via tag.
- Remaining real-device testing/store submission review is tracked in `docs/RELEASE.md`.
