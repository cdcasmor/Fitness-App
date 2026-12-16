import DesignSystem
import SwiftUI

/// Placeholder Terms & Conditions (Cesar, 16 Dec): accepted once before using the app; the medical
/// disclaimer lives here. PLACEHOLDER — to be reviewed by a lawyer before any public release.
enum Terms {
    static let version = "2026-12-placeholder"
    static let acceptedKey = "monolith.termsAcceptedVersion"
    static var accepted: Bool { UserDefaults.standard.string(forKey: acceptedKey) == version }

    static let sections: [(String, String)] = [
        ("About these terms", "These terms are a placeholder for the MONOLITH beta. By using the app you agree to them. They will be replaced by final terms before public release, and you will be asked to accept the new version."),
        ("Not medical advice", "MONOLITH gives general fitness and nutrition information. Training plans, readiness scores, calorie and macro targets, AI suggestions and body-composition estimates are fitness estimates, not medical advice, diagnosis or treatment. Talk to a doctor before starting a new exercise or nutrition program, especially if you have a medical condition, injury, are pregnant, or take medication. Stop exercising and seek help if you feel pain, dizziness or shortness of breath."),
        ("Your responsibility", "You choose the weights, exercises and food you log. Use proper technique, a spotter where appropriate, and equipment in good condition. You train at your own risk."),
        ("Health and personal data", "Apple Health data (sleep, heart rate, HRV, steps, workouts) is read on your device to compute readiness and is not uploaded. Your training and food logs sync to your private account. We don't sell your data. You can export or delete your data from Profile at any time."),
        ("AI features", "Some features send the text or photo you provide to an AI model to produce suggestions. AI output can be wrong; review it before you rely on it. Numbers that change your program are always computed by MONOLITH's own rules, not the AI."),
        ("Beta software", "The app is in development and may have bugs, lose data, or change without notice. It is provided as is, without warranties, to the extent the law allows."),
        ("Contact", "Questions about these terms: contact the MONOLITH team through the app's feedback option."),
    ]
}

struct TermsView: View {
    var requireAcceptance = false
    var onAccept: (() -> Void)?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                    Text("Placeholder terms for the beta — final terms will be reviewed by a lawyer.")
                        .font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.primary)
                    ForEach(Terms.sections, id: \.0) { title, body in
                        VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                            Text(title).font(MonoFont.display(MonoTypeSize.headline2)).foregroundStyle(MonoColor.textPrimary)
                            Text(body).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
                        }
                    }
                }
                .padding(MonoSpacing.s16)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if requireAcceptance {
                    PrimaryButton(title: "I agree") {
                        UserDefaults.standard.set(Terms.version, forKey: Terms.acceptedKey)
                        onAccept?()
                    }
                    .padding(MonoSpacing.s16).background(MonoColor.bgBase)
                }
            }
            .monoScreen()
            .navigationTitle("Terms & conditions")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if !requireAcceptance {
                    ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() }.foregroundStyle(MonoColor.primary) }
                }
            }
        }
    }
}
