# M4 — Offline Progression and Robust Persistence (Implemented)

## Scope delivered
- Save schema version 3 with `last_saved_unix_time`.
- Timestamp-based offline progression on load and resume, applied once.
- Configurable cap in `data/economy.json` (`offline_progression.cap_seconds`, default 28800s = 8h).
- Deterministic bounded offline simulation: 1.0s coarse steps plus 0.1s remainder via fixed-step advance.
- Offline return summary: raw elapsed, applied seconds, cap/capped, clock-backwards flag, resource changes and population before/after/gained.
- Clock edge cases: negative elapsed applies nothing and resets timestamp; zero and non-finite elapsed safe.
- Pause/close saving; resume applies offline progress from last save; active frame delta clamped to 0.5s to prevent double-counting.
- Save backup/recovery: temp file replace, validated rotation to `.bak`, recover `.bak` when main missing/invalid, preserve good backup when main is corrupt.
- Welcome-back UI panel for offline progress >=1s or clock rollback with Continue dismiss.
- Startup checks for `.bak` when main save is missing; save failures exposed via `GameSession.last_save_failed` and a persistent UI warning.
- Migration: v1 and v2 saves remain loadable; no timestamp means no bogus offline; next save writes v3 with timestamp.
- `TimeService` abstraction for Unix time; tests inject explicit timestamps.

## Data changes (`data/economy.json`, version 4)
```json
"offline_progression": {
  "cap_seconds": 28800.0
}
```

## Domain and persistence changes
- `GameState.last_saved_unix_time` (default -1 for new/untimestamped states).
- `EconomySimulator.apply_offline_progress(data, state, elapsed)` returns summary and applies capped progress.
- `GameSession.save_to_file/load_from_file` accept optional `now_unix`; `GameSession.apply_offline_progress(now_unix)` for resume; `last_offline_summary` exposed.
- `SaveManager` schema v3, v1/v2 migration, timestamp validation, `.bak` rotation/recovery and `_read_state` helper.
- `TimeService.now_unix()` wraps system time.
- UI adds offline summary panel, resume handler and delta clamp.

## Verification
- `godot --headless --path . -s res://tests/run_tests.gd` → 45 tests, 0 failures (offline/persistence tests plus UI startup backup recovery and save-failure warning tests).
- `godot --headless --path . --quit-after 2` → exits 0.
- Headless UI check with a 60s-old save: `Welcome back`, `offline progress applied`, resource summary and `Continue` button found; dismiss works.
- Performance: applying 8h offline in headless took ~160ms.

## Known limitations
- 1.0s offline step may differ slightly from active 0.1s simulation at second-boundary events.
- No storage limits/production chains (M5), governance (M6), research, ecology or multiple communities yet.
- Android export remains unverified end-to-end.
