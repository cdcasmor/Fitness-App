import Foundation
import Testing
@testable import Monolith

@Suite("U2 Onboarding Goals, Google Prefill & TDEE Safeguards")
struct TdeeCalculatorTests {
    private func baseInput(
        weightKg: Double = 80,
        heightCm: Double = 180,
        ageYears: Int = 30,
        sex: Sex = .male,
        job: JobActivity = .desk,
        steps: Int = 7500,
        days: Int = 4,
        sessionMin: Int = 60,
        experience: Experience = .intermediate,
        bodyGoal: BodyGoal = .maintain,
        rate: Double = 0.0
    ) -> TdeeInput {
        TdeeInput(
            weightKg: weightKg, heightCm: heightCm, ageYears: ageYears, sex: sex,
            jobActivity: job, dailySteps: steps, trainingDaysPerWeek: days,
            sessionLengthMin: sessionMin, experience: experience,
            bodyGoal: bodyGoal, weeklyRatePctBw: rate
        )
    }

    @Test("Mifflin-St Jeor BMR, TDEE, and macro bounds (protein 1.6-2.2 g/kg, fat >= 0.6 g/kg)")
    func mifflinStJeorAndMacrosAreDeterministicAndInRange() {
        let male = TdeeCalculator.calculate(baseInput(weightKg: 80, heightCm: 180, ageYears: 30, sex: .male))
        // Male BMR = 10*80 + 6.25*180 - 5*30 + 5 = 800 + 1125 - 150 + 5 = 1780
        #expect(male.bmrKcal == 1780)
        #expect(male.tdeeKcal > male.bmrKcal)
        #expect(male.targetKcal == male.tdeeKcal)
        #expect(male.safeguards.isEmpty)
        let pPerKg = Double(male.proteinG) / 80.0
        let fPerKg = Double(male.fatG) / 80.0
        #expect(pPerKg >= 1.6 && pPerKg <= 2.2)
        #expect(fPerKg >= 0.6)
        #expect(male.carbsG > 0)

        let female = TdeeCalculator.calculate(baseInput(weightKg: 60, heightCm: 165, ageYears: 28, sex: .female))
        // Female BMR = 600 + 1031.25 - 140 - 161 = 1330.25 -> 1330
        #expect(female.bmrKcal == 1330)
    }

    @Test("Safeguard: weight loss > 1% BW/wk warns")
    func excessiveWeightLossWarns() {
        let res = TdeeCalculator.calculate(baseInput(bodyGoal: .cut, rate: -1.25))
        #expect(res.safeguards.contains { $0.code == .excessiveWeightLoss && $0.severity == .warn })
    }

    @Test("Safeguard: surplus > 0.5% BW/wk warns for non-beginners but allowed for beginners")
    func surplusAboveHalfPercentWarnsNonBeginnersOnly() {
        let inter = TdeeCalculator.calculate(baseInput(experience: .intermediate, bodyGoal: .bulk, rate: 0.75))
        #expect(inter.safeguards.contains { $0.code == .excessiveSurplusNonBeginner })

        let beg = TdeeCalculator.calculate(baseInput(experience: .beginner, bodyGoal: .bulk, rate: 0.75))
        #expect(!beg.safeguards.contains { $0.code == .excessiveSurplusNonBeginner })
    }

    @Test("Safeguard: bulk with deficit or cut with surplus is blocked")
    func goalRateContradictionsBlock() {
        let bulkDeficit = TdeeCalculator.calculate(baseInput(bodyGoal: .bulk, rate: -0.5))
        #expect(bulkDeficit.hasBlocker)
        #expect(bulkDeficit.safeguards.contains { $0.code == .goalRateMismatch && $0.severity == .block })

        let cutSurplus = TdeeCalculator.calculate(baseInput(bodyGoal: .cut, rate: 0.25))
        #expect(cutSurplus.hasBlocker)
        #expect(cutSurplus.safeguards.contains { $0.code == .goalRateMismatch && $0.severity == .block })
    }

    @Test("Safeguard: safe calorie floor enforces max(BMR, 1200 women / 1500 men)")
    func calorieFloorProtectsMenAndWomen() {
        let smallWoman = TdeeCalculator.calculate(baseInput(
            weightKg: 48, heightCm: 155, ageYears: 40, sex: .female,
            job: .desk, steps: 3000, days: 2, sessionMin: 30, bodyGoal: .cut, rate: -1.25
        ))
        #expect(smallWoman.safeFloorKcal == max(smallWoman.bmrKcal, 1200))
        #expect(smallWoman.targetKcal >= max(smallWoman.bmrKcal, 1200))
        #expect(smallWoman.safeguards.contains { $0.code == .belowSafeFloor })

        let man = TdeeCalculator.calculate(baseInput(
            weightKg: 60, heightCm: 165, ageYears: 45, sex: .male,
            job: .desk, steps: 3000, days: 1, sessionMin: 30, bodyGoal: .cut, rate: -1.5
        ))
        #expect(man.safeFloorKcal == max(man.bmrKcal, 1500))
        #expect(man.targetKcal >= max(man.bmrKcal, 1500))
        #expect(man.safeguards.contains { $0.code == .belowSafeFloor })
    }

    @Test("Safeguard: recomp blocked outside maintenance ±10%")
    func recompRestrictedToMaintenanceBand() {
        let ok = TdeeCalculator.calculate(baseInput(bodyGoal: .recomp, rate: 0.0))
        #expect(!ok.hasBlocker)

        let tooExtreme = TdeeCalculator.calculate(baseInput(bodyGoal: .recomp, rate: -0.75))
        #expect(tooExtreme.hasBlocker)
        #expect(tooExtreme.safeguards.contains { $0.code == .recompOutsideMaintenance })
    }

    @Test("Region default units: UK defaults metric, US defaults imperial; Google prefill keeps edits")
    func regionUnitsAndGooglePrefillWork() {
        #expect(TdeeCalculator.defaultUnits(for: Locale(identifier: "en_GB")) == .metric)
        #expect(TdeeCalculator.defaultUnits(for: Locale(identifier: "en_US")) == .imperial)

        let draft = OnboardingDraft()
        let session = AuthSession(
            accessToken: "tok", refreshToken: "ref", userId: "test-user-1",
            email: "athlete@example.com", expiresAt: nil,
            fullName: "Test Athlete", avatarURL: "https://example.com/avatar.png"
        )
        draft.prefill(from: session)
        #expect(draft.displayName == "Test Athlete")
        #expect(draft.email == "athlete@example.com")
        #expect(draft.avatarURL == "https://example.com/avatar.png")

        // User edits name; re-prefill does not clobber edit
        draft.displayName = "Edited Name"
        draft.prefill(from: session)
        #expect(draft.displayName == "Edited Name")

        // Programming goal stays separate from body goal
        draft.bodyGoal = .cut
        draft.goal = .strength
        let profile = draft.makeProfile()
        #expect(profile.bodyGoal == .cut)
        #expect(profile.goal == .strength)
        #expect(profile.kcalTarget > 0)
    }
}
