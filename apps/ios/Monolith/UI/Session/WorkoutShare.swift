import DesignSystem
import SwiftUI

/// Share a finished workout as an image to Instagram (Stories / feed), Messages, etc.
/// (owner, 17 Dec) — like the Fitness app's share. The card is drawn in the app's design.
struct WorkoutShareCard: View {
    let title: String
    let date: Date
    let stats: [(String, String)]

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("MONOLITH").font(MonoFont.mono(14)).tracking(3).foregroundStyle(MonoColor.primary)
            Text(title).font(MonoFont.display(54)).foregroundStyle(MonoColor.textPrimary).lineLimit(2).minimumScaleFactor(0.6)
            Text(date.formatted(date: .abbreviated, time: .shortened)).font(MonoFont.body(18)).foregroundStyle(MonoColor.secondary)
            Spacer(minLength: 12)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], alignment: .leading, spacing: 18) {
                ForEach(stats, id: \.0) { label, value in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(label.uppercased()).font(MonoFont.mono(13)).tracking(1).foregroundStyle(MonoColor.secondary)
                        Text(value).font(MonoFont.display(34)).foregroundStyle(MonoColor.textPrimary)
                    }
                }
            }
        }
        .padding(48)
        .frame(width: 1080 / 2, height: 1920 / 2, alignment: .topLeading)
        .background(MonoColor.bgBase)
    }
}

/// Share buttons for a finished workout: Instagram Story (when Instagram is installed and the Meta app ID is
/// set) and the system share sheet with a real 1080 × 1920 PNG (Messages, WhatsApp, Save to Photos…).
struct ShareWorkoutButton: View {
    let card: WorkoutShareCard

    var body: some View {
        if let image = rendered {
            HStack(spacing: MonoSpacing.s8) {
                if InstagramStories.isAvailable {
                    Button { InstagramStories.share(image) } label: {
                        Label("Instagram Story", systemImage: "camera.circle")
                            .font(MonoFont.body(MonoTypeSize.label1).weight(.semibold))
                            .foregroundStyle(MonoColor.onPrimary)
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .background(MonoColor.primary, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
                ShareLink(item: Image(uiImage: image), preview: SharePreview(card.title, image: Image(uiImage: image))) {
                    Label(InstagramStories.isAvailable ? "More" : "Share workout", systemImage: "square.and.arrow.up")
                        .font(MonoFont.body(MonoTypeSize.label1).weight(.semibold))
                        .foregroundStyle(MonoColor.textPrimary)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(MonoColor.surfaceContainer, in: Capsule())
                }
            }
        }
    }

    @MainActor private var rendered: UIImage? {
        let r = ImageRenderer(content: card)
        r.scale = 2
        return r.uiImage
    }
}

/// Heart rate + calories from the watch during the session (empty until the watch data arrives).
struct WatchStatsRow: View {
    let stats: HealthService.SessionStats

    var body: some View {
        if stats.avgHR != nil || stats.activeKcal != nil {
            HStack(spacing: MonoSpacing.s12) {
                tile("Avg HR", stats.avgHR.map { "\($0) bpm" } ?? "—")
                tile("Max HR", stats.maxHR.map { "\($0) bpm" } ?? "—")
                tile("Active kcal", stats.activeKcal.map(String.init) ?? "—")
            }
        }
    }

    private func tile(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
            Text(value).font(MonoFont.display(MonoTypeSize.headline2)).foregroundStyle(MonoColor.textPrimary)
        }
        .padding(MonoSpacing.s12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
    }
}
