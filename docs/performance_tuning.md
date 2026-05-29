# Performance Tuning Targets

This repository now includes a lightweight profiling utility for the photo scoring pipeline:

- `photo.capture`
- `photo.preprocess`
- `photo.inference`
- `photo.e2e`

Use `runPhotoPipelineProfile()` from `lib/features/photo_scoring/tools/photo_pipeline_profiler.dart` to sample stage latencies across multiple iterations.

## MVP Latency Targets

- Manual score adjustment action: **< 50ms UI feedback**
- Photo scoring on modern phones: **< 2s e2e**
- Photo scoring on mid-range devices: **< 5s e2e**

## Optimization Knobs

1. **Camera Resolution**
   - Lower capture resolution to reduce preprocessing and inference cost.
   - Trade-off: lower detail can reduce detection confidence.

2. **Preprocessing Steps**
   - Disable expensive OpenCV operations (or use lower precision) in battery-aware mode.
   - Keep board-boundary and perspective correction enabled first; profile each additional step.

3. **Model Variant**
   - Use a smaller LiteRT model for low-end hardware, larger model for high-end devices.
   - Track confidence deltas versus latency before promoting a model.

4. **Inference Runtime Settings**
   - Tune thread count and delegates (CPU/GPU/NNAPI where available).
   - Keep runtime config explicit per platform profile.

5. **Correction UI Thresholds**
   - Raise "auto-accept confidence" threshold when model quality is unstable.
   - Surface low-confidence detections for quick manual correction to maintain UX.

## Practical Profiling Workflow

1. Profile baseline with `runPhotoPipelineProfile(iterations: N, ...)`.
2. Change one knob at a time.
3. Re-profile and compare `photo.inference` and `photo.e2e`.
4. Keep an optimization changelog with per-device numbers.
