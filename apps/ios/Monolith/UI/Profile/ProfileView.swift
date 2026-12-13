import DesignSystem
import SwiftData
import SwiftUI

/// Profile + settings (F-17). Everything from onboarding is editable here.
struct ProfileView: View {
    @Bindable var profile: Profile
    @Environment(\.modelContext) private var context
    @State private var confirmReset = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s12) {
                MonoLabel(text: "SYSTEM // PROFILE", color: MonoColor.primary)
                MonoHeading(text: profile.displayName.isEmpty ? "Athlete" : profile.displayName, size: MonoTypeSize.display2)
                MonoLabel(text: "\(profile.experience.label) · \(profile.goal.label)")
                section("ATHLETE")
                link("Edit profile & biometrics") { EditProfileView(profile: profile) }
                link("Training: goal, experience, days, equipment") { TrainingSettingsView(profile: profile) }
                link("Time zone · \(profile.timezoneId)") {
                    ScrollView { TimeZoneStep(timezoneId: $profile.timezoneId).padding(MonoSpacing.s16) }.monoScreen()
                }
                link("Workout history") { HistoryView() }
                section("PREFERENCES")
                HStack(spacing: MonoSpacing.s8) {
                    ChoiceTile(title: "KG", selected: profile.units == .metric) { profile.units = .metric }
                    ChoiceTile(title: "LB", selected: profile.units == .imperial) { profile.units = .imperial }
                }
                toggle("Pre-workout soreness check", $profile.sorenessCheck)
                toggle("Mandatory body-comp check-ins (M6)", $profile.checkinsMandatory)
                section("COMING")
                ComingCard(title: "APPLE HEALTH", detail: "HRV, sleep, weight and workouts sync.", milestone: "M5")
                ComingCard(title: "ACCOUNT & SUBSCRIPTION", detail: "Sign in with Apple, cloud backup, data export.", milestone: "M7")
                section("DATA")
                Button("RESET ALL DATA") { confirmReset = true }
                    .font(MonoFont.mono()).foregroundStyle(MonoColor.tertiary)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
                MonoLabel(text: AppInfo.buildLabel)
            }
            .padding(MonoSpacing.s16)
        }
        .monoScreen()
        .confirmationDialog("Delete your profile, program, workouts and food log from this phone? This can't be undone.",
                            isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Delete everything", role: .destructive) { resetAll() }
        }
    }

    private func section(_ t: String) -> some View {
        MonoLabel(text: t, color: MonoColor.primary).padding(.top, MonoSpacing.s8)
    }

    private func link<D: View>(_ title: String, @ViewBuilder _ dest: @escaping () -> D) -> some View {
        NavigationLink {
            dest()
        } label: {
            HStack {
                Text(title.uppercased()).font(MonoFont.mono()).foregroundStyle(MonoColor.textPrimary)
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(MonoColor.secondary)
            }
            .padding(MonoSpacing.s12).background(MonoColor.surface)
        }
    }

    private func toggle(_ title: String, _ value: Binding<Bool>) -> some View {
        Toggle(isOn: value) {
            Text(title.uppercased()).font(MonoFont.mono()).foregroundStyle(MonoColor.textPrimary)
        }
        .tint(MonoColor.primary).padding(MonoSpacing.s12).background(MonoColor.surface)
    }

    private func resetAll() {
        try? context.delete(model: PlannedExercise.self)
        try? context.delete(model: WorkoutLog.self)
        try? context.delete(model: FoodEntry.self)
        try? context.delete(model: Profile.self)
        try? context.save()
    }
}

struct HistoryView: View {
    @Query(sort: \WorkoutLog.endedAt, order: .reverse) private var logs: [WorkoutLog]
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                MonoHeading(text: "History")
                if logs.isEmpty { Text("No workouts yet.").font(MonoFont.body()).foregroundStyle(MonoColor.secondary) }
                ForEach(logs) { log in
                    NavigationLink { WorkoutLogDetailView(log: log) } label: { LogRow(log: log) }
                }
            }
            .padding(MonoSpacing.s16)
        }
        .monoScreen()
    }
}
