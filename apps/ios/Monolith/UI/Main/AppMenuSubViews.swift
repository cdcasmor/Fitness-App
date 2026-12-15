import DesignSystem
import SwiftUI

/// Plain-language privacy overview reachable from the F5 App Menu.
struct AppPrivacyView: View {
    private let items: [(title: String, detail: String)] = [
        ("Private encrypted storage",
         "Body-composition check-in photos, InBody/DEXA printouts, and meal photos stay inside your private storage bucket and are never public."),
        ("No model training on your photos",
         "Photos are sent via short-lived signed URLs solely to generate your estimate and are never used to train external AI models."),
        ("Row-level data isolation",
         "Your profile, programs, workout logs, and nutrition history are isolated to your account and stored locally on this device."),
        ("Full deletion control",
         "You can log out to wipe local data or permanently delete your account and cloud files at any time from Settings."),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                MonoLabel(text: "Your data", color: MonoColor.primary)
                MonoHeading(text: "Privacy", size: MonoTypeSize.display2)
                ForEach(items, id: \.title) { item in
                    VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                        Text(item.title)
                            .font(MonoFont.body())
                            .foregroundStyle(MonoColor.primary)
                        Text(item.detail)
                            .font(MonoFont.body(MonoTypeSize.label1))
                            .foregroundStyle(MonoColor.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(MonoSpacing.s16)
                    .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                }
            }
            .padding(MonoSpacing.s16)
        }
        .monoScreen()
        .toolbarBackground(MonoColor.bgBase, for: .navigationBar)
    }
}

/// Plain-language help screen reachable from the F5 App Menu.
struct AppHelpView: View {
    private let topics: [(title: String, detail: String)] = [
        ("Automatic load progression",
         "Log your sets and RPE during each session. When you hit the top of the rep range cleanly, your next target increases automatically by your experience step."),
        ("Pre- and post-workout check-ins",
         "Quick soreness, difficulty, and joint-pain ratings fine-tune your weekly set count between 2 and 5 sets per exercise."),
        ("Swapping exercises",
         "Tap Swap during a workout to pick a same-pattern alternative for the equipment you own, with an estimated starting weight."),
        ("Privacy and local storage",
         "Your profile, workouts, and nutrition logs stay stored privately on this device."),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                MonoLabel(text: "Guide", color: MonoColor.primary)
                MonoHeading(text: "Help", size: MonoTypeSize.display2)
                ForEach(topics, id: \.title) { topic in
                    VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                        Text(topic.title)
                            .font(MonoFont.body())
                            .foregroundStyle(MonoColor.primary)
                        Text(topic.detail)
                            .font(MonoFont.body(MonoTypeSize.label1))
                            .foregroundStyle(MonoColor.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(MonoSpacing.s16)
                    .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                }
            }
            .padding(MonoSpacing.s16)
        }
        .monoScreen()
        .toolbarBackground(MonoColor.bgBase, for: .navigationBar)
    }
}
