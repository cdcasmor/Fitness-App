import Foundation
import Observation

/// Answers collected across onboarding steps; turned into a Profile + program at the end (F-01).
@Observable
final class OnboardingDraft {
    var displayName = ""
    var dob = Calendar.current.date(byAdding: .year, value: -25, to: .now) ?? .now
    var sex: Sex = .unspecified
    var heightCm = ""
    var weightKg = ""
    var units: Units = .metric
    var goal: Goal = .hypertrophy
    var experience: Experience = .intermediate
    var days = 4
    var mileageKm = ""
    var limitations = ""
    var equipment: Set<Equipment> = Set(Equipment.allCases)
    var timezoneId = TimeZone.current.identifier

    /// D-24: users must be 18+.
    var isAdult: Bool {
        (Calendar.current.dateComponents([.year], from: dob, to: .now).year ?? 0) >= 18
    }

    func makeProfile() -> Profile {
        let p = Profile(experience: experience, daysPerWeek: days, timezoneId: timezoneId,
                        units: units, equipment: Array(equipment))
        p.displayName = displayName.trimmingCharacters(in: .whitespaces)
        p.dob = dob
        p.sex = sex
        p.heightCm = Double(heightCm.replacingOccurrences(of: ",", with: ".")) ?? 0
        p.weightKg = Double(weightKg.replacingOccurrences(of: ",", with: ".")) ?? 0
        p.goal = goal
        p.weeklyMileageKm = Double(mileageKm) ?? 0
        p.limitations = limitations
        return p
    }
}

enum OnboardingStep: Hashable { case profile, body, goal, athlete, equipment, timezone, review }
