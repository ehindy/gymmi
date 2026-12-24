import Foundation

/// Built-in strength exercise library with muscle mappings and default motion thresholds.
public enum ExerciseCatalog {
    public static let defaultExercises: [ExerciseDefinition] = [
        // Chest
        ExerciseDefinition(id: "bench_press_bb", name: "Barbell Bench Press", hebrewName: "לחיצת חזה מוט", primaryMuscle: .chest, secondaryMuscles: [.triceps, .shoulders], equipment: .barbell, motionThreshold: 0.35, minRepDuration: 1.0),
        ExerciseDefinition(id: "incline_press_db", name: "Incline Dumbbell Press", hebrewName: "לחיצת חזה שיפוע משקולות", primaryMuscle: .chest, secondaryMuscles: [.shoulders, .triceps], equipment: .dumbbell, motionThreshold: 0.42, minRepDuration: 0.9),
        ExerciseDefinition(id: "chest_fly_cable", name: "Cable Chest Fly", hebrewName: "פרפר בכבל", primaryMuscle: .chest, secondaryMuscles: [.shoulders], equipment: .cable, motionThreshold: 0.45, minRepDuration: 0.9),
        ExerciseDefinition(id: "pushup", name: "Push-Up", hebrewName: "שכיבות סמיכה", primaryMuscle: .chest, secondaryMuscles: [.triceps, .shoulders, .core], equipment: .bodyweight, motionThreshold: 0.38, minRepDuration: 0.8),

        // Back
        ExerciseDefinition(id: "pullup", name: "Pull-Up", hebrewName: "מתח", primaryMuscle: .back, secondaryMuscles: [.biceps, .forearms], equipment: .bodyweight, motionThreshold: 0.35, minRepDuration: 1.0),
        ExerciseDefinition(id: "lat_pulldown", name: "Lat Pulldown", hebrewName: "פולי עליון", primaryMuscle: .back, secondaryMuscles: [.biceps], equipment: .cable, motionThreshold: 0.40, minRepDuration: 0.9),
        ExerciseDefinition(id: "seated_row", name: "Seated Cable Row", hebrewName: "חתירה בישיבה", primaryMuscle: .back, secondaryMuscles: [.biceps, .forearms], equipment: .cable, motionThreshold: 0.42, minRepDuration: 0.9),
        ExerciseDefinition(id: "row_db", name: "Single-Arm Dumbbell Row", hebrewName: "חתירה יד אחת משקולת", primaryMuscle: .back, secondaryMuscles: [.biceps], equipment: .dumbbell, isUnilateral: true, motionThreshold: 0.48, minRepDuration: 0.8),
        ExerciseDefinition(id: "deadlift_bb", name: "Barbell Deadlift", hebrewName: "דדליפט מוט", primaryMuscle: .back, secondaryMuscles: [.hamstrings, .glutes, .forearms], equipment: .barbell, motionThreshold: 0.32, minRepDuration: 1.3),

        // Shoulders
        ExerciseDefinition(id: "ohp_db", name: "Dumbbell Shoulder Press", hebrewName: "לחיצת כתפיים משקולות", primaryMuscle: .shoulders, secondaryMuscles: [.triceps], equipment: .dumbbell, motionThreshold: 0.42, minRepDuration: 0.9),
        ExerciseDefinition(id: "lateral_raise", name: "Lateral Raise", hebrewName: "הרחקת כתפיים", primaryMuscle: .shoulders, equipment: .dumbbell, motionThreshold: 0.50, minRepDuration: 0.8),
        ExerciseDefinition(id: "face_pull", name: "Cable Face Pull", hebrewName: "משיכת פנים בכבל", primaryMuscle: .shoulders, secondaryMuscles: [.back], equipment: .cable, motionThreshold: 0.45, minRepDuration: 0.8),

        // Arms
        ExerciseDefinition(id: "bicep_curl_db", name: "Dumbbell Bicep Curl", hebrewName: "כפיפת מרפקים משקולות", primaryMuscle: .biceps, secondaryMuscles: [.forearms], equipment: .dumbbell, isUnilateral: true, motionThreshold: 0.55, minRepDuration: 0.7),
        ExerciseDefinition(id: "hammer_curl", name: "Hammer Curl", hebrewName: "כפיפת פטיש", primaryMuscle: .biceps, secondaryMuscles: [.forearms], equipment: .dumbbell, isUnilateral: true, motionThreshold: 0.52, minRepDuration: 0.7),
        ExerciseDefinition(id: "tricep_pushdown", name: "Tricep Rope Pushdown", hebrewName: "פשיטת מרפקים בחבל", primaryMuscle: .triceps, equipment: .cable, motionThreshold: 0.48, minRepDuration: 0.7),
        ExerciseDefinition(id: "skull_crusher", name: "Skull Crusher", hebrewName: "לחיצה צרפתית", primaryMuscle: .triceps, equipment: .barbell, motionThreshold: 0.45, minRepDuration: 0.8),

        // Legs
        ExerciseDefinition(id: "squat_bb", name: "Barbell Back Squat", hebrewName: "סקוואט מוט", primaryMuscle: .quads, secondaryMuscles: [.glutes, .hamstrings, .core], equipment: .barbell, motionThreshold: 0.30, minRepDuration: 1.2),
        ExerciseDefinition(id: "leg_press", name: "Leg Press", hebrewName: "לחיצת רגליים", primaryMuscle: .quads, secondaryMuscles: [.glutes], equipment: .machine, trackingMode: .manual, motionThreshold: 0.30, minRepDuration: 1.0),
        ExerciseDefinition(id: "rdl_db", name: "Romanian Deadlift", hebrewName: "דדליפט רומני", primaryMuscle: .hamstrings, secondaryMuscles: [.glutes, .back], equipment: .dumbbell, motionThreshold: 0.35, minRepDuration: 1.1),
        ExerciseDefinition(id: "lunge_db", name: "Walking Lunge", hebrewName: "לאנג' בהליכה", primaryMuscle: .quads, secondaryMuscles: [.glutes, .hamstrings], equipment: .dumbbell, isUnilateral: true, motionThreshold: 0.42, minRepDuration: 0.9),
        ExerciseDefinition(id: "leg_curl", name: "Seated Leg Curl", hebrewName: "כפיפת ברכיים במכונה", primaryMuscle: .hamstrings, equipment: .machine, trackingMode: .manual),
        ExerciseDefinition(id: "calf_raise", name: "Standing Calf Raise", hebrewName: "הרמת תאומים בעמידה", primaryMuscle: .calves, equipment: .machine, trackingMode: .manual),

        // Core
        ExerciseDefinition(id: "hanging_leg_raise", name: "Hanging Leg Raise", hebrewName: "הרמת רגליים בתלייה", primaryMuscle: .core, secondaryMuscles: [.forearms], equipment: .bodyweight, motionThreshold: 0.40, minRepDuration: 0.9),
        ExerciseDefinition(id: "cable_crunch", name: "Cable Crunch", hebrewName: "כפיפות בטן בכבל", primaryMuscle: .core, equipment: .cable, motionThreshold: 0.42, minRepDuration: 0.8),
        ExerciseDefinition(id: "plank", name: "Plank", hebrewName: "פלאנק", primaryMuscle: .core, secondaryMuscles: [.shoulders], equipment: .bodyweight, trackingMode: .manual)
    ]

    public static let defaultTemplates: [WorkoutTemplate] = [
        WorkoutTemplate(
            name: "Push Day",
            subtitle: "Chest • Shoulders • Triceps",
            exercises: [
                TemplateExercise(exerciseId: "bench_press_bb", targetSets: 4, targetReps: 8, defaultWeightKg: 70, restSeconds: 120),
                TemplateExercise(exerciseId: "incline_press_db", targetSets: 3, targetReps: 10, defaultWeightKg: 26, restSeconds: 90),
                TemplateExercise(exerciseId: "ohp_db", targetSets: 3, targetReps: 10, defaultWeightKg: 20, restSeconds: 90),
                TemplateExercise(exerciseId: "lateral_raise", targetSets: 3, targetReps: 15, defaultWeightKg: 10, restSeconds: 60),
                TemplateExercise(exerciseId: "tricep_pushdown", targetSets: 3, targetReps: 12, defaultWeightKg: 25, restSeconds: 60)
            ],
            estimatedMinutes: 50
        ),
        WorkoutTemplate(
            name: "Pull Day",
            subtitle: "Back • Biceps • Rear Delts",
            exercises: [
                TemplateExercise(exerciseId: "pullup", targetSets: 3, targetReps: 8, defaultWeightKg: 0, restSeconds: 120),
                TemplateExercise(exerciseId: "lat_pulldown", targetSets: 3, targetReps: 10, defaultWeightKg: 55, restSeconds: 90),
                TemplateExercise(exerciseId: "seated_row", targetSets: 3, targetReps: 10, defaultWeightKg: 55, restSeconds: 90),
                TemplateExercise(exerciseId: "face_pull", targetSets: 3, targetReps: 15, defaultWeightKg: 20, restSeconds: 60),
                TemplateExercise(exerciseId: "bicep_curl_db", targetSets: 3, targetReps: 12, defaultWeightKg: 14, restSeconds: 60)
            ],
            estimatedMinutes: 45
        ),
        WorkoutTemplate(
            name: "Leg Day",
            subtitle: "Quads • Hamstrings • Glutes • Calves",
            exercises: [
                TemplateExercise(exerciseId: "squat_bb", targetSets: 4, targetReps: 6, defaultWeightKg: 90, restSeconds: 150),
                TemplateExercise(exerciseId: "rdl_db", targetSets: 3, targetReps: 10, defaultWeightKg: 32, restSeconds: 90),
                TemplateExercise(exerciseId: "leg_press", targetSets: 3, targetReps: 12, defaultWeightKg: 140, restSeconds: 90),
                TemplateExercise(exerciseId: "leg_curl", targetSets: 3, targetReps: 12, defaultWeightKg: 45, restSeconds: 60),
                TemplateExercise(exerciseId: "calf_raise", targetSets: 4, targetReps: 15, defaultWeightKg: 60, restSeconds: 45)
            ],
            estimatedMinutes: 55
        )
    ]

    public static func exercise(byId id: String, in customExercises: [ExerciseDefinition] = []) -> ExerciseDefinition? {
        if let found = customExercises.first(where: { $0.id == id }) {
            return found
        }
        return defaultExercises.first(where: { $0.id == id })
    }
}
