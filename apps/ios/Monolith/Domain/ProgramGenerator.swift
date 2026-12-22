import Foundation
import SwiftData

extension OnboardingDraft {
    /// R4-2: prefill the goal-related onboarding steps from the saved profile.
    static func from(profile p: Profile) -> OnboardingDraft {
        let d = OnboardingDraft()
        d.displayName = p.displayName
        d.dob = p.dob
        d.sex = p.sex
        d.heightCm = p.heightCm > 0 ? String(format: "%.0f", p.heightCm) : ""
        // Latest weigh-in beats the onboarding weight: goal, pace and calories should start from today.
        let logged = BodyLogStore.shared.entries()
        let current = logged.last(where: { $0.weightKg != nil })?.weightKg ?? p.weightKg
        d.weightKg = current > 0 ? String(format: "%.1f", current) : ""
        let targets = BodyLogStore.shared.targets()
        d.targetWeightKg = targets.weightKg
        d.targetBfPct = targets.bfPct
        d.currentBfPct = logged.last(where: { $0.bfPct != nil })?.bfPct
        d.hasTarget = targets.weightKg != nil || targets.bfPct != nil
        d.units = p.units
        d.goal = p.goal
        d.bodyGoal = p.bodyGoal
        d.weeklyRatePctBw = p.weeklyRatePctBw
        d.activityJob = p.activityJob
        d.dailySteps = p.dailySteps
        d.sessionLengthMin = p.sessionLengthMin
        d.experience = p.experience
        d.days = p.daysPerWeek
        d.limitations = p.limitations
        d.customGoalText = p.customGoalText
        d.equipment = p.ownedEquipment
        d.timezoneId = p.timezoneId
        return d
    }
}

/// R4-2 / D-38: generate a program from a draft (AI structure + NSOD numbers), with offline template fallback.
@MainActor
enum ProgramGenerator {
    /// Returns a status note when the AI route was unavailable (template used instead).
    static func generate(draft: OnboardingDraft, profile: Profile, in context: ModelContext) async -> String? {
        let request = AiProgramClient.Request(
            goal: draft.goal.rawValue, experience: draft.experience.rawValue,
            daysPerWeek: draft.days, equipment: draft.equipment.map(\.rawValue).sorted(),
            sessionLengthMin: draft.sessionLengthMin,
            limitations: draft.limitations.isEmpty ? nil : draft.limitations,
            customGoal: draft.customGoalText.isEmpty ? nil : String(draft.customGoalText.prefix(300)),
            bodyGoal: draft.bodyGoal.rawValue, weeklyRatePctBw: draft.weeklyRatePctBw,
            activityJob: draft.activityJob.rawValue, dailySteps: draft.dailySteps,
            ageYears: draft.ageYears, sex: draft.sex.rawValue
        )
        var note: String?
        var response: AiProgramClient.ProgramResponse?
        do {
            response = try await AiProgramClient().generate(request: request)
        } catch AiAuthError.signedOut {
            note = AiAuthError.signedOut.localizedDescription
        } catch {
            note = "AI unavailable — built your program from the starter template."
        }
        // The AI program is stored as designed (its names, all 6 weeks); the template is only the offline fallback.
        let built = response.flatMap {
            ProgramBuilder.build(from: $0, owned: draft.equipment, goal: draft.goal,
                                 daysPerWeek: draft.days, sessionLengthMin: draft.sessionLengthMin)
        }
        if response != nil && built == nil { note = "AI program was unusable — built your program from the starter template." }
        ProgramStore.replaceProgram(
            with: built ?? ProgramTemplate.buildProgram(owned: draft.equipment, goal: draft.goal, daysPerWeek: draft.days),
            in: context
        )
        UserDefaults.standard.set(true, forKey: ProgramPreviewSheet.pendingKey) // show the program before it starts
        return note
    }

    static func trainedToday(profile: Profile, in context: ModelContext, now: Date = .now) -> Bool {
        let start = NutritionDays.calendar(profile.timeZone).startOfDay(for: now)
        let today = FetchDescriptor<WorkoutLog>(predicate: #Predicate { $0.startedAt >= start })
        return ((try? context.fetchCount(today)) ?? 0) > 0
    }

    /// Replaces the active program. Workout history, PRs and food logs are kept; only planned sessions are removed.
    static func replaceProgram(with draft: OnboardingDraft, profile: Profile, in context: ModelContext) async -> String? {
        try? context.delete(model: TrainingProgram.self)
        try? context.delete(model: PlannedExercise.self)
        profile.goal = draft.goal
        profile.bodyGoal = draft.bodyGoal
        profile.weeklyRatePctBw = draft.weeklyRatePctBw
        profile.daysPerWeek = draft.days
        profile.sessionLengthMin = draft.sessionLengthMin
        profile.experience = draft.experience
        profile.limitations = draft.limitations
        profile.customGoalText = String(draft.customGoalText.prefix(300))
        profile.equipmentRaw = draft.equipment.map(\.rawValue).sorted()
        // A workout already done today counts as the new program's first session, so the lifter picks up
        // where they left off instead of repeating day 1 (tester request, 17 Dec).
        profile.completedSessions = trainedToday(profile: profile, in: context) ? 1 : 0
        let tdee = draft.computedTdee()
        profile.kcalTarget = tdee.targetKcal
        profile.proteinTargetG = tdee.proteinG
        profile.carbsTargetG = tdee.carbsG
        profile.fatTargetG = tdee.fatG
        profile.updatedAt = .now
        let note = await generate(draft: draft, profile: profile, in: context)
        ScheduleStore.shared.startProgram(profile: profile, trainedToday: profile.completedSessions == 1)
        try? context.save()
        Task { await AuthManager.shared.syncNow(in: context) }
        return note
    }
}
