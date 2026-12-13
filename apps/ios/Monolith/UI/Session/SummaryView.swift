import DesignSystem
import SwiftUI

/// Workout Complete (PRD F-08): what you did and what NSOD set for next time, with the reason.
struct SummaryView: View {
    let results: [WorkoutFinisher.Result]
    let onDone: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                MonoLabel(text: "WORKOUT COMPLETE", color: MonoColor.primary)
                MonoHeading(text: "Next session", size: MonoTypeSize.display2)
                if results.isEmpty {
                    Text("No completed sets to progress.").font(MonoFont.body()).foregroundStyle(MonoColor.secondary)
                }
                ForEach(results) { r in
                    VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                        Text(r.name.uppercased()).font(MonoFont.display(MonoTypeSize.title))
                            .foregroundStyle(MonoColor.textPrimary)
                        MonoLabel(text: "DID  \(r.did)")
                        MonoLabel(text: "NEXT \(r.next)", color: MonoColor.primary)
                        Text(r.reason).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .monoCard()
                }
                PrimaryButton(title: "Done", action: onDone)
            }
            .padding(MonoSpacing.s24)
        }
        .monoScreen()
    }
}
