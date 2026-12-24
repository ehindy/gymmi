# Gymmi — iPhone & Apple Watch Strength Tracker

אפליקציית כושר נייטיב (SwiftUI) לאייפון (`iOS 17+`) ול-Apple Watch (`watchOS 10+`), שנבנתה מאפס כתחליף פתוח, פרטי וללא תלות בשרתים או מנויים — עם חוויית אימון מהירה, מנוע ספירת חזרות מתנועת השעון, התאוששות שרירים ותמיכה מלאה בעברית (RTL) ובאנגלית.

## מה כלול בפרויקט

- **iPhone App (`Sources/iOS`)**
  - **אימון (`Workout`):** התחלה מהירה, תבניות Push / Pull / Legs, סטופר, מעקב TVL (Total Volume Lifted), טיימר מנוחה מעגלי ורישום סטים מהיר.
  - **היסטוריה (`History`):** תצוגת אימונים מקובצים לפי תרגיל, נפח כולל ודופק ממוצע.
  - **התאוששות (`Recovery`):** אחוז התאוששות וסטים שבועיים לכל קבוצת שרירים.
  - **פרופיל (`You`):** מעבר עברית/אנגלית (RTL/LTR), `kg`/`lb`, זמן מנוחה ברירת מחדל, חיבור ל-Apple Health ו**ייבוא היסטוריה מ-Motra (CSV)**.
- **Apple Watch App (`Sources/Watch`)**
  - הפעלת `HKWorkoutSession` + `HKLiveWorkoutBuilder` (דופק חי, קלוריות וריצה ברקע).
  - ספירת חזרות חיה מתנועת השעון (`RepCounterEngine`) עם רטט (Haptic) בכל חזרה ודיוק עם ה-Digital Crown.
  - טיימר מנוחה מובנה וסנכרון אוטומטי ל-iPhone דרך `WatchConnectivity`.
- **מנוע תנועה (`Sources/Shared/Detection/RepCounterEngine.swift`)**
  - סינון אותות וזיהוי פיקים עם היסטרזיס (עובד ללא מודלים קנייניים).
  - **הקלטת דאטה מתויג ל-CSV:** כך שתוכל לאמן בהמשך מודלי **Create ML / CoreML** אישיים (`ExerciseDetectionModel`, `RepCountModel`) שמותאמים בדיוק לתנועה שלך.
- **ייבוא מ-Motra (`Sources/Shared/Services/MotraCSVImporter.swift`)**
  - בתוך אפליקציית Motra: `You → Settings → Export Workout data`.
  - ייבוא ישיר דרך לשונית **פרופיל → ייבא היסטוריית אימונים (CSV)** ב-Gymmi.

## איך פותחים ומריצים על iPhone ו-Apple Watch (ב-Mac)

```bash
# 1. התקנת XcodeGen (חד פעמי)
brew install xcodegen

# 2. יצירת פרויקט Xcode מתוך project.yml
xcodegen generate

# 3. פתיחה ב-Xcode
open Gymmi.xcodeproj
```

בתוך Xcode:
1. תחת **Signing & Capabilities** עבור שני ה-Targets (`Gymmi` ו-`GymmiWatch`), בחר את ה-**Team** (חשבון ה-Apple ID / Developer שלך).
2. חבר את האייפון והשעון ולחץ **Run (⌘R)**.

> **הערה:** הפרויקט אינו תלוי באף חבילת צד-שלישי (אין צורך ב-Firebase / RevenueCat / CocoaPods) ועובד אופליין מהשנייה הראשונה.

## מבנה התיקיות

```text
├── project.yml
└── Sources
    ├── Shared
    │   ├── Design/GymmiTheme.swift
    │   ├── Detection/RepCounterEngine.swift
    │   ├── Models/
    │   │   ├── ExerciseCatalog.swift
    │   │   └── WorkoutModels.swift
    │   └── Services/
    │       ├── HealthKitManager.swift
    │       ├── MotraCSVImporter.swift
    │       ├── MuscleRecoveryEngine.swift
    │       ├── WorkoutStore.swift
    │       └── WorkoutSyncService.swift
    ├── iOS
    │   ├── Gymmi.entitlements
    │   ├── GymmiApp.swift
    │   └── Views/
    │       ├── ActiveWorkoutView.swift
    │       ├── MainTabView.swift
    │       └── SecondaryTabs.swift
    └── Watch
        ├── GymmiWatch.entitlements
        ├── GymmiWatchApp.swift
        ├── WatchViews.swift
        └── WatchWorkoutSessionManager.swift
```

## שלבים הבאים מומלצים
- שלח לי **צילומי מסך** של המסכים האהובים עליך מתוך Motra כדי שנדייק עוד יותר את ה-UI, הצבעים והזרימה.
- הוספת עורך תבניות (Template Builder), יצירת תרגילים מותאמים אישית, גרפי התקדמות (`Swift Charts`), ו-Live Activity למסך הנעילה (`WorkoutWidgetExtension`).
- אימון מודל `Create ML` אישי מתוך קבצי ה-CSV ש-`RepCounterEngine` שומר.