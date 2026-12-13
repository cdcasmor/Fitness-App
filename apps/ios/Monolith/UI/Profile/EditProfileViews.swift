import DesignSystem
import SwiftData
import SwiftUI

/// P2: Edit Profile & Biometrics with Stitch-styled 0 px DOB field (replaces rounded iOS pill).
struct EditProfileView: View {
    @Bindable var profile: Profile
    @State private var height = ""
    @State private var weight = ""
    @State private var showDobPicker = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                    MonoLabel(text: "PROFILE // BIOMETRICS", color: MonoColor.primary)
                    MonoHeading(text: "Edit profile", size: MonoTypeSize.display2)
                }

                MonoField(label: "NAME", text: $profile.displayName)

                VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                    HStack {
                        MonoLabel(text: "DATE OF BIRTH", color: MonoColor.secondary)
                        Spacer()
                        MonoLabel(text: "DOB_FIELD", color: MonoColor.secondary)
                    }
                    Button { showDobPicker.toggle() } label: {
                        HStack {
                            Text(ProfileFormatting.dobFieldLabel(profile.dob))
                                .font(MonoFont.mono(MonoTypeSize.body))
                                .foregroundStyle(MonoColor.textPrimary)
                            Spacer()
                            Image(systemName: showDobPicker ? "chevron.up" : "calendar")
                                .font(.system(size: MonoTypeSize.label1, weight: .semibold))
                                .foregroundStyle(MonoColor.primary)
                        }
                        .padding(MonoSpacing.s12)
                        .background(MonoColor.surfaceHigh)
                        .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
                        .overlay(alignment: .bottom) {
                            if showDobPicker { Rectangle().fill(MonoColor.primary).frame(height: 2) }
                        }
                    }
                    .buttonStyle(.plain)

                    if showDobPicker {
                        DatePicker("", selection: $profile.dob, in: ...Date.now, displayedComponents: .date)
                            .labelsHidden()
                            .datePickerStyle(.wheel)
                            .colorScheme(.dark)
                            .frame(maxWidth: .infinity)
                            .background(MonoColor.surfaceLow)
                            .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
                    }
                }

                VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                    MonoLabel(text: "SEX", color: MonoColor.secondary)
                    HStack(spacing: MonoSpacing.s8) {
                        ForEach(Sex.allCases, id: \.self) { sex in
                            ChoiceTile(
                                title: sex == .unspecified ? "PREFER NOT" : sex.rawValue.uppercased(),
                                selected: profile.sex == sex
                            ) { profile.sex = sex }
                        }
                    }
                }

                MonoField(label: "HEIGHT (CM)", text: $height, keyboard: .decimalPad)
                MonoField(label: "WEIGHT (KG)", text: $weight, keyboard: .decimalPad)
            }
            .padding(MonoSpacing.s16)
        }
        .monoScreen()
        .toolbarBackground(MonoColor.bgBase, for: .navigationBar)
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

/// Training settings: goal, experience, weekly days, owned equipment, and block rebuild.
struct TrainingSettingsView: View {
    @Bindable var profile: Profile
    @Environment(\.modelContext) private var context
    @Query private var planned: [PlannedExercise]
    @State private var confirmRebuild = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                    MonoLabel(text: "SYSTEM // TRAINING", color: MonoColor.primary)
                    MonoHeading(text: "Training", size: MonoTypeSize.display2)
                }

                MonoLabel(text: "01. GOAL", color: MonoColor.secondary)
                ForEach(Goal.allCases, id: \.self) { goal in
                    ChoiceTile(title: goal.label, selected: profile.goal == goal) { profile.goal = goal }
                }

                MonoLabel(text: "02. EXPERIENCE (SETS PROGRESSION STEP)", color: MonoColor.secondary)
                ForEach(Experience.allCases, id: \.self) { exp in
                    ChoiceTile(title: exp.label, selected: profile.experience == exp) { profile.experience = exp }
                }

                MonoLabel(text: "03. DAYS PER WEEK", color: MonoColor.secondary)
                HStack(spacing: MonoSpacing.s8) {
                    ForEach(3...6, id: \.self) { d in
                        ChoiceTile(title: "\(d)D", selected: profile.daysPerWeek == d) { profile.daysPerWeek = d }
                    }
                }

                MonoLabel(text: "04. EQUIPMENT", color: MonoColor.secondary)
                ForEach(Equipment.allCases, id: \.self) { eq in
                    ChoiceTile(title: eq.label, selected: profile.ownedEquipment.contains(eq)) { toggle(eq) }
                }

                SecondaryButton(title: "Rebuild program for this equipment") { confirmRebuild = true }
                Text("Rebuilding resets exercise targets; your workout history stays intact.")
                    .font(MonoFont.body(MonoTypeSize.label1))
                    .foregroundStyle(MonoColor.secondary)
            }
            .padding(MonoSpacing.s16)
        }
        .monoScreen()
        .toolbarBackground(MonoColor.bgBase, for: .navigationBar)
        .confirmationDialog("Rebuild your program? Current targets are replaced.", isPresented: $confirmRebuild,
                            titleVisibility: .visible) {
            Button("Rebuild", role: .destructive) { rebuild() }
        }
    }

    private func toggle(_ eq: Equipment) {
        var set = profile.ownedEquipment
        if set.contains(eq) { if set.count > 1 { set.remove(eq) } } else { set.insert(eq) }
        profile.equipmentRaw = set.map(\.rawValue)
    }

    private func rebuild() {
        planned.forEach { context.delete($0) }
        ProgramTemplate.build(owned: profile.ownedEquipment).forEach { context.insert($0) }
        try? context.save()
    }
}
