# Carcassonne Score App — Project Context

## What this is

Offline-first Flutter app for scoring **Carcassonne** (base game + farmers) during play.
Three modes: manual scoring, local multiplayer sync, photo-based end-game scoring.

## Tech stack

- **Flutter** — single codebase (mobile + web)
- **Riverpod** — state management (`flutter_riverpod ^2.5.1`)
- **Drift + SQLite** — local persistence for manual events (`drift ^2.19.1`, `drift_flutter ^0.2.0`)
- **collection** — for sorted rankings

## Directory layout (`lib/`)

```
main.dart                         — entry point
app.dart                          — root widget
core/rules/
  scoring_models.dart             — FeatureScoreEvent, EndgameInput, ScoreComputation etc.
  scoring_engine.dart             — deterministic scoring (road/city/monastery + farm regions)
  rules_profile.dart              — RulesProfile.modernStandardBaseFarmers
  test_vectors.dart               — golden test vectors
core/performance/
  performance_metrics.dart        — latency measurement models
features/home/presentation/
  app_home_page.dart              — BottomNavigationBar: Manual | Multiplayer | Photo
features/manual_scoring/
  data/local_database.dart        — Drift DB (ManualScoringDatabase)
  data/manual_scoring_repository.dart  — DriftManualScoringRepository
  application/manual_scoring_controller.dart  — AsyncNotifier, ManualScoringState
  presentation/manual_scoring_page.dart
  presentation/endgame_wizard_page.dart
features/multiplayer/
  domain/sync_event.dart          — MultiplayerSyncEvent, MultiplayerEventType
  domain/event_log.dart           — ConflictSafeEventLog (Lamport clock + dedup + undo tombstone)
  data/data_channel.dart          — DataChannel abstraction (in-memory impl for MVP)
  data/qr_bootstrap.dart          — QR bootstrap token codec (stub)
  application/multiplayer_session_controller.dart
  presentation/multiplayer_page.dart
features/photo_scoring/
  domain/photo_pipeline_models.dart
  data/photo_pipeline_stages.dart — mock stage impls (capture / preprocess / infer)
  application/photo_scoring_controller.dart
  presentation/photo_scoring_page.dart
  tools/photo_pipeline_profiler.dart
```

## Scoring rules (deterministic)

| Feature | During game | End game |
|---|---|---|
| Road | tileCount | tileCount |
| City | tileCount×2 + shieldCount×2 | tileCount + shieldCount |
| Monastery (complete) | 9 | monasteryTilesCovered (clamped 1–9) |
| Farm | — | completedCitiesCount×3 (majority/tie split) |

## Architecture invariants

- **Scoring engine is pure** — no I/O, no side effects, fully testable.
- **Multiplayer** uses `ConflictSafeEventLog` (Lamport clock, idempotent merge, undo-by-tombstone). Do NOT break event ordering or dedup semantics.
- **Photo pipeline** is interface-first; all stages are mocks. Keep real implementations behind the same interfaces.
- **Default players**: 2 (IDs 1..N, max 6).

## What is mocked / not production-ready

1. Multiplayer transport — in-memory; needs real WebRTC `DataChannel`.
2. QR bootstrap — codec stub; needs real scan/generate UX.
3. Photo capture — mock; needs real camera plugin.
4. Photo preprocessing — mock; needs real OpenCV (perspective + grid).
5. Photo inference — mock; needs real LiteRT/TFLite model + platform delegates.

## Performance targets (`docs/performance_tuning.md`)

- Manual score action: `< 50ms` UI feedback
- Photo scoring modern phone: `< 2s` e2e
- Photo scoring mid-range: `< 5s` e2e

## Commands (run from `app/`)

```
flutter pub get
flutter analyze
flutter test
flutter run
```

## Key next steps (from README)

1. WebRTC DataChannel for multiplayer
2. Real QR scan/generate
3. Real camera capture in photo pipeline
4. OpenCV preprocessing
5. LiteRT/TFLite inference
6. On-device benchmarking
7. Rules expansion (editions/house rules) without breaking deterministic core
