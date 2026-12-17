import DesignSystem
import SwiftUI

/// Profile → Wearable & Health (D-57): pick the wearable, connect Apple Health, Fitbit setup steps.
struct WearableSettingsView: View {
    @State private var wearable = Wearable.current
    @State private var connected = HealthService.shared.isConnected

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                MonoHeading(text: "Wearable", size: MonoTypeSize.display2)
                VStack(spacing: MonoSpacing.s8) {
                    ForEach(Wearable.allCases) { option in
                        Button { wearable = option; Wearable.current = option } label: {
                            HStack {
                                Text(option.title).font(MonoFont.body()).foregroundStyle(MonoColor.textPrimary)
                                Spacer()
                                Image(systemName: wearable == option ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(wearable == option ? MonoColor.primary : MonoColor.secondary)
                            }
                            .padding(MonoSpacing.s12)
                            .background(MonoColor.surfaceContainer,
                                        in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(wearable == option ? .isSelected : [])
                    }
                }

                MonoLabel(text: "APPLE HEALTH", color: MonoColor.primary)
                Text(connected ? "Connected. Readiness, steps and workout heart rate come from Apple Health."
                     : "Not connected. Readiness and workout stats need Apple Health.")
                    .font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
                if !connected {
                    PrimaryButton(title: "Connect Apple Health") {
                        Task {
                            await HealthService.shared.connect()
                            connected = HealthService.shared.isConnected
                        }
                    }
                }

                if wearable == .fitbit { fitbitSteps }
                if wearable == .appleWatch {
                    Text("Starting a workout on your iPhone starts it on your Apple Watch, with live heart rate and Skip / End on the wrist.")
                        .font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
                    Label(WatchWorkoutLauncher.statusText, systemImage: "applewatch")
                        .font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.textPrimary)
                    if let error = WatchWorkoutLauncher.lastStartError {
                        Text("Last start didn't reach the watch: \(error)")
                            .font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.statusLow)
                    }
                }
            }
            .padding(MonoSpacing.s16)
        }
        .monoScreen()
        .toolbarBackground(MonoColor.bgBase, for: .navigationBar)
    }

    private var fitbitSteps: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s8) {
            MonoLabel(text: "SET UP YOUR FITBIT", color: MonoColor.primary)
            step(1, "In the Google Health app: Connections → Apps and services → Apple Health → Get started.")
            step(2, "Turn on: " + Wearable.fitbitSyncCategories.joined(separator: ", ") + ".")
            step(3, "Connect Apple Health here (above) and allow the same categories.")
            step(4, "Wear your Fitbit to bed: readiness needs 7 nights of sleep and HRV.")
            Text("Your Fitbit has no screen, so MONOLITH can't start the workout on it. Start it in Google Health if you want it recorded as a workout; heart rate and calories show on the workout in History once Google Health syncs.")
                .font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
        }
    }

    private func step(_ n: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: MonoSpacing.s8) {
            Text("\(n)").font(MonoFont.mono(MonoTypeSize.label1)).foregroundStyle(MonoColor.primary)
            Text(text).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
        }
    }
}
