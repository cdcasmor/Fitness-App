import DesignSystem
import SwiftUI

/// Step 2 (`biometric_sync_clean`): METRIC/IMPERIAL toggle, weight/height underlined readouts, sex selector.
struct BodyStep: View {
    @Bindable var draft: OnboardingDraft
    let next: () -> Void

    var body: some View {
        StepShell(index: 2, title: "Biometric sync.", next: "Confirm biometrics →", enabled: true, action: next) {
            HStack(spacing: 0) {
                segmentCell("METRIC", active: draft.units == .metric) { draft.units = .metric }
                segmentCell("IMPERIAL", active: draft.units == .imperial) { draft.units = .imperial }
            }
            .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))

            metricInputRow(
                label: "WEIGHT",
                unit: draft.units == .metric ? "KG" : "LB",
                text: $draft.weightKg,
                highlighted: true
            )
            metricInputRow(
                label: "HEIGHT",
                unit: draft.units == .metric ? "CM" : "IN",
                text: $draft.heightCm,
                highlighted: false
            )

            VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                MonoLabel(text: "SEX (USED FOR ENERGY ESTIMATES)", color: MonoColor.secondary)
                HStack(spacing: 0) {
                    segmentCell("MALE", active: draft.sex == .male) { draft.sex = .male }
                    segmentCell("FEMALE", active: draft.sex == .female) { draft.sex = .female }
                    segmentCell("SKIP", active: draft.sex == .unspecified) { draft.sex = .unspecified }
                }
                .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
            }

            HStack {
                MonoLabel(text: "CORE.V1 // SYNC_READY", color: MonoColor.secondary)
                Spacer()
                MonoLabel(text: "STORED IN SI", color: MonoColor.secondary)
            }
            .padding(.top, MonoSpacing.s8)
        }
    }

    private func segmentCell(_ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(MonoFont.mono(MonoTypeSize.label1))
                .tracking(1)
                .frame(maxWidth: .infinity, minHeight: 44)
                .foregroundStyle(active ? MonoColor.onPrimary : MonoColor.secondary)
                .background(active ? MonoColor.primary : MonoColor.surfaceContainer)
        }
        .buttonStyle(.plain)
    }

    private func metricInputRow(label: String, unit: String, text: Binding<String>, highlighted: Bool) -> some View {
        HStack {
            MonoLabel(text: label, color: MonoColor.secondary)
            Spacer()
            TextField(
                "",
                text: text,
                prompt: Text("—").font(MonoFont.mono(MonoTypeSize.headline2)).foregroundStyle(MonoColor.secondary)
            )
            .keyboardType(.decimalPad)
            .multilineTextAlignment(.trailing)
            .font(MonoFont.mono(MonoTypeSize.headline2))
            .foregroundStyle(MonoColor.textPrimary)
            .frame(width: 96)
            Text(unit)
                .font(MonoFont.mono(MonoTypeSize.label2))
                .foregroundStyle(MonoColor.primary)
        }
        .padding(.vertical, MonoSpacing.s12)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(highlighted || !text.wrappedValue.isEmpty ? MonoColor.primary : MonoColor.outlineGhost)
                .frame(height: highlighted ? 2 : 1)
        }
    }
}
