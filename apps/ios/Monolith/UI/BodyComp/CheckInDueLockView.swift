import DesignSystem
import SwiftUI

/// Stitch `check_in_due_lock`: mandatory check-in gate modal with 4 px lime top border,
/// interactive requirement checklist, START CHECK-IN CTA, and 24 h deferral counter (UI only until M6).
struct CheckInDueLockView: View {
    let week: Int
    let onStartCheckIn: () -> Void
    let onDismiss: () -> Void
    @State private var weightChecked = false
    @State private var photosChecked = false
    @State private var scanChecked = false
    @State private var deferral = BodyCompModels.DeferralState(count: 1)

    var body: some View {
        ZStack {
            MonoColor.bgBase.opacity(0.92).ignoresSafeArea()
            VStack(alignment: .leading, spacing: MonoSpacing.s24) {
                HStack {
                    MonoLabel(text: "Check-in · Week \(week)", color: MonoColor.primary)
                    Spacer()
                    Image(systemName: "lock.fill")
                        .font(.system(size: MonoTypeSize.body, weight: .semibold))
                        .foregroundStyle(MonoColor.secondary)
                }

                VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                    MonoHeading(text: "Your check-in is due", size: MonoTypeSize.display3)
                    Text("Workouts stay available; program changes wait for this check-in.")
                        .font(MonoFont.body(MonoTypeSize.label1))
                        .foregroundStyle(MonoColor.secondary)
                }

                VStack(spacing: MonoSpacing.s8) {
                    checklistRow(title: "WEIGHT", tag: "REQ", borderedTag: false, checked: $weightChecked)
                    checklistRow(title: "3 PHOTOS (FRONT / SIDE / BACK)", tag: "REQ", borderedTag: false, checked: $photosChecked)
                    checklistRow(title: "OPTIONAL SCAN", tag: "OPTIONAL", borderedTag: true, checked: $scanChecked)
                }

                VStack(alignment: .leading, spacing: MonoSpacing.s12) {
                    PrimaryButton(title: "Start check-in", action: onStartCheckIn)
                    Button {
                        if deferral.deferOnce() { onDismiss() }
                    } label: {
                        Text("DEFER 24 H")
                            .font(MonoFont.display(MonoTypeSize.body))
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .foregroundStyle(deferral.canDefer ? MonoColor.textPrimary : MonoColor.secondary)
                            .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                            .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .disabled(!deferral.canDefer)

                    HStack {
                        Text(deferral.label)
                            .font(MonoFont.mono(MonoTypeSize.label2))
                            .foregroundStyle(MonoColor.secondary)
                        Spacer()
                        MonoLabel(text: "Preview", color: MonoColor.primary)
                    }
                }
            }
            .padding(MonoSpacing.s24)
            .background(MonoColor.surface)
            .overlay(alignment: .top) { Rectangle().fill(MonoColor.primary).frame(height: 4) }
            .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
            .padding(MonoSpacing.s16)
        }
        .monoScreen()
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("CLOSE", action: onDismiss)
                    .font(MonoFont.mono(MonoTypeSize.label2))
                    .foregroundStyle(MonoColor.secondary)
            }
        }
    }

    private func checklistRow(title: String, tag: String, borderedTag: Bool, checked: Binding<Bool>) -> some View {
        Button { checked.wrappedValue.toggle() } label: {
            HStack(spacing: MonoSpacing.s12) {
                ZStack {
                    Rectangle()
                        .stroke(checked.wrappedValue ? MonoColor.primary : MonoColor.outlineGhost, lineWidth: 1)
                        .frame(width: 16, height: 16)
                    if checked.wrappedValue {
                        Rectangle().fill(MonoColor.primary).frame(width: 8, height: 8)
                    }
                }
                Text(title)
                    .font(MonoFont.mono(MonoTypeSize.label2))
                    .foregroundStyle(MonoColor.textPrimary)
                    .multilineTextAlignment(.leading)
                Spacer()
                Text(tag)
                    .font(MonoFont.mono(MonoTypeSize.label3))
                    .foregroundStyle(MonoColor.secondary)
                    .padding(.horizontal, borderedTag ? MonoSpacing.s8 : 0)
                    .padding(.vertical, borderedTag ? MonoSpacing.s4 : 0)
                    .overlay(Rectangle().stroke(borderedTag ? MonoColor.outlineGhost : Color.clear, lineWidth: 1))
            }
            .padding(MonoSpacing.s12)
            .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
            .overlay(Rectangle().stroke(MonoColor.outlineGhost.opacity(0.6), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}
