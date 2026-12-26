# Gymmi — פרויקט Xcode

אפליקציית אימוני כוח ב־SwiftUI, שנבנתה מהחומר שחולץ מהאפליקציה המקורית ושונה שמה ל־Gymmi:
ספריית 585 תרגילים, 497 סרטוני הדגמה (HLS בכל האיכויות) שמוגשים מ־GitHub, ורישום אימונים מקומי.

## איך פותחים ומריצים

1. פתח את `Gymmi.xcodeproj` ב־Xcode 15 ומעלה (iOS 17+).
2. בחר את ה־Target בשם **Gymmi** → לשונית **Signing & Capabilities** → בחר את ה־**Team** שלך (חשבון Apple Developer או חשבון אישי חינמי).
3. אם ה־Bundle Identifier ‏(`com.gymmi.app`) תפוס, שנה אותו למשהו ייחודי משלך.
4. בחר סימולטור או את האייפון שלך ולחץ **Run** (▶).

## חיבור שרת הסרטונים

הסרטונים לא נמצאים בתוך האפליקציה — הם נטענים ב־HLS מ־GitHub, מהריפו הציבורי
[ehindy/gymmi](https://github.com/ehindy/gymmi), תיקיית `exercise-assets` בשורש הריפו.
כתובת הבסיס מוגדרת ב־`Gymmi/Config.swift`:
`https://raw.githubusercontent.com/ehindy/gymmi/main/`
כך שכתובת סרטון היא למשל
`https://raw.githubusercontent.com/ehindy/gymmi/main/exercise-assets/<hash>/mobile/playlist.m3u8`.

הנגן משתמש ב־master playlist, ולכן האיכות (original/720p/480p/360p) נבחרת אוטומטית לפי הרשת.

כשתקים שרת משלך: העלה אליו את תיקיית `exercise-assets`, ואז שנה את כתובת הבסיס
ב־**Profile → Video server** באפליקציה, או ערוך את `defaultServerBaseURL` ב־`Config.swift`.
ודא שהשרת מגיש `.m3u8` כ־`application/vnd.apple.mpegurl` ו־`.ts` כ־`video/mp2t`, עם CORS פתוח אם צריך.

## מה ממומש

- **Workout** — התחלת אימון, הוספת תרגילים מהספרייה, רישום סטים (משקל/חזרות/סימון ביצוע), היסטוריה, שמירה מקומית כ־JSON, ושמירת אימון כוח ל־Apple Health בסיום.
- **Exercises** — כל 585 התרגילים עם חיפוש, סינון לפי קבוצת שריר, וסימון לתרגילים עם וידאו.
- **Exercise detail** — נגן וידאו HLS, שרירים עיקריים/משניים, ציוד, שמות חלופיים ותגיות.
- **Profile** — סטטיסטיקות, הגדרת כתובת שרת, חיבור Apple Health.
- **Feed** — שלד ממשק עם תוכן לדוגמה.

## מה עדיין Placeholder / שלבים הבאים

- **Feed** — אין Backend חברתי; הפוסטים סטטיים.
- **תמונות תרגילים** — לא נארזו בפרויקט כדי לשמור על גודל קטן; הן נמצאות בחלקי המדיה שקיבלת, ואפשר להוסיף אותן ל־`Assets.xcassets` או להגיש מהשרת.
- **חשבונות/סנכרון** — הכול מקומי כרגע; אין התחברות משתמש.

## מבנה הפרויקט

```
Gymmi/
  GymmiApp.swift        נקודת כניסה
  ContentView.swift     טאבים: Workout / Exercises / Feed / Profile
  Config.swift          כתובת שרת הסרטונים
  Models/               Exercise, Workout
  Services/             ExerciseStore, WorkoutStore, VideoURLBuilder, HealthKitManager
  Views/                כל המסכים
  Resources/            exercises.json (585), video-links.json (497)
  Assets.xcassets/      אייקון + צבע ראשי
  Info.plist            הרשאות וסכמות URL (gymmi://)
  Gymmi.entitlements    HealthKit
GymmiWatch/             אפליקציית Apple Watch (watchOS 10+)
  GymmiWatchApp.swift   נקודת כניסה
  WatchContentView.swift מסכי שעון
  WorkoutManager.swift  HKWorkoutSession + דופק/קלוריות
  MotionManager.swift   חיישני תנועה 50Hz
  RepCounter.swift      מנוע ספירת חזרות (+ ממשק CoreML)
  ExerciseDetector.swift זיהוי תרגיל
  WatchConnectivityManager.swift תקשורת עם האייפון
Shared/                 טיפוסים משותפים אייפון+שעון
```

## אפליקציית Apple Watch (GymmiWatch)

הפרויקט כולל אפליקציית שעון מלאה (watchOS 10+) באותו פרויקט Xcode, מוטמעת בתוך אפליקציית האייפון (Embed Watch Content) ומתקינה אוטומטית על שעון מזווג. Bundle ID: ‏`com.gymmi.app.watchkitapp`, אפליקציה מלווה `com.gymmi.app`.

### איך מריצים על השעון
1. בחר Team לשני ה־Targets: **Gymmi** וגם **GymmiWatch** (Signing & Capabilities).
2. הרץ את סכמת **Gymmi** על האייפון — אפליקציית השעון תותקן על השעון המזווג. לחלופין בחר סכמת **GymmiWatch** והרץ ישירות על שעון/סימולטור שעון.
3. בהפעלה ראשונה אשר הרשאות Health ו־Motion בשעון.

### חיישנים ומנועים
- **HealthKit**: ‏HKWorkoutSession + HKLiveWorkoutBuilder — דופק חי, קלוריות פעילות, זמן אימון, שמירת האימון ל־Apple Health/Fitness. רקע `workout-processing` כמו במקור.
- **Motion**: ‏CMMotionManager ב־50Hz — מד־תאוצה, ג'יירוסקופ, גרביטציה ואטיטיוד (12 ערוצים, בדיוק כמו קלט המודל המקורי), באפר טבעתי של 3,000 דגימות (60 שניות), וגם מד־גובה יחסי (CMAltimeter).
- **מנוע ספירת חזרות**: מנוע ה־CoreML המקורי (ראה למטה); עיבוד אות נשאר רק כגיבוי אם המודל לא נטען.
- **זיהוי תרגיל**: מנוע ה־CoreML המקורי (ראה למטה); היוריסטיקת מאפייני תנועה נשארת רק כגיבוי אם המודל לא נטען.
- **WatchConnectivity**: האייפון שולח לשעון תוכנית אימון ובחירת תרגיל; השעון משדר לאייפון דופק/חזרות/סטים בזמן אמת (מוצג במסך Workout) ומדווח על סיום כל סט.

### מנוע ה־CoreML המקורי (מוטמע)

שני המודלים המאומנים המקוריים מוטמעים בשלמותם, כולל המשקולות, מתוך קובץ האפליקציה של המשתמש, ב־`GymmiWatch/Models/` ונטענים כמשאבי ה־Target של השעון:

- **RepCountModel.mlmodelc** (משקולות 2.7MB) — קלט `motionInput` ‏(1×3000×12) + `exInput` ‏(1×1); פלט `repDetectionOutput` ‏(1×150×135), `repLabelOutput` ‏(1×3000×4), `exLabelOutput` ‏(1×196).
- **ExerciseDetectionModel.mlmodelc** (משקולות 960KB) — קלט `motionInput` ‏(1×100×12) + `variantIdx` ‏(1×1); פלט softmax על 201 מחלקות + embeddings.

איך זה רץ: חיישני התנועה דוגמים ב־50Hz ל־12 ערוצים בסדר שנמצא בבינארי המקורי — תאוצה xyz, סיבוב xyz, אטיטיוד pitch/roll/yaw, גרביטציה xyz (הנחה מתועדת, לאמת על שעון אמיתי). זיהוי התרגיל רץ כל שנייה על חלון הזזה של 100 דגימות (2 שניות) ומציג בשעון את המחלקה המובילה ואחוז הביטחון מה־softmax. ספירת החזרות רצה כל 0.5 שניות על חלון של עד 3,000 דגימות (מרופד באפסים בהתחלה כדי להתחיל אחרי 2 שניות), ומפענחת שיאי הסתברות של נקודת־אמצע חזרה מ־`repDetectionOutput` עם מרווח מינימלי בין חזרות ומיפוי לאינדקסי דגימות מוחלטים כדי לא לספור פעמיים. אם מודל לא נטען, המנוע נופל חזרה לעיבוד אות / היוריסטיקה והשעון מציג זאת במפורש.

**מגבלת מיפוי מחלקות (חשוב):** טבלת שמות ל־201 מחלקות הזיהוי ול־196 מחלקות מודל החזרות לא נמצאה בנתונים שחולצו (לא ב־bundle, לא ב־JSON התרגילים, לא במחרוזות ולא ב־model.mil), ולכן השעון מציג "Detected class #N" עם אחוז ביטחון במקום שם תרגיל, והתרגיל שהמשתמש בחר נשאר הקובע ליומן. אינדקס המחלקה המזוהה מוזן ל־`exInput` של מודל החזרות כמיטב היכולת, ו־`variantIdx` מוזן 0 — המשמעות המדויקת שלהם לא שוחזרה. בדיקה על שעון אמיתי (איזו מחלקה מופיעה לאיזה תרגיל ידוע) היא הדרך לבנות את טבלת המיפוי.
