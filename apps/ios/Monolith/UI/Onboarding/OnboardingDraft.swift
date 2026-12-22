import Foundation
import Observation

/// Answers collected across onboarding steps; turned into a Profile + TDEE targets + program (F-01, U2).
@Observable
final class OnboardingDraft {
    var displayName = ""
    var email = ""
    var avatarURL = ""
    var dob = Calendar.current.date(byAdding: .year, value: -25, to: .now) ?? .now
    var sex: Sex = .unspecified
    var heightCm = ""
    var weightKg = ""
    var units: Units = TdeeCalculator.defaultUnits()
    /// Programming / training goal (kept separate from body goal).
    var goal: Goal = .hypertrophy
    /// Overall body goal + target weekly %BW rate.
    var bodyGoal: BodyGoal = .maintain
    var weeklyRatePctBw: Double = 0.0
    /// D-74: an optional target. When there is one, the body goal and pace follow it (OnboardingDraft+Target).
    var hasTarget = false
    var targetWeightKg: Double?
    var targetBfPct: Double?
    var currentBfPct: Double?
    var activityJob: JobActivity = .desk
    var dailySteps: Int = 7500
    var sessionLengthMin: Int = 60
    var experience: Experience = .intermediate
    var days = 4
    var mileageKm = ""
    var limitations = ""
    /// R4-3: optional free-text goal sent to the AI program route.
    var customGoalText = ""
    var equipment: Set<Equipment> = Set(Equipment.allCases)
    var timezoneId = TimeZone.current.identifier

    /// D-24: users must be 18+.
    var isAdult: Bool {
        (Calendar.current.dateComponents([.year], from: dob, to: .now).year ?? 0) >= 18
    }

    var ageYears: Int {
        max(18, Calendar.current.dateComponents([.year], from: dob, to: .now).year ?? 25)
    }

    var parsedWeightKg: Double {
        let raw = Double(weightKg.replacingOccurrences(of: ",", with: ".")) ?? 0
        guard raw > 0 else { return 0 }
        return raw
    }

    var parsedHeightCm: Double {
        let raw = Double(heightCm.replacingOccurrences(of: ",", with: ".")) ?? 0
        guard raw > 0 else { return 0 }
        return raw
    }

    /// Prefills name, email, and avatar URL from Supabase/Google user metadata without clobbering edits.
    func prefill(from session: AuthSession?) {
        guard let session else { return }
        if displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
           let name = session.fullName?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty {
            displayName = name
        }
        if email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, !session.email.isEmpty {
            email = session.email
        }
        if avatarURL.isEmpty, let avatar = session.avatarURL, !avatar.isEmpty {
            avatarURL = avatar
        }
    }

    /// Pure deterministic TDEE + macro calculation from current onboarding inputs.
    func computedTdee() -> TdeeResult {
        let w = parsedWeightKg > 0 ? parsedWeightKg : 75.0
        let h = parsedHeightCm > 0 ? parsedHeightCm : 175.0
        return TdeeCalculator.calculate(TdeeInput(
            weightKg: w,
            heightCm: h,
            ageYears: ageYears,
            sex: sex,
            jobActivity: activityJob,
            dailySteps: dailySteps,
            trainingDaysPerWeek: days,
            sessionLengthMin: sessionLengthMin,
            experience: experience,
            bodyGoal: bodyGoal,
            weeklyRatePctBw: weeklyRatePctBw,
            cardioMinutesPerWeek: CardioPlanner.weeklyMinutes(goal: bodyGoal, experience: experience)
        ))
    }

    func makeProfile() -> Profile {
        let p = Profile(experience: experience, daysPerWeek: days, timezoneId: timezoneId,
                        units: units, equipment: Array(equipment))
        p.displayName = displayName.trimmingCharacters(in: .whitespaces)
        p.email = email.trimmingCharacters(in: .whitespaces)
        p.avatarURL = avatarURL
        p.dob = dob
        p.sex = sex
        p.heightCm = parsedHeightCm
        p.weightKg = parsedWeightKg
        p.goal = goal
        p.bodyGoal = bodyGoal
        p.weeklyRatePctBw = weeklyRatePctBw
        p.activityJob = activityJob
        p.dailySteps = dailySteps
        p.sessionLengthMin = sessionLengthMin
        p.weeklyMileageKm = Double(mileageKm) ?? 0
        p.limitations = limitations
        p.customGoalText = String(customGoalText.prefix(300))
        let tdee = computedTdee()
        p.kcalTarget = tdee.targetKcal
        p.proteinTargetG = tdee.proteinG
        p.carbsTargetG = tdee.carbsG
        p.fatTargetG = tdee.fatG
        return p
    }
}

enum OnboardingStep: Hashable { case profile, goals, training, review }
