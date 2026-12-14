import Foundation

enum Experience: String, Codable, CaseIterable, Sendable {
    case beginner, intermediate, advanced
    var label: String {
        switch self {
        case .beginner: "BEGINNER · 0–1 YRS"
        case .intermediate: "INTERMEDIATE · 1–3 YRS"
        case .advanced: "ADVANCED · 3+ YRS"
        }
    }
}

enum Units: String, Codable, CaseIterable, Sendable { case metric, imperial }

enum Sex: String, Codable, CaseIterable, Sendable { case male, female, unspecified }

/// Programming / training goal (kept separate from `BodyGoal`).
enum Goal: String, Codable, CaseIterable, Sendable {
    case strength, hypertrophy, hybrid, performance
    var label: String {
        switch self {
        case .strength: "BUILDING STRENGTH"
        case .hypertrophy: "HYPERTROPHY"
        case .hybrid: "HYBRID TRAINING"
        case .performance: "ATHLETIC PERFORMANCE"
        }
    }
    var blurb: String {
        switch self {
        case .strength: "Heavy compound focus, lower reps."
        case .hypertrophy: "Muscle growth, moderate reps and volume."
        case .hybrid: "Lifting plus running or conditioning."
        case .performance: "Power, speed and athletic carryover."
        }
    }
}

/// Overall body-composition goal, kept separate from the training programming goal (`Goal`).
enum BodyGoal: String, Codable, CaseIterable, Sendable {
    case cut, recomp, leanBulk, bulk, maintain, strength

    var label: String {
        switch self {
        case .cut: "Cut (Fat Loss)"
        case .recomp: "Body Recomp"
        case .leanBulk: "Lean Bulk"
        case .bulk: "Bulk"
        case .maintain: "Maintain"
        case .strength: "Strength Focus"
        }
    }

    var blurb: String {
        switch self {
        case .cut: "Controlled calorie deficit while preserving muscle."
        case .recomp: "Maintenance ±10% to drop fat and add lean mass."
        case .leanBulk: "Small surplus (+0.25–0.5% BW/wk) for lean gains."
        case .bulk: "Faster mass gain with higher calorie surplus."
        case .maintain: "Hold body weight steady while progressing lifts."
        case .strength: "Maintenance to slight surplus to fuel heavy lifting."
        }
    }

    var defaultRatePctBw: Double {
        switch self {
        case .cut: -0.5
        case .recomp: 0.0
        case .leanBulk: 0.25
        case .bulk: 0.5
        case .maintain: 0.0
        case .strength: 0.1
        }
    }

    var ratePresetsPctBw: [Double] {
        switch self {
        case .cut: [-0.25, -0.5, -0.75, -1.0]
        case .recomp: [-0.2, 0.0, 0.2]
        case .leanBulk: [0.25, 0.5]
        case .bulk: [0.25, 0.5, 0.75]
        case .maintain: [0.0]
        case .strength: [0.0, 0.25]
        }
    }
}

/// Daily non-exercise occupational activity level.
enum JobActivity: String, Codable, CaseIterable, Sendable {
    case desk, lightActive, standing, physical

    var label: String {
        switch self {
        case .desk: "Desk / Sedentary"
        case .lightActive: "Lightly Active"
        case .standing: "On Feet Most of Day"
        case .physical: "Physical / Labour"
        }
    }

    var multiplier: Double {
        switch self {
        case .desk: 1.20
        case .lightActive: 1.32
        case .standing: 1.45
        case .physical: 1.60
        }
    }
}
