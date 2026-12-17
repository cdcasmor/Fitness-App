import Foundation
import HealthKit
import UIKit

/// One photo per activity family (D-54), reused by every workout of that kind, so a rowing session
/// shows a rower rather than a bench. Assets are `act_*` in the catalog; until a photo is bundled
/// the caller's existing fallback is used.
enum ActivityPhoto: String, CaseIterable, Sendable {
    case liftUpper = "act_lift_upper"
    case liftLower = "act_lift_lower"
    case boxing = "act_boxing"
    case hiit = "act_hiit"
    case hyrox = "act_hyrox"
    case run = "act_run"
    case cycle = "act_cycle"
    case row = "act_row"
    case swim = "act_swim"
    case pilates = "act_pilates"
    case bodyweight = "act_bodyweight"
    case kettlebell = "act_kettlebell"

    /// Every Apple Watch activity type the app can start or read maps to one family.
    static func forActivity(_ type: HKWorkoutActivityType) -> ActivityPhoto {
        switch type {
        case .boxing, .kickboxing, .martialArts, .wrestling, .fencing: .boxing
        case .highIntensityIntervalTraining, .mixedCardio, .jumpRope, .stairClimbing, .stairs, .stepTraining,
             .cardioDance, .socialDance: .hiit
        case .crossTraining: .hyrox
        case .running, .walking, .hiking, .trackAndField: .run
        case .cycling, .handCycling: .cycle
        case .rowing, .paddleSports, .sailing: .row
        case .swimming, .waterFitness, .waterPolo, .waterSports, .swimBikeRun: .swim
        case .pilates, .yoga, .mindAndBody, .flexibility, .barre, .taiChi, .cooldown, .preparationAndRecovery: .pilates
        case .functionalStrengthTraining, .coreTraining, .gymnastics, .climbing: .bodyweight
        case .traditionalStrengthTraining: .liftUpper
        default: .hiit
        }
    }

    /// Library protocols and quick sessions by id.
    static func forProtocolId(_ id: String) -> ActivityPhoto? {
        switch id {
        case "alt_hyrox": .hyrox
        case "alt_calisthenics", "quick_core", "quick_fullbody": .bodyweight
        case "alt_kettlebell": .kettlebell
        case "alt_run_easy", "alt_run_intervals", "endurance_zone2", "endurance_threshold", "quick_recovery": .run
        case "quick_yoga", "quick_mobility": .pilates
        case "quick_hiit": .hiit
        case let id where id.hasPrefix("alt_"): forActivity(HealthService.activityType(forProtocolId: id))
        default: nil
        }
    }

    /// Program days and logged sessions by their label ("LOWER A", "BOXING ROUNDS", "RIDE 40").
    static func forSessionLabel(_ label: String) -> ActivityPhoto {
        let l = label.uppercased()
        if let item = (AlternativesCatalog.items + QuickSessionCatalog.items).first(where: { $0.title == l }),
           let photo = forProtocolId(item.id) { return photo }
        let keywords: [(String, ActivityPhoto)] = [
            ("BOX", .boxing), ("HYROX", .hyrox), ("HIIT", .hiit), ("RUN", .run), ("RIDE", .cycle), ("CYCL", .cycle),
            ("ROW", .row), ("SWIM", .swim), ("PILATES", .pilates), ("YOGA", .pilates), ("KETTLEBELL", .kettlebell),
            ("CALISTHENICS", .bodyweight), ("LOWER", .liftLower), ("LEG", .liftLower), ("GLUTE", .liftLower),
        ]
        return keywords.first { l.contains($0.0) }?.1 ?? .liftUpper
    }

    var isBundled: Bool { UIImage(named: rawValue) != nil }

    /// The activity photo when it's bundled, otherwise `fallback`.
    func asset(or fallback: String) -> String { isBundled ? rawValue : fallback }
}
