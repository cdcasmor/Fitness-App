import DesignSystem
import SwiftUI

/// Progress › the month in numbers; tap to share as a story card.
struct MonthlyRecapCard: View {
    let recap: MonthlyRecap.Recap
    @State private var sharing = false

    var body: some View {
        Button { sharing = true } label: {
            VStack(alignment: .leading, spacing: MonoSpacing.s12) {
                HStack {
                    Text(recap.title).font(MonoFont.display(MonoTypeSize.headline2)).foregroundStyle(MonoColor.textPrimary)
                    Spacer()
                    Image(systemName: "square.and.arrow.up").foregroundStyle(MonoColor.primary)
                }
                // One row of four (owner, 22 Dec): the 4th stat used to wrap onto a row of its own.
                HStack(alignment: .top, spacing: MonoSpacing.s8) {
                    ForEach(recap.headline, id: \.0) { label, value in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(value).font(MonoFont.number(MonoTypeSize.title)).foregroundStyle(MonoColor.textPrimary)
                                .lineLimit(1).minimumScaleFactor(0.7)
                            Text(label).font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityElement(children: .combine)
                    }
                }
            }
            .padding(MonoSpacing.s16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .monoGlassTile()
        }
        .buttonStyle(.plain)
        .accessibilityHint("Share your month")
        .sheet(isPresented: $sharing) {
            let card = WorkoutShareCard(title: "My \(recap.title)", date: recap.month, stats: recap.stats)
            VStack(spacing: MonoSpacing.s16) {
                card.scaleEffect(0.5).frame(width: 270, height: 480)
                ShareWorkoutButton(card: card)
            }
            .padding(MonoSpacing.s16).monoScreen()
        }
    }
}
