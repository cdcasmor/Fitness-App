import DesignSystem
import SwiftData
import SwiftUI

/// Profile & Settings (`settings/screen.png`, F-17, P1–P3): grouped Stitch settings sections,
/// square lime toggles, red-muted delete action, no version footer. Preserves glass tab bar & back nav.
struct ProfileView: View {
    @Bindable var profile: Profile
    @Environment(\.modelContext) private var context
    @State private var confirmReset = false
    @State private var infoModal: SettingsInfoModal?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s24) {
                SettingsSectionBox(title: "PROFILE") {
                    NavigationLink { EditProfileView(profile: profile) } label: {
                        SettingsRowLabel(
                            title: "Athlete & biometrics",
                            value: profile.displayName.isEmpty ? "EDIT" : profile.displayName.uppercased()
                        )
                    }
                    .buttonStyle(.plain)
                    SettingsRowDivider()
                    NavigationLink { TrainingSettingsView(profile: profile) } label: {
                        SettingsRowLabel(title: "Experience", value: ProfileFormatting.experienceShort(profile.experience))
                    }
                    .buttonStyle(.plain)
                    SettingsRowDivider()
                    NavigationLink { TrainingSettingsView(profile: profile) } label: {
                        SettingsRowLabel(title: "Days per week", value: "\(profile.daysPerWeek)")
                    }
                    .buttonStyle(.plain)
                    SettingsRowDivider()
                    NavigationLink { TrainingSettingsView(profile: profile) } label: {
                        SettingsRowLabel(title: "Equipment", value: ProfileFormatting.equipmentSummary(profile.ownedEquipment.count))
                    }
                    .buttonStyle(.plain)
                    SettingsRowDivider()
                    NavigationLink { HistoryView() } label: {
                        SettingsRowLabel(title: "Workout history")
                    }
                    .buttonStyle(.plain)
                }

                SettingsSectionBox(title: "TIME ZONE") {
                    NavigationLink {
                        ScrollView { TimeZoneStep(timezoneId: $profile.timezoneId).padding(MonoSpacing.s16) }
                            .monoScreen()
                            .toolbarBackground(MonoColor.bgBase, for: .navigationBar)
                    } label: {
                        HStack {
                            Text(profile.timezoneId)
                                .font(MonoFont.mono(MonoTypeSize.body))
                                .foregroundStyle(MonoColor.textPrimary)
                            Spacer()
                            Text("CHANGE")
                                .font(MonoFont.mono(MonoTypeSize.label2))
                                .foregroundStyle(MonoColor.textPrimary)
                                .padding(.horizontal, MonoSpacing.s12)
                                .padding(.vertical, MonoSpacing.s8)
                                .background(MonoColor.surfaceContainer)
                                .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
                        }
                        .padding(.horizontal, MonoSpacing.s16)
                        .padding(.vertical, MonoSpacing.s12)
                    }
                    .buttonStyle(.plain)
                }

                VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                    Text("UNITS")
                        .font(MonoFont.mono(MonoTypeSize.label2))
                        .tracking(1.4)
                        .foregroundStyle(MonoColor.secondary)
                    SettingsUnitsBar(units: $profile.units)
                }

                SettingsSectionBox(title: "CHECK-INS") {
                    SquareLimeToggleRow(title: "Mandatory body-comp check-ins", isOn: $profile.checkinsMandatory)
                    SettingsRowDivider()
                    SquareLimeToggleRow(title: "Pre-workout soreness check", isOn: $profile.sorenessCheck)
                }

                SettingsSectionBox(title: "HEALTH") {
                    Button { infoModal = .appleHealth } label: {
                        SettingsRowLabel(title: "Apple Health", value: "Not connected", valueColor: MonoColor.primary)
                    }
                    .buttonStyle(.plain)
                }

                SettingsSectionBox(title: "SUBSCRIPTION") {
                    Button { infoModal = .subscription } label: {
                        SettingsRowLabel(title: "MONOLITH PRO", value: "Manage")
                    }
                    .buttonStyle(.plain)
                }

                SettingsSectionBox(title: "DATA") {
                    Button { infoModal = .exportData } label: {
                        SettingsRowLabel(title: "Export my data")
                    }
                    .buttonStyle(.plain)
                    SettingsRowDivider()
                    Button { confirmReset = true } label: {
                        HStack {
                            Text("Delete account & local data")
                                .font(MonoFont.body())
                                .foregroundStyle(Color.red.opacity(0.85))
                            Spacer()
                        }
                        .padding(.horizontal, MonoSpacing.s16)
                        .padding(.vertical, MonoSpacing.s12)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(MonoSpacing.s16)
        }
        .safeAreaInset(edge: .top, spacing: 0) { SettingsTopBar() }
        .monoScreen()
        .toolbar(.hidden, for: .navigationBar)
        .confirmationDialog("Delete your profile, program, workouts and food log from this phone? This can't be undone.",
                            isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Delete everything", role: .destructive) { resetAll() }
        }
        .sheet(item: $infoModal) { modal in
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                MonoLabel(text: modal.tag, color: MonoColor.primary)
                MonoHeading(text: modal.title, size: MonoTypeSize.display3)
                Text(modal.detail).font(MonoFont.body()).foregroundStyle(MonoColor.secondary)
                Spacer()
                PrimaryButton(title: "Done") { infoModal = nil }
            }
            .padding(MonoSpacing.s24)
            .monoScreen()
            .presentationDetents([.fraction(0.42)])
        }
    }

    private func resetAll() {
        try? context.delete(model: PlannedExercise.self)
        try? context.delete(model: WorkoutLog.self)
        try? context.delete(model: FoodEntry.self)
        try? context.delete(model: Profile.self)
        try? context.save()
    }
}

private enum SettingsInfoModal: String, Identifiable {
    case appleHealth, subscription, exportData
    var id: String { rawValue }
    var tag: String {
        switch self {
        case .appleHealth: "Apple Health"
        case .subscription: "Subscription"
        case .exportData: "Data export"
        }
    }
    var title: String {
        switch self {
        case .appleHealth: "Apple Health"
        case .subscription: "MONOLITH PRO"
        case .exportData: "Export My Data"
        }
    }
    var detail: String {
        switch self {
        case .appleHealth: "HRV, sleep, resting heart rate, and workout history will connect via Apple Health in an upcoming update."
        case .subscription: "Sign in with Apple, cloud backup, and subscription management are coming soon."
        case .exportData: "Full JSON and CSV export of your workouts, targets, and food logs is coming soon."
        }
    }
}

struct HistoryView: View {
    @Query(sort: \WorkoutLog.endedAt, order: .reverse) private var logs: [WorkoutLog]
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s12) {
                MonoLabel(text: "Workout archive", color: MonoColor.primary)
                MonoHeading(text: "History", size: MonoTypeSize.display2)
                if logs.isEmpty {
                    Text("No workouts logged yet.")
                        .font(MonoFont.body())
                        .foregroundStyle(MonoColor.secondary)
                }
                ForEach(logs) { log in
                    NavigationLink { WorkoutLogDetailView(log: log) } label: { LogRow(log: log) }
                        .buttonStyle(.plain)
                }
            }
            .padding(MonoSpacing.s16)
        }
        .monoScreen()
        .toolbarBackground(MonoColor.bgBase, for: .navigationBar)
    }
}
