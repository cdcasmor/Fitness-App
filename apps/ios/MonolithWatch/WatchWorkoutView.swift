import SwiftUI

/// W1: High-contrast watchOS companion screen showing today's workout, active exercise/set,
/// live rest timer, and a Complete Set action synced to the iPhone via WatchConnectivity.
struct WatchWorkoutView: View {
    let store: WatchWorkoutStore

    private let lime = Color(red: 0.80, green: 1.0, blue: 0.0)
    private let surface = Color(white: 0.12)

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(store.workoutLabel.uppercased())
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(lime)
                    Spacer()
                    if store.isActive && store.totalSets > 0 {
                        Text("SET \(store.setNumber)/\(store.totalSets)")
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundStyle(.secondary)
                    }
                }

                Text(store.exerciseName)
                    .font(.headline)
                    .foregroundStyle(.white)
                    .lineLimit(2)

                Text(store.targetSummary)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(.secondary)

                let workout = WatchWorkoutSession.shared
                if workout.running {
                    HStack(spacing: 4) {
                        Image(systemName: "heart.fill").foregroundStyle(.red)
                        Text(workout.heartRate.map { "\(Int($0)) BPM" } ?? "-- BPM")
                            .font(.system(size: 15, weight: .semibold, design: .monospaced)).monospacedDigit()
                        Spacer()
                        Button("End") { Task { await workout.end() } }
                            .font(.system(size: 12, weight: .bold)).foregroundStyle(lime)
                    }
                }

                if let restEnds = store.restEndsAt {
                    restTimerBadge(endsAt: restEnds)
                }

                if store.isActive {
                    Button {
                        store.completeCurrentSet()
                    } label: {
                        Text("Complete Set")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(lime, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 4)
                    HStack(spacing: 6) {
                        Button("Skip") { store.send(command: "skipExercise") }
                            .font(.system(size: 12, weight: .semibold))
                            .frame(maxWidth: .infinity).padding(.vertical, 6)
                            .background(surface, in: Capsule())
                        Button("End") { store.send(command: "endWorkout") }
                            .font(.system(size: 12, weight: .semibold))
                            .frame(maxWidth: .infinity).padding(.vertical, 6)
                            .background(surface, in: Capsule())
                    }
                    .buttonStyle(.plain)
                } else {
                    Text("Open Monolith on iPhone to start today's session.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .padding(8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(surface, in: RoundedRectangle(cornerRadius: 8))
                }
            }
            .padding(.horizontal, 6)
        }
        .background(Color.black.ignoresSafeArea())
    }

    private func restTimerBadge(endsAt: Date) -> some View {
        TimelineView(.periodic(from: .now, by: 1)) { ctx in
            let remaining = max(0, Int(endsAt.timeIntervalSince(ctx.date)))
            if remaining > 0 {
                HStack {
                    Text("REST")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(String(format: "%d:%02d", remaining / 60, remaining % 60))
                        .font(.system(size: 15, weight: .bold, design: .monospaced))
                        .foregroundStyle(lime)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .background(surface, in: RoundedRectangle(cornerRadius: 6))
            }
        }
    }
}
