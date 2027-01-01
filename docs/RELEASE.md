# Release Preparation — LA COMUNA

## Privacy summary
- LA COMUNA is single-player and offline-first.
- No accounts, backend, analytics, advertising or tracking SDKs.
- No network permission required (`export_presets.cfg` sets `permissions/internet=false`).
- Saves and settings are stored locally on the device (`user://savegame.json`, `user://settings.cfg`); backup is `savegame.json.bak`.
- No personal data is collected or shared. Users can delete local app data to reset the game.

## Store listing draft
- **Title:** LA COMUNA
- **Short description:** Build a cooperative community together — share work, make democratic decisions and care for people and ecosystems.
- **Full description:** An Android-first incremental game about building a cooperative society. Start with a small settlement, organize production, assign workers, build public services, research shared knowledge, make collective decisions, cooperate with neighbouring communities and keep ecological limits in mind. Progress continues offline with an explicit cap and a return summary. Single-player, local saves, no ads, no accounts.
- **Category:** Games / Simulation (or Strategy)
- **Content notes:** No violence, gambling, user-generated content, ads, or in-app purchases.
- **Contact/author:** Oriol Piera (repo owner).

## Permissions and technical checklist
- Android package: `com.oriolpiera.lacomuna` (portrait, arm64-v8a).
- Internet permission: disabled.
- Local persistence: versioned save schema v9 with validation, `.bak` backup recovery, offline progression cap 8h and safe pause/resume saving.
- Accessibility/options: Settings tab with UI text scale, sound/haptics toggles, getting-started checklist toggle; large touch targets; colour paired with labels.
- Lifecycle: save on pause/close; resume applies offline progress once; active frame delta clamped.
- Known limitations to state honestly: placeholder/ComfyUI-generated art unless replaced, no final audio pass beyond feedback chime, simplified partner communities, Android export/device verification pending CI/templates/hardware.

## Release checklist
- [x] Automated headless tests pass (109 tests at M13 polish completion).
- [x] Save robustness tests (invalid/corrupt/older saves, backup recovery, migration).
- [x] Privacy/no-network review documented.
- [x] Art pass via ComfyUI integrated and documented/licenced.
- [x] GitHub Actions tests + Android release workflow copied/adapted from playtycoon; tests workflow green.
- [x] Local signed Android release APK built/verified.
- [x] First tagged release published with build artefacts/notes: `v0.1.0` — APK `tycoop-v0.1.0-b1-4f99470.apk` attached; Tests and Android Release workflows green.
- [ ] Android build verified on a real device.

First release: https://github.com/oriolpiera/tycoop/releases/tag/v0.1.0

## Licensing and art provenance
- Code and documentation: project repository licence to be confirmed by owner.
- Art assets in `assets/ui/` (`icon.png`, `splash.png`, `settlement_banner.png` and derived launcher icon sizes) were generated locally with ComfyUI (Flux 2 Klein 4B GGUF + Qwen3 text encoder + Flux2 VAE) from original prompts describing the cooperative settlement; no third-party copyrighted characters or game-specific art are imitated.
- Generated images are project-original outputs for LA COMUNA; keep this provenance note with any redistribution.
