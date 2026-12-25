# Gymmi — iPhone, iPhone Duo & Apple Watch Strength Tracker

אפליקציית כושר נייטיב (SwiftUI) מאוחדת לאייפון (`iOS 17+`, כולל התאמה מלאה ל-**iPhone Duo** סגור ופתוח) ול-Apple Watch (`watchOS 10+`), עם תמיכה מלאה בעברית (RTL) ובאנגלית (LTR).

## מבנה המאגר (גרסה אחת מאוחדת)

```text
├── Gymmi/                        # פרויקט Xcode הרשמי והיחיד
│   ├── Gymmi.xcodeproj
│   ├── Gymmi/                    # אפליקציית iPhone (UI, Models, Services, Resources)
│   ├── GymmiWatch/               # אפליקציית Apple Watch (HKWorkoutSession + CoreMotion + CoreML hooks)
│   └── Shared/                   # מודלים משותפים ל-WatchConnectivity
├── .github/workflows/
│   └── ios-build.yml             # בניית CI ב-macOS (ללא הורדת exercise-assets)
└── exercise-assets/              # ספריית הווידאו (נמשכת אוטומטית מהשרת/GitHub דרך Config.swift)
```

## מה כלול באפליקציה

- **3 לשוניות נקיות (`ContentView.swift`)** — ללא `Feed`, עם `.tabViewStyle(.sidebarAdaptable)` ומעבר עברית/אנגלית (RTL/LTR):
  - **`Workout`:** מד התאוששות שרירים מעגלי (`MuscleRecoveryGauge`) בקרוסלה עם גוון רקע דינמי, כפתורי **`Empty Workout`** ו-**`Generate`**, טיזר **`My Week`**, וקרוסלת **`My Templates`**.
  - **`Trends`:** גרף התקדמות ברונזה עם קו ממוצע (`Avg.`) ו-4 מצבים (`Time` / `Volume` / `Sets` / `Calories`), כפתור **`Exercise Library`**, גריד `Stats` 2×2 + `Volume Lifted`, תרשים `Radar` לקבוצות שרירים, ורשימת תרגילים.
  - **`Account` + `Settings`:** כרטיס פרופיל, סטטוס חיבור חי ל-Apple Watch, קישורים מהירים ל-`Workouts` / `Calendar` / `Templates` / `Exercises`, הגדרות יחידות (`kg`/`lb`, `Km`/`Mi`), יום תחילת שבוע, יעד דקות שבועי, מתג צלילי מנוחה, כתובת **`Video server`**, סנכרון `Apple Health`, וייצוא/ייבוא CSV.
- **לוח שנה חודשי (`WorkoutCalendarView.swift`):** תצוגת `SUN`–`SAT` (עיגול לבן לאימון כוח, ליים לקרדיו). לחיצה על יום עם אימון פותחת את **`WorkoutDetailView`**.
- **פרטי אימון ואימון פעיל (`WorkoutView.swift`):** סרגל סיכום, טיימר מנוחה מעגלי עם `RestCuePlayer`, לוג סטים, `Add Caption`, דיאגרמת שרירים, גרף דופק, אזורי דופק 1–5, `Source Template`, ו-`Volume Progression`.
- **התאמה מלאה ל-iPhone Duo (`GymmiTheme.swift`):** `GymmiDuoSplit` (משתמש ב-`ArrangementView` ב-`iOS 27.1+` עם fallback לפי `horizontalSizeClass`), כל האוריינטציות פתוחות, ו-`UIRequiresFullScreen: false`.
- **קיצורי Siri (`GymmiAppIntents.swift`):** Start Workout, Log Next Set, End Workout.

## פתיחה מהירה ב-Xcode (ללא הורדת `exercise-assets/`)

```bash
git clone --filter=blob:none --no-checkout https://github.com/ehindy/gymmi.git
cd gymmi
git sparse-checkout set Gymmi .github
git checkout main
open Gymmi/Gymmi.xcodeproj
```

ב-Xcode בחר את ה-**Team** שלך תחת **Signing & Capabilities** עבור `Gymmi` ו-`GymmiWatch`, ולחץ **Run (⌘R)** — או **Product → Archive** להעלאה ל-TestFlight.

> **הערה:** האפליקציה טוענת סרטוני תרגילים דרך `Config.swift` + `VideoURLBuilder.swift` + `video-links.json` (ניתן לשנות את כתובת השרת מתוך מסך ההגדרות באפליקציה), כך שאין צורך להוריד את תיקיית `exercise-assets/` למחשב.