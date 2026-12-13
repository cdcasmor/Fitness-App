import DesignSystem
import SwiftData
import SwiftUI

struct EditProfileView: View {
    @Bindable var profile: Profile
    @State private var height = ""
    @State private var weight = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s12) {
                MonoHeading(text: "Profile")
                MonoField(label: "NAME", text: $profile.displayName)
                MonoLabel(text: "DATE OF BIRTH")
                DatePicker("", selection: $profile.dob, in: ...Date.now, displayedComponents: .date)
                    .labelsHidden().colorScheme(.dark)
                MonoLabel(text: "SEX")
                HStack(spacing: MonoSpacing.s8) {
                    ForEach(Sex.allCases, id: \.self) { s in
                        ChoiceTile(title: s == .unspecified ? "PREFER NOT" : s.rawValue.uppercased(),
                                   selected: profile.sex == s) { profile.sex = s }
                    }
                }
                MonoField(label: "HEIGHT (CM)", text: $height, keyboard: .decimalPad)
                MonoField(label: "WEIGHT (KG)", text: $weight, keyboard: .decimalPad)
            }
            .padding(MonoSpacing.s16)
        }
        .monoScreen()
        .onAppear {
            height = profile.heightCm > 0 ? Format.kg(profile.heightCm) : ""
            weight = profile.weightKg > 0 ? Format.kg(profile.weightKg) : ""
        }
        .onDisappear {
            profile.heightCm = Double(height.replacingOccurrences(of: ",", with: ".")) ?? profile.heightCm
            profile.weightKg = Double(weight.replacingOccurrences(of: ",", with: ".")) ?? profile.weightKg
        }
    }
}

struct TrainingSettingsView: View {
    @Bindable var profile: Profile
    @Environment(\.modelContext) private var context
    @Query private var planned: [PlannedExercise]
    @State private var confirmRebuild = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s12) {
                MonoHeading(text: "Training")
                MonoLabel(text: "GOAL")
                ForEach(Goal.allCases, id: \.self) { g in
                    ChoiceTile(title: g.label, selected: profile.goal == g) { profile.goal = g }
                }
                MonoLabel(text: "EXPERIENCE (CHANGES PROGRESSION STEP SIZE)")
                ForEach(Experience.allCases, id: \.self) { e in
                    ChoiceTile(title: e.label, selected: profile.experience == e) { profile.experience = e }
                }
                MonoLabel(text: "DAYS PER WEEK")
                HStack(spacing: MonoSpacing.s8) {
                    ForEach(3...6, id: \.self) { d in
                        ChoiceTile(title: "\(d)", selected: profile.daysPerWeek == d) { profile.daysPerWeek = d }
                    }
                }
                MonoLabel(text: "EQUIPMENT")
                ForEach(Equipment.allCases, id: \.self) { e in
                    ChoiceTile(title: e.label, selected: profile.ownedEquipment.contains(e)) { toggle(e) }
                }
                SecondaryButton(title: "Rebuild program for this equipment") { confirmRebuild = true }
                MonoLabel(text: "Rebuilding resets exercise targets; your workout history stays.")
            }
            .padding(MonoSpacing.s16)
        }
        .monoScreen()
        .confirmationDialog("Rebuild your program? Current targets are replaced.", isPresented: $confirmRebuild,
                            titleVisibility: .visible) {
            Button("Rebuild", role: .destructive) { rebuild() }
        }
    }

    private func toggle(_ e: Equipment) {
        var set = profile.ownedEquipment
        if set.contains(e) { if set.count > 1 { set.remove(e) } } else { set.insert(e) }
        profile.equipmentRaw = set.map(\.rawValue)
    }

    private func rebuild() {
        planned.forEach { context.delete($0) }
        ProgramTemplate.build(owned: profile.ownedEquipment).forEach { context.insert($0) }
        try? context.save()
    }
}
