import DesignSystem
import SwiftData
import SwiftUI

struct ProfileStep: View {
    @Bindable var draft: OnboardingDraft
    let next: () -> Void
    var body: some View {
        StepShell(index: 1, title: "Start your profile", next: "Continue", enabled: draft.isAdult, action: next) {
            MonoField(label: "NAME (OPTIONAL)", text: $draft.displayName)
            MonoLabel(text: "DATE OF BIRTH")
            DatePicker("", selection: $draft.dob, in: ...Date.now, displayedComponents: .date)
                .labelsHidden().datePickerStyle(.compact).colorScheme(.dark)
            if !draft.isAdult {
                MonoLabel(text: "MONOLITH IS FOR ATHLETES 18 AND OVER.", color: MonoColor.tertiary)
            }
            MonoLabel(text: "SEX (USED FOR ENERGY ESTIMATES)")
            HStack(spacing: MonoSpacing.s8) {
                ForEach(Sex.allCases, id: \.self) { s in
                    ChoiceTile(title: s == .unspecified ? "PREFER NOT" : s.rawValue.uppercased(),
                               selected: draft.sex == s) { draft.sex = s }
                }
            }
        }
    }
}

struct BodyStep: View {
    @Bindable var draft: OnboardingDraft
    let next: () -> Void
    var body: some View {
        StepShell(index: 2, title: "Biometrics", next: "Continue", enabled: true, action: next) {
            HStack(spacing: MonoSpacing.s8) {
                ChoiceTile(title: "KG / CM", selected: draft.units == .metric) { draft.units = .metric }
                ChoiceTile(title: "LB / IN", selected: draft.units == .imperial) { draft.units = .imperial }
            }
            MonoField(label: "HEIGHT (CM)", text: $draft.heightCm, keyboard: .decimalPad)
            MonoField(label: "WEIGHT (KG)", text: $draft.weightKg, keyboard: .decimalPad)
            MonoLabel(text: "Stored in kg/cm. Imperial display arrives with M2 polish; Apple Health sync with M5.")
        }
    }
}

struct GoalStep: View {
    @Bindable var draft: OnboardingDraft
    let next: () -> Void
    var body: some View {
        StepShell(index: 3, title: "Your objective", next: "Continue", enabled: true, action: next) {
            ForEach(Goal.allCases, id: \.self) { g in
                ChoiceTile(title: "\(g.label)\n\(g.blurb)", selected: draft.goal == g) { draft.goal = g }
            }
        }
    }
}

struct AthleteStep: View {
    @Bindable var draft: OnboardingDraft
    let next: () -> Void
    var body: some View {
        StepShell(index: 4, title: "Your starting point", next: "Continue", enabled: true, action: next) {
            MonoLabel(text: "TRAINING EXPERIENCE")
            ForEach(Experience.allCases, id: \.self) { e in
                ChoiceTile(title: e.label, selected: draft.experience == e) { draft.experience = e }
            }
            MonoLabel(text: "WEEKLY COMMITMENT")
            HStack(spacing: MonoSpacing.s8) {
                ForEach(3...6, id: \.self) { d in
                    ChoiceTile(title: "\(d) DAYS", selected: draft.days == d) { draft.days = d }
                }
            }
            MonoField(label: "WEEKLY RUNNING (KM, OPTIONAL)", text: $draft.mileageKm, keyboard: .numberPad)
            MonoField(label: "INJURIES & LIMITATIONS (OPTIONAL)", text: $draft.limitations)
        }
    }
}

struct EquipmentStep: View {
    @Bindable var draft: OnboardingDraft
    let next: () -> Void
    var body: some View {
        StepShell(index: 5, title: "Your equipment", next: "Continue", enabled: !draft.equipment.isEmpty, action: next) {
            ForEach(Equipment.allCases, id: \.self) { e in
                ChoiceTile(title: e.label, selected: draft.equipment.contains(e)) {
                    if draft.equipment.contains(e) { draft.equipment.remove(e) } else { draft.equipment.insert(e) }
                }
            }
        }
    }
}

struct ReviewStep: View {
    @Environment(\.modelContext) private var context
    let draft: OnboardingDraft
    var body: some View {
        StepShell(index: 7, title: "Review", next: "Generate my program", enabled: draft.isAdult, action: create) {
            row("NAME", draft.displayName.isEmpty ? "—" : draft.displayName)
            row("GOAL", draft.goal.label)
            row("EXPERIENCE", draft.experience.label)
            row("DAYS / WEEK", "\(draft.days)")
            row("EQUIPMENT", draft.equipment.map(\.label).sorted().joined(separator: ", "))
            row("TIME ZONE", draft.timezoneId)
            MonoLabel(text: "Tap back to change anything. You can edit all of this later in Profile.")
        }
    }

    private func row(_ k: String, _ v: String) -> some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s4) {
            MonoLabel(text: k)
            Text(v).font(MonoFont.body()).foregroundStyle(MonoColor.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading).monoCard()
    }

    private func create() {
        let profile = draft.makeProfile()
        context.insert(profile)
        ProgramTemplate.build(owned: draft.equipment).forEach { context.insert($0) }
        try? context.save()
    }
}
