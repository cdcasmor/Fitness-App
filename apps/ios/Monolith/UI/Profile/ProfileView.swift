import DesignSystem
import SwiftData
import SwiftUI

/// Profile & Settings (`settings/screen.png`, F-17, P1–P3): grouped settings sections,
/// native iOS switch toggles tinted with primary lime, red-muted delete action, no version footer.
struct ProfileView: View {
    @Bindable var profile: Profile
    @Environment(\.modelContext) private var context
    @State private var confirmReset = false
    @State private var confirmSignOut = false
    @State private var infoModal: SettingsInfoModal?
    @State private var auth = AuthManager.shared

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
                    NavigationLink { LifestyleSettingsView(profile: profile) } label: {
                        SettingsRowLabel(title: "Lifestyle & activity", value: profile.activityJob.label.uppercased())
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
                    SettingsRowDivider()
                    NavigationLink { BodyCompHistoryView() } label: {
                        SettingsRowLabel(title: "Body-comp history")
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
                                .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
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
                    SettingsToggleRow(title: "Mandatory body-comp check-ins", isOn: $profile.checkinsMandatory)
                    SettingsRowDivider()
                    SettingsToggleRow(title: "Pre-workout soreness check", isOn: $profile.sorenessCheck)
                }

                RemindersSettingsSection(daysPerWeek: profile.daysPerWeek)

                SettingsSectionBox(title: "HEALTH") {
                    NavigationLink { WearableSettingsView() } label: {
                        SettingsRowLabel(title: "Wearable & Apple Health", value: Wearable.current.title, valueColor: MonoColor.primary)
                    }.buttonStyle(.plain)
                }

                SettingsSectionBox(title: "SUBSCRIPTION") {
                    Button { infoModal = .subscription } label: {
                        SettingsRowLabel(title: "MONOLITH PRO", value: "Manage")
                    }
                    .buttonStyle(.plain)
                }

                SettingsSectionBox(title: "DATA") {
                    NavigationLink { TermsView() } label: { SettingsRowLabel(title: "Terms & conditions") }
                        .buttonStyle(.plain)
                    SettingsRowDivider()
                    Button { infoModal = .exportData } label: {
                        SettingsRowLabel(title: "Export my data")
                    }
                    .buttonStyle(.plain)
                    SettingsRowDivider()
                    if auth.isSignedIn {
                        Button { confirmSignOut = true } label: {
                            SettingsRowLabel(title: "Sign out", value: auth.session?.email ?? "")
                        }
                        .buttonStyle(.plain)
                        SettingsRowDivider()
                    }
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
        .confirmationDialog("Delete your account, cloud data, and local history? This can't be undone.",
                            isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Delete everything", role: .destructive) { resetAll() }
        }
        .confirmationDialog("Sign out? Your workouts and history stay on this phone.",
                            isPresented: $confirmSignOut, titleVisibility: .visible) {
            Button("Sign out", role: .destructive) {
                Task { await auth.signOutKeepingLocal() }
            }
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
        Task {
            try? await auth.deleteAccountAndClearLocal(in: context)
        }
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
