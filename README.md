# Gymmi — iPhone & Apple Watch Strength Tracker

Native SwiftUI strength-training app for iPhone (`iOS 17+`, adaptive two-pane layout via `GymmiDuoSplit`) and Apple Watch (`watchOS 10+`), **English-only (LTR)**.

## Repository Structure

```text
├── Gymmi/                        # Unified Xcode project
│   ├── Gymmi.xcodeproj
│   ├── Gymmi/                    # iPhone app (UI, Models, Services, Resources)
│   ├── GymmiWatch/               # Apple Watch app (HKWorkoutSession + CoreMotion + CoreML)
│   └── Shared/                   # Shared WatchConnectivity models
├── .github/workflows/
│   └── ios-build.yml             # macOS CI build (iOS/watchOS Simulator + unsigned IPA artifact)
└── exercise-assets/              # HLS demo videos (streamed from GitHub/server via Config.swift)
```

## Features

- **3 focused tabs (`ContentView.swift`)** — English-only LTR with `.tabViewStyle(.sidebarAdaptable)`:
  - **`Workout`:** Circular muscle recovery carousel (`MuscleRecoveryGauge`) with dynamic light/dark ambient tint, **`Empty Workout`** and **`Generate`** buttons, **`My Week`** teaser, and **`My Templates`** carousel.
  - **`Trends`:** Progress chart with average line (`Avg.`) across 4 modes (`Time` / `Volume` / `Sets` / `Calories`), **`Exercise Library`** button, 2×2 `Stats` grid + `Volume Lifted`, muscle group `Radar` chart, and practiced exercise stats.
  - **`Account` & `Settings`:** Profile card, live Apple Watch connection status, quick links to `Workouts` / `Calendar` / `Templates` / `Exercises`, separate weight (`kg`/`lb`) and distance (`Km`/`Mi`) units, week start day, weekly minutes goal, rest timer sound toggle, **`Video server`** override, `Apple Health` sync, and CSV/Excel (`.xlsx`) import/export.
- **Monthly Calendar (`WorkoutCalendarView.swift`):** `SUN`–`SAT` grid (blue for strength, purple for cardio). Tapping a day opens **`WorkoutDetailView`** (or a picker when multiple workouts occur on the same day).
- **Active Workout & Logging (`WorkoutView.swift`):** Summary bar, wall-clock rest timer synced across background/foreground (`scenePhase`) with `RestCuePlayer` audio cues, set logging (reps/time/distance, WU/CD/DS, RPE, supersets), notes/caption, muscle diagram, heart-rate chart & zones 1–5, `Source Template`, and `Volume Progression`.
- **Apple Watch (`GymmiWatch/`):** `HKWorkoutSession` + `HKLiveWorkoutBuilder`, 50 Hz CoreMotion streaming, embedded `ExerciseDetectionModel.mlmodelc` + `RepCountModel.mlmodelc` with thread-safe rep counting, pause-aware elapsed timer, and live `WatchConnectivity` sync.
- **Siri / Shortcuts (`GymmiAppIntents.swift`):** Start Workout, Log Next Set, End Workout.

## Recent Fixes

- Switched app UI to English-only LTR and removed the Hebrew language toggle (legacy `gymmi_prefs.json` files remain compatible).
- Fixed thread-safety race and stale-inference overwrite on `reset()` in `CoreMLRepCounter`, and removed unused per-bin detection-head loop for better Watch battery life.
- Fixed Watch `elapsedSeconds` jump after Pause/Resume, added `WCSession.activationState` check before sending, and locked `MotionManager.start()` against double starts.
- Fixed `WorkoutStore.applyWatchSetCompleted` to mark the first uncompleted set of the matching exercise instead of using a global index, and prevented late events from spawning duplicate open workouts.
- Fixed `WorkoutStore.currentWeekStreak` so only the current week may be skipped.
- Fixed `WorkoutStore.importCSV` (proper quote-aware CSV parser, unit conversion, `completed` column, real library slug/multiplier matching) and applied `tvl` `volumeMultiplier` on `.xlsx` imports.
- Replaced countdown-tick rest timer with wall-clock `restEndsAt` + `scenePhase` sync, canceled pending alerts when adjusting to `0`, and stopped ticking finished workouts.
- Fixed nested `NavigationStack` when opening `Exercises` from `Account`, multi-delete indexing in `TemplatesListView`, and distance editing in `TemplateEditorView`.
- Switched `ExerciseThumbnailView` cache to bounded `NSCache`, fixed light-mode `recoveryAmbientColor` contrast, deactivated ducked `AVAudioSession` after rest cues, reported real HealthKit auth status and cardio workout types, fixed negative-weight warm-ups, moved shortcut observer to `.main`, fixed `RestCuePlayer` init order, and removed unused `NSUserTrackingUsageDescription`.

## Quick Start in Xcode (skipping `exercise-assets/`)

```bash
git clone --filter=blob:none --no-checkout https://github.com/ehindy/gymmi.git
cd gymmi
git sparse-checkout set Gymmi .github
git checkout main
open Gymmi/Gymmi.xcodeproj
```

Select your **Team** under **Signing & Capabilities** for `Gymmi` and `GymmiWatch`, then press **Run (⌘R)** — or **Product → Archive** for TestFlight.

## Building an Unsigned `.ipa`

Every push touching `Gymmi/**` runs `.github/workflows/ios-build.yml` on `macos-latest`, which builds both simulator targets and uploads **`Gymmi-unsigned-ipa`** as a downloadable GitHub Actions artifact (retained for 14 days).
