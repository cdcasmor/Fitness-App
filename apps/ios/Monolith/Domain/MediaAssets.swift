import Foundation

/// Asset catalog lookup for workout hero images and exercise thumbnails (docs/15_IMAGE_PROMPTS.md).
enum MediaAssets {
    /// Fallback hero asset used for the Library today card and any unrecognized session label.
    static let libraryTodayHero = "hero_library_today"

    /// Session label (uppercased) to workout hero asset name mapping.
    static let sessionHeroes: [String: String] = [
        "UPPER A": "hero_upper_a",
        "LOWER A": "hero_lower_a",
        "UPPER B": "hero_upper_b",
        "LOWER B": "hero_lower_b",
    ]

    /// All 5 workout hero asset names.
    static let allHeroNames: [String] = [
        "hero_upper_a",
        "hero_lower_a",
        "hero_upper_b",
        "hero_lower_b",
        libraryTodayHero,
    ]

    /// All known exercise thumbnail asset names (1:1 with `ExerciseCatalog.all` IDs).
    static let exerciseIds: Set<String> = Set(ExerciseCatalog.all.map(\.id))

    /// Returns the asset catalog name for a workout session label (e.g. `"UPPER A"` -> `"hero_upper_a"`).
    /// Matches case- and whitespace-insensitively and falls back to `libraryTodayHero`.
    static func workoutHero(forSessionLabel label: String) -> String {
        let normalized = label.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if let hero = sessionHeroes[normalized] { return hero }
        return ActivityPhoto.forSessionLabel(normalized).asset(or: libraryTodayHero)
    }

    /// Returns the asset catalog name for an exercise ID, or `nil` when the ID is not in `ExerciseCatalog`.
    static func exerciseThumbnail(forExerciseId id: String) -> String? {
        let normalized = id.trimmingCharacters(in: .whitespacesAndNewlines)
        return exerciseIds.contains(normalized) ? normalized : nil
    }
}
