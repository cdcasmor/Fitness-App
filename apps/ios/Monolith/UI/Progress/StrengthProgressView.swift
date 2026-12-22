import DesignSystem
import SwiftUI

/// Progress › Strength: one row per main lift (estimated 1RM now and change since you started), each opening
/// its full history chart, then the PR timeline.
struct StrengthProgressView: View {
    let lifts: [StrengthProgress.Lift]
    let prs: [StrengthProgress.PR]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                ForEach(lifts) { lift in
                    NavigationLink {
                        ScrollView { ExerciseHistoryCard(exerciseName: lift.name, history: lift.history).padding(MonoSpacing.s16) }
                            .monoScreen().navigationTitle(lift.name).navigationBarTitleDisplayMode(.inline)
                    } label: { StrengthLiftRow(lift: lift) }
                    .buttonStyle(.plain)
                }
                if !prs.isEmpty {
                    MonoLabel(text: "Personal records", color: MonoColor.secondary).padding(.top, MonoSpacing.s8)
                    ForEach(prs) { pr in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(pr.name).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
                                Text("\(Format.kg(pr.loadKg)) kg × \(pr.reps) · est. 1RM \(Format.kg(pr.e1RMKg)) kg")
                                    .font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
                            }
                            Spacer()
                            Text(pr.date.formatted(.dateTime.day().month(.abbreviated)))
                                .font(MonoFont.tinyData()).foregroundStyle(MonoColor.secondary)
                        }
                        .padding(MonoSpacing.s12)
                        .background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                    }
                }
            }
            .padding(MonoSpacing.s16)
        }
        .monoScreen()
        .navigationTitle("Strength")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// "Bench press · 92 kg est. 1RM · +8 kg since you started".
struct StrengthLiftRow: View {
    let lift: StrengthProgress.Lift

    var body: some View {
        HStack(spacing: MonoSpacing.s12) {
            VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                Text(lift.name).font(MonoFont.body(MonoTypeSize.label1).weight(.semibold)).foregroundStyle(MonoColor.textPrimary)
                // Same type as the Milestones rows (owner, 22 Dec): plain text, not the data font.
                Text("Est. 1RM \(Format.kg(lift.latestE1RM)) kg")
                    .font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(changeText)
                    .font(MonoFont.number(MonoTypeSize.title))
                    .foregroundStyle(lift.change > 0 ? MonoColor.primary : MonoColor.textPrimary)
                Text("since start").font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
            }
            Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold)).foregroundStyle(MonoColor.secondary)
        }
        .padding(MonoSpacing.s16)
        .monoGlassTile()
        .accessibilityElement(children: .combine)
    }

    private var changeText: String {
        let c = lift.change
        return abs(c) < 0.5 ? "±0 kg" : String(format: "%+.0f kg", c)
    }
}
