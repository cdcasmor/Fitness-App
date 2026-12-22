import DesignSystem
import HealthKit
import SwiftUI

/// Says so when the watch didn't pick up the workout (D-79), instead of carrying on without it.
struct WatchStartNotice: View {
    var activity: HKWorkoutActivityType = .traditionalStrengthTraining
    @AppStorage("watch.notInstalledDismissed") private var installDismissed = false
    @State private var dismissed = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: 5)) { ctx in
            if !dismissed, let problem = WatchWorkoutLauncher.problem(now: ctx.date), problem != .notInstalled || !installDismissed {
                HStack(alignment: .top, spacing: MonoSpacing.s12) {
                    Image(systemName: "applewatch.slash").foregroundStyle(MonoColor.statusLow).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                        Text(title(problem)).font(MonoFont.mono(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
                        Text(detail(problem)).font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                        if problem != .notInstalled {
                            Button("Try again") { WatchWorkoutLauncher.start(activity) }
                                .font(MonoFont.mono(MonoTypeSize.label1)).foregroundStyle(MonoColor.primary)
                                .frame(minHeight: 44)
                        }
                    }
                    Spacer(minLength: 0)
                    Button {
                        dismissed = true
                        if problem == .notInstalled { installDismissed = true }
                    } label: {
                        Image(systemName: "xmark").font(MonoFont.mono(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
                            .frame(width: 44, height: 44, alignment: .topTrailing).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Dismiss watch message")
                }
                .padding(MonoSpacing.s12)
                .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
            }
        }
    }

    private func title(_ problem: WatchStart.Problem) -> String {
        problem == .notInstalled ? "Monolith isn't on your Apple Watch" : "Your watch didn't start"
    }

    private func detail(_ problem: WatchStart.Problem) -> String {
        switch problem {
        case .notInstalled: "Install it from the Watch app on this iPhone for live heart rate and rings."
        case .failed(let reason): "\(reason) Your workout is still being logged here."
        case .noAnswer: "Check it's unlocked and on your wrist. Your workout is still being logged here."
        }
    }
}
