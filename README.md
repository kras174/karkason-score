# Carcassonne Points (MVP)

Offline-first Flutter app that helps score **Carcassonne (base game + farmers)** during play and at game end, with local multiplayer sync and a photo-scoring pipeline scaffold.

This README is written so another LLM (or engineer) can quickly understand what exists, what is mocked, and where to continue.

## Product Goal

- Track scores fast during the game (`+road`, `+city`, `+monastery`, `undo`).
- Compute final scoring (incomplete features + farmers).
- Support local multiplayer where players update a shared game event log.
- Support photo-based endgame scoring pipeline with correction UI.
- Keep everything local/offline-first and low-latency.

## Tech Stack

- Flutter (single codebase target: mobile/web)
- Riverpod (state management)
- Drift + SQLite (local persistence for manual events)
- Event-log sync model for multiplayer (conflict-safe merge strategy)
- Photo pipeline interfaces aligned to OpenCV + LiteRT/TFLite style stages

Current dependencies are defined in `app/pubspec.yaml`.

## Current Implementation Status

All planned MVP todos are implemented in code:

1. Rules profile + scoring vectors
2. Flutter bootstrap + architecture skeleton
3. Deterministic scoring engine + tests
4. Manual scoring UI + endgame wizard + undo
5. Local multiplayer module (with in-memory transport abstraction)
6. Photo scoring pipeline module (with mock stage implementations)
7. Performance profiling utilities + tuning doc

## Repository Structure

- `app/lib/main.dart`  
  Entry point.

- `app/lib/app.dart`  
  Root app widget.

- `app/lib/features/home/presentation/app_home_page.dart`  
  Main navigation (Manual / Multiplayer / Photo tabs).

- `app/lib/core/rules/`  
  Rules profile, models, deterministic scoring engine, test vectors.

- `app/lib/features/manual_scoring/`  
  Manual scoring flow:
  - Drift database + repository
  - Riverpod controller
  - Manual scoring screen
  - Endgame wizard

- `app/lib/features/multiplayer/`  
  Local sync flow:
  - Sync event model
  - Conflict-safe event log merge/tombstone behavior
  - DataChannel abstraction
  - QR bootstrap token codec
  - Session controller + UI

- `app/lib/features/photo_scoring/`  
  Photo flow:
  - Domain models for detections/results
  - Stage abstractions (capture, preprocess, infer)
  - Controller that runs pipeline and collects timings
  - Correction UI with confidence + editing/removal
  - Profiling helper

- `app/lib/core/performance/`  
  Shared latency measurement models/utilities.

- `app/docs/performance_tuning.md`  
  Latency targets and optimization knobs.

- `app/test/`  
  Unit/widget coverage for rules, manual scoring, multiplayer logic, photo pipeline profiling.

## Important Behavioral Notes

- **Rules scope:** base Carcassonne + farmers only.
- **Multiplayer transport:** currently abstraction-first with an in-memory transport implementation for MVP development and testing.
- **Photo pipeline stages:** currently mock implementations behind production-oriented interfaces.
- **Correction-first UX:** detected items can be edited/removed before trusting final results.

## How Scoring Works

- During game:
  - Roads score by tile count.
  - Cities score by tile count and shields.
  - Monasteries score by surrounding coverage.
- End game:
  - Incomplete features are scored with endgame rules.
  - Farmers score by completed cities touching a field with majority/tie behavior.

See:
- `app/lib/core/rules/scoring_engine.dart`
- `app/lib/core/rules/rules_profile.dart`
- `app/lib/core/rules/test_vectors.dart`

## Run and Validate

From `app/`:

- `flutter pub get`
- `flutter analyze`
- `flutter test`
- `flutter run`

Note: in this environment, `flutter` CLI was not installed, so runtime CLI validation could not be executed here.

## Next Steps to Reach Production

1. Replace in-memory multiplayer transport with real WebRTC DataChannel implementation.
2. Replace QR bootstrap stub/codec flow with real scan/generate UX.
3. Integrate real camera capture plugin in `photo_scoring` capture stage.
4. Integrate real OpenCV preprocessing (perspective correction + grid estimation).
5. Integrate real LiteRT/TFLite inference model and platform delegates.
6. Add on-device benchmarking across real devices (modern + mid-range).
7. Expand rules profiles (editions/house rules/expansions) without breaking deterministic core.

## Suggested Onboarding Path for Another LLM

If you are an incoming LLM agent:

1. Read `app/lib/features/home/presentation/app_home_page.dart` for top-level flows.
2. Read `app/lib/core/rules/scoring_engine.dart` and tests to understand scoring invariants.
3. Read `app/lib/features/multiplayer/domain/event_log.dart` to preserve sync semantics.
4. Read `app/lib/features/photo_scoring/application/photo_scoring_controller.dart` and pipeline stage interfaces.
5. Check `app/docs/performance_tuning.md` before touching camera/inference behavior.
6. Keep architecture abstraction-first; swap implementations behind existing interfaces.

