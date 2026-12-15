import DesignSystem
import SwiftUI

/// U5: small sparkle that marks every AI-powered feature (original asset, SF Symbol — not Google's logo).
struct AISparkle: View {
    var size: CGFloat = MonoTypeSize.label1
    var color: Color = MonoColor.primary
    var body: some View {
        Image(systemName: "sparkle")
            .font(.system(size: size, weight: .semibold))
            .foregroundStyle(color)
            .accessibilityLabel("AI feature")
    }
}

/// U5: label with the AI sparkle in front.
struct AILabel: View {
    let text: String
    var color: Color = MonoColor.primary
    var body: some View {
        HStack(spacing: MonoSpacing.s4) {
            AISparkle()
            MonoLabel(text: text, color: color)
        }
    }
}

/// U5: transparency strip shown on every AI result before it is saved.
struct AIEstimateBadge: View {
    var confidence: Double?
    var body: some View {
        HStack(spacing: MonoSpacing.s8) {
            AISparkle()
            Text("AI estimate · review before saving")
                .font(MonoFont.body(MonoTypeSize.label1))
                .foregroundStyle(MonoColor.textPrimary)
            Spacer()
            if let confidence {
                MonoLabel(text: Self.confidenceLabel(confidence), color: MonoColor.secondary)
            }
        }
        .padding(MonoSpacing.s12)
        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
        .overlay(alignment: .leading) { Rectangle().fill(MonoColor.primary).frame(width: 2) }
    }

    static func confidenceLabel(_ c: Double) -> String {
        switch c {
        case 0.8...: "HIGH CONFIDENCE"
        case 0.5..<0.8: "MEDIUM CONFIDENCE"
        default: "LOW CONFIDENCE"
        }
    }
}
