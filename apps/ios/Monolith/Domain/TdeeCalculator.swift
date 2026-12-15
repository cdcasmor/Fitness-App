import Foundation

struct TdeeInput: Equatable, Sendable {
    var weightKg: Double
    var heightCm: Double
    var ageYears: Int
    var sex: Sex
    var jobActivity: JobActivity
    var dailySteps: Int
    var trainingDaysPerWeek: Int
    var sessionLengthMin: Int
    var experience: Experience
    var bodyGoal: BodyGoal
    /// Signed weekly body-weight change in %BW/wk (negative = loss, positive = gain).
    var weeklyRatePctBw: Double
    /// C1: programmed weekly cardio minutes (≈7 kcal/min moderate effort), averaged per day.
    var cardioMinutesPerWeek: Int = 0
}

struct TdeeSafeguard: Identifiable, Equatable, Sendable {
    enum Severity: String, Sendable { case warn, block }
    enum Code: String, Sendable {
        case excessiveWeightLoss
        case excessiveSurplusNonBeginner
        case goalRateMismatch
        case belowSafeFloor
        case recompOutsideMaintenance
    }

    var id: String { code.rawValue }
    let severity: Severity
    let code: Code
    let message: String
}

struct TdeeResult: Equatable, Sendable {
    let bmrKcal: Int
    let tdeeKcal: Int
    let safeFloorKcal: Int
    let targetKcal: Int
    let proteinG: Int
    let fatG: Int
    let carbsG: Int
    let safeguards: [TdeeSafeguard]

    var hasBlocker: Bool { safeguards.contains { $0.severity == .block } }
}

/// Pure, deterministic Mifflin-St Jeor TDEE + macro calculator with U2 safety safeguards.
enum TdeeCalculator {
    static let kcalPerKgTissue = 7700.0

    static func calculate(_ input: TdeeInput) -> TdeeResult {
        let weight = max(35.0, input.weightKg)
        let height = max(120.0, input.heightCm)
        let age = max(18, input.ageYears)

        let sexOffset: Double = switch input.sex {
        case .male: 5.0
        case .female: -161.0
        case .unspecified: -78.0
        }
        let bmr = max(900.0, (10.0 * weight) + (6.25 * height) - (5.0 * Double(age)) + sexOffset)

        let stepDelta = min(0.25, max(-0.05, (Double(input.dailySteps) - 5000.0) / 10000.0 * 0.15))
        let activityFactor = max(1.15, input.jobActivity.multiplier + stepDelta)
        let trainingDaily = (Double(max(0, input.trainingDaysPerWeek)) * Double(max(0, input.sessionLengthMin)) * 5.0) / 7.0
        let cardioDaily = Double(max(0, input.cardioMinutesPerWeek)) * 7.0 / 7.0
        let tdee = (bmr * activityFactor) + trainingDaily + cardioDaily

        let weeklyKg = weight * (input.weeklyRatePctBw / 100.0)
        let dailyDelta = (weeklyKg * kcalPerKgTissue) / 7.0
        let rawTarget = tdee + dailyDelta

        let minSexFloor: Double = switch input.sex {
        case .female: 1200.0
        case .male: 1500.0
        case .unspecified: 1350.0
        }
        let safeFloor = max(bmr, minSexFloor)

        var safeguards: [TdeeSafeguard] = []
        if (input.bodyGoal == .bulk || input.bodyGoal == .leanBulk) && input.weeklyRatePctBw < -0.25 {
            safeguards.append(TdeeSafeguard(
                severity: .block, code: .goalRateMismatch,
                message: "A bulk goal cannot be paired with a calorie deficit. Pick a surplus rate or switch to Cut."
            ))
        }
        if input.bodyGoal == .cut && input.weeklyRatePctBw > 0.0 {
            safeguards.append(TdeeSafeguard(
                severity: .block, code: .goalRateMismatch,
                message: "A cut goal cannot be paired with a calorie surplus. Pick a deficit rate or switch to Lean Bulk / Bulk."
            ))
        }
        if input.bodyGoal == .recomp && abs(dailyDelta) > (tdee * 0.10) {
            safeguards.append(TdeeSafeguard(
                severity: .block, code: .recompOutsideMaintenance,
                message: "Body recomposition is only offered within ±10% of maintenance calories."
            ))
        }
        if input.weeklyRatePctBw < -1.0 {
            safeguards.append(TdeeSafeguard(
                severity: .warn, code: .excessiveWeightLoss,
                message: "Weight loss above 1.0% BW/week increases muscle loss and fatigue. Consider 0.5–0.75%/wk."
            ))
        }
        if input.experience != .beginner && input.weeklyRatePctBw > 0.5 {
            safeguards.append(TdeeSafeguard(
                severity: .warn, code: .excessiveSurplusNonBeginner,
                message: "Surplus above 0.5% BW/week for non-beginners tends to add excess fat. Consider 0.25–0.5%/wk."
            ))
        }
        if rawTarget < safeFloor {
            safeguards.append(TdeeSafeguard(
                severity: .warn, code: .belowSafeFloor,
                message: "Target raised to your safe floor (\(Int(safeFloor.rounded())) kcal: max of BMR and minimum safe intake)."
            ))
        }

        let targetKcal = Int(max(safeFloor, rawTarget).rounded())
        let proteinPerKg: Double = switch input.bodyGoal {
        case .cut: 2.2
        case .recomp: 2.0
        case .maintain, .strength: 1.8
        case .leanBulk, .bulk: 1.7
        }
        let proteinG = Int((weight * proteinPerKg).rounded())
        let minFatG = Int(ceil(weight * 0.6))
        let desiredFatG = Int((weight * 0.8).rounded())
        let kcalAfterProtein = max(0, targetKcal - (proteinG * 4))
        let fatG = max(minFatG, min(desiredFatG, kcalAfterProtein / 9))
        let carbsG = max(0, Int((Double(targetKcal - (proteinG * 4) - (fatG * 9)) / 4.0).rounded()))

        return TdeeResult(
            bmrKcal: Int(bmr.rounded()),
            tdeeKcal: Int(tdee.rounded()),
            safeFloorKcal: Int(safeFloor.rounded()),
            targetKcal: targetKcal,
            proteinG: proteinG,
            fatG: fatG,
            carbsG: carbsG,
            safeguards: safeguards
        )
    }

    /// Region-based default units: UK (`GB`) and metric regions → `.metric`; US/LR/MM → `.imperial`.
    static func defaultUnits(for locale: Locale = .current) -> Units {
        let region = locale.region?.identifier.uppercased() ?? ""
        if ["US", "LR", "MM"].contains(region) { return .imperial }
        return .metric
    }
}
