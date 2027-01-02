<p align="center">
  <img src="assets/ui/icon.png" alt="LA COMUNA icon" width="140">
</p>

<h1 align="center">LA COMUNA</h1>

<p align="center">
  <b>Build a cooperative society together.</b><br>
  An Android-first incremental/idle game about shared production, public services,<br>
  democratic decisions, knowledge, ecology and federation between communities.
</p>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-AGPL--3.0-2EA44F?style=for-the-badge" alt="License: AGPL-3.0"></a>
  <a href="https://godotengine.org"><img src="https://img.shields.io/badge/Godot-4.8-478CBF?style=for-the-badge&logo=godotengine&logoColor=white" alt="Godot 4.8"></a>
  <a href="https://github.com/oriolpiera/tycoop/releases/latest"><img src="https://img.shields.io/badge/Download-Latest_Release-2EA44F?style=for-the-badge&logo=github&logoColor=white" alt="Download Latest Release"></a>
  <a href="https://github.com/oriolpiera/tycoop/actions/workflows/tests.yml"><img src="https://github.com/oriolpiera/tycoop/actions/workflows/tests.yml/badge.svg?branch=main" alt="Tests"></a>
</p>

<p align="center">
  <img src="assets/ui/settlement_banner.png" alt="LA COMUNA cooperative settlement banner" width="820">
</p>

---

**LA COMUNA** is a warm, offline-first incremental game where progress is measured by how well a community meets people's needs — not just by how many resources pile up. Start with a small settlement, build shared production, staff public services, organize democratically, research new capabilities, care for ecosystems and cooperate with neighbouring communities.

- **Shared economy:** food, wood, stone, energy, tools, construction materials and knowledge; data-driven production chains, storage caps and visible bottlenecks.
- **People first:** population, housing, worker assignment, food demand, growth, food security, wellbeing and quality-of-life dimensions.
- **Collective decisions:** Assembly hall, policies, proposals, triggered events, participation/coordination indicators and composable organizational approaches.
- **Research & knowledge:** Learning centres, libraries, 5 research categories and 9 technologies with prerequisites, modifiers and building unlocks.
- **Public services:** healthcare, education, culture and shared mobility with staffed coverage.
- **Automation & time:** automated workshops, work-time allocation choices, time autonomy and care/culture options.
- **Ecology:** persistent forest, soil, air and biodiversity metrics with regeneration, depletion, recycling, solar and sustainable trade-offs.
- **Federation:** three specialized member communities with independent stocks, explicit transfers, governance and shared projects.
- **Offline & robust:** timestamp-based offline progress with an 8h cap and summary, versioned saves, backup recovery and safe pause/resume.
- **Isometric settlement world (new default view):** pan/zoom 9×9 map with all 17 buildings illustrated (ComfyUI isometric sprites), animated residents, one-plot minimum spacing between buildings, a bottom-right hammer button opening a Construction screen (categories on the left, illustrated building cards on the right, greyed when locked/built/unaffordable), transparent top-left icon resource HUD (own amount, bar, `max`) with People + 7 resources, a top-right menu button opening the Sections list (Settlement, Community, Assembly, Research, Federation, Settings), upgradable buildings marked with gold up-arrow badges on the map and Construction cards, prev/next building cycling buttons, contextual building actions (upgrade, harvest, workers) and purchasable land expansion. Works in portrait and landscape rotation. Communal quick actions (**Share meal**, **Assign idle workers**) and the detailed management cards live in the Community tab.
- **Active settlement loop:** timed construction/upgrade with countdown rings on the map, and staffed buildings fill up to 2 harvest baskets (progress ring + golden bubble) — tap a marker to collect bonus resources; idle production still continues automatically.
- **Guided start & clear loop:** resource HUD (stocks, caps, net rates), an 8-goal guided path with claimable rewards, and focused Settlement / Community / Assembly / Research / Federation tabs.
- **Accessible:** mobile-scale text and touch targets (body text ~40 px, primary buttons ≥100 px tall), touch-drag scrolling in all scrollable tabs and horizontal strips, scalable text (1.0x/1.25x), sound/haptics toggles, onboarding checklist, local-only privacy (no accounts, ads, analytics or network permission).
- **Replayable:** Settings → New settlement gives a confirmed in-app reset (erases save, backup and temp file; keeps settings) so you can restart without reinstalling or clearing Android app data.

---

## Play

### Android

Grab the signed APK from the **[Latest Release](https://github.com/oriolpiera/tycoop/releases/latest)** and install it on an Android device (arm64). Releases are built by GitHub Actions on every `v*` tag.

First release: **[v0.1.0](https://github.com/oriolpiera/tycoop/releases/tag/v0.1.0)** — `tycoop-v0.1.0-b1-4f99470.apk`.

### Obtainium (automatic updates)

[Obtainium](https://obtainium.imranr.dev/) is an open-source Android app that tracks GitHub Releases and installs updates for you, so you do not have to download every APK by hand.

<p align="center">
  <a href="https://apps.obtainium.imranr.dev/redirect?r=obtainium://app/%7B%22id%22%3A%22com.oriolpiera.lacomuna%22%2C%22url%22%3A%22https%3A%2F%2Fgithub.com%2Foriolpiera%2Ftycoop%22%2C%22author%22%3A%22oriolpiera%22%2C%22name%22%3A%22LA%20COMUNA%22%7D"><img src="assets/badges/get-it-on-obtainium.png" alt="Get it on Obtainium" width="161"></a>
</p>

- **One-time setup:** tap the badge above (it opens Obtainium's Add App dialog), or open Obtainium and add the repo URL `https://github.com/oriolpiera/tycoop` under **Add App**.
- **Package ID:** `com.oriolpiera.lacomuna`.
- **Automatic updates:** Obtainium checks the GitHub Releases for new `v*` tags, notifies you, and installs the new APK over the existing app.
- **Saves stay intact:** every release is signed with the same key and ships a higher `version/code`, just like a store update.
- **Download size:** Obtainium still downloads the full APK asset from each release (it automates the check, download and install; it does not patch parts of the APK).
- If Obtainium is not installed yet, the badge redirect page offers a way to get it.

### From source (desktop)

Requires **[Godot 4.8](https://godotengine.org)** (GL Compatibility renderer).

```bash
godot --path .            # open the settlement screen
godot --path . --editor   # open in the Godot editor
```

`~/.local/bin/godot` is the expected binary path on the development machine.

---

## The game

### Settlement

Manage stocks and rates for **food, wood, stone, energy, tools, construction materials and knowledge**; build and upgrade facilities; watch storage caps and bottleneck reasons; assign workers; and track wellbeing, public services, ecology and life dimensions in one scrollable portrait screen.

### Production chains

| Building | Role |
|---|---|
| Community garden | Produces food (1 worker/level) |
| Forestry | Produces wood (1 worker/level) |
| Quarry | Produces stone (1 worker/level) |
| Community energy | Produces clean energy (1 worker/level) |
| Workshop | Consumes wood + stone + energy → tools + construction materials |
| Housing | Increases housing capacity |
| Storehouse | Expands storage capacity for every resource |
| Learning centre | Produces knowledge and education coverage |
| Community library | Unlocked by Public education; faster knowledge + wider education coverage |
| Greenhouse | Unlocked by Season extension; turns a little energy into more food |
| Automated workshop | Unlocked by Automation; runs with **0 workers** using energy |
| Repair and recycling centre | Unlocked by Circular repair; restores air, soil and biodiversity while staffed |
| Solar array | Unlocked by Renewable grid; clean energy producer with small ecological gains |
| Community clinic | Healthcare coverage |
| Community centre | Culture coverage |
| Community transport | Shared mobility coverage |
| Assembly hall | Unlocks policies, approaches, proposals and events; raises participation/coordination |

### Milestones delivered (M0–M13)

| Milestone | Delivered |
|---|---|
| **M0** | Godot 4.8 project baseline, headless test harness, dev docs |
| **M1** | First playable economic loop: resources, buildings, build/upgrade, save/load |
| **M2** | Population, housing, workforce assignment, food demand, growth, fixed-step simulation |
| **M3** | Derived wellbeing, food security, housing access, warnings and recoverable shortages |
| **M4** | Offline progression with cap/summary, clock rollback handling, `.bak` backup recovery |
| **M5** | Workshop production chain, inputs/outputs, storage limits, Storehouse, bottleneck statuses |
| **M6** | Assembly hall, policies, proposals, triggered events, participation/coordination |
| **M7** | Four composable organizational approaches with non-dominant trade-offs and overhead |
| **M8** | Knowledge, research categories/technologies, building unlocks, Research view |
| **M9** | Public services (healthcare, education, culture, shared mobility) and quality-of-life dimensions |
| **M10** | Advanced machinery, Automation, automated workshop, work-time allocation, time autonomy |
| **M11** | Persistent ecology (forest/soil/air/biodiversity), recycling, solar, circular research |
| **M12** | Multiple communities, explicit transfers, federation governance and shared projects |
| **M13** | Onboarding checklist, Settings/accessibility, release/privacy docs, ComfyUI art, CI, first release |

### Quality-of-life & governance systems

- **Wellbeing:** derived score/level from food security and housing access + explanations and actionable warnings.
- **Quality-of-life dimensions:** food, housing, healthcare, education, culture, shared mobility and time autonomy.
- **Policies:** work organization, food sharing, work-time allocation.
- **Approaches:** democratic planning, worker cooperatives, self-management/federation, representative institutions — each with explicit benefits and costs; 5% coordination overhead per extra approach.
- **Research (5 categories, 9 technologies):** Food systems, Education and knowledge, Organization and coordination, Automation and work, Ecology and circularity.
- **Federation:** Riverside growers (food), Forest cooperative (wood), Quarry commune (stone); explicit transfers and shared projects: Federation council, Inter-community tool library, Shared seed bank.

---

## Development

### Tests

```bash
# full headless suite (153 tests at current main)
godot --headless --path . -s res://tests/run_tests.gd

# main scene smoke test
godot --headless --path . --quit-after 2
```

CI runs the same tests and smoke check on push and pull request via `.github/workflows/tests.yml`.

### Building an Android release

Full runbook: [`docs/RELEASE.md`](docs/RELEASE.md). Short version:

```bash
# local: needs Godot 4.8 export templates + Android SDK (platforms;android-36, build-tools;36.1.0) + JDK 17+
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$HOME/.android-keys/tycoop-release.jks"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER="tycoop"
tools/build_android_release.sh --bump --version-name 0.2.0   # prompts password, verifies signature

# CI release: push a version tag (bump version/name + version/code in export_presets.cfg first)
git tag v0.2.0 && git push origin v0.2.0
```

`.github/workflows/android-release.yml` builds the signed APK, uploads it as an artifact and attaches it to the GitHub Release. CI secrets: `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`.

Releases are Obtainium-compatible automatically: each `v*` tag publishes one APK asset on GitHub Releases with the same package, same signing key and an increasing `version/code`, so Obtainium can offer in-place updates. No extra workflow step is needed.

### Project layout

```text
scenes/settlement/        main settlement screen scene
scripts/app/              GameSession: player actions, research/federation/project commands
scripts/domain/economy/   definitions, state, simulator, persistent planning/stocks
scripts/domain/governance/ policies, approaches, proposals, events, indicators
scripts/domain/research/  data-driven research tree + modifiers
scripts/domain/services/  public service coverage + reporting
scripts/domain/ecology/   ecological metrics, regeneration and impacts
scripts/domain/federation/ member communities, transfers report + project modifiers
scripts/infrastructure/   save manager, time service, local settings store
scripts/ui/               settlement/assembly/research/federation/settings UI
data/                     economy, governance, research, services, ecology, federation JSON
assets/ui/                ComfyUI-generated icon, splash, banner, launcher derivatives
assets/badges/            Obtainium badge
tests/                    headless test suite + UI/domain tests
tools/                    build_android_release.sh
docs/                     design, milestone plans, decisions, release/privacy docs
.github/workflows/        tests.yml, android-release.yml
```

### Docs

- [`docs/DEVELOPMENT.md`](docs/DEVELOPMENT.md) — environment, run/test/export commands, rules.
- [`docs/PLAN_M0_M1.md`](docs/PLAN_M0_M1.md) … [`docs/PLAN_M13.md`](docs/PLAN_M13.md) — milestone plans and verification.
- [`docs/RELEASE.md`](docs/RELEASE.md) — privacy, store listing draft, release checklist, art provenance.
- [`docs/DECISIONS.md`](docs/DECISIONS.md) — architecture and design decisions.
- [`docs/ART_DIRECTION.md`](docs/ART_DIRECTION.md), [`docs/RELEASE.md`](docs/RELEASE.md) — ComfyUI art provenance and visual direction.

---

## Privacy

- Single-player, offline-first. **No accounts, backend, analytics, ads or network permission.**
- Saves (`user://savegame.json`), backup (`savegame.json.bak`) and settings (`user://settings.cfg`) stay on your device.
- Save schema is versioned (v13) with validation, migration for old saves and safe backup recovery.

---

## Art & licence

- Code and documentation: **AGPL-3.0** (see [`LICENSE`](LICENSE)).
- Art assets in `assets/ui/` are original images generated locally with **ComfyUI** (Flux 2 Klein 4B GGUF + Qwen3 text encoder + Flux2 VAE) from prompts describing the cooperative settlement; see [`assets/ui/README.md`](assets/ui/README.md) for table/prompts/seeds. No third-party copyrighted characters or game-specific art are imitated.

---

## Contributing

Issues and pull requests are welcome.

- Found a bug or have an idea? Open an [issue](https://github.com/oriolpiera/tycoop/issues).
- Before opening a PR, run `godot --headless --path . -s res://tests/run_tests.gd` and keep all tests green.
- Update `NEXT_STEPS.md` and `docs/DECISIONS.md` when changing behaviour or making architecture decisions.
