import DesignSystem
import SwiftUI

/// Stitch `body_composition_capture_1/2`: 3-angle FRONT/SIDE/BACK guided capture HUD with
/// silhouette guide, 5S timer toggle, alignment chips, and labelled M6 camera placeholder.
struct BodyCompCaptureView: View {
    let onFinishCapture: () -> Void
    let onClose: () -> Void
    @State private var currentAngle: BodyCompModels.CaptureAngle = .front
    @State private var captured: Set<BodyCompModels.CaptureAngle> = []
    @State private var timerEnabled = true

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                angleStrip
                viewfinderCard
                Text("Photos are private, encrypted, and never used to train AI.")
                    .font(MonoFont.mono(MonoTypeSize.label2))
                    .foregroundStyle(MonoColor.secondary)
                PrimaryButton(title: "Capture \(currentAngle.title)") { captureCurrent() }
                Button(action: onFinishCapture) {
                    Text("USE A SCAN INSTEAD (DEXA / INBODY)")
                        .font(MonoFont.display(MonoTypeSize.label1))
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .foregroundStyle(MonoColor.textPrimary)
                        .background(MonoColor.surfaceLow)
                        .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
            .padding(MonoSpacing.s16)
        }
        .monoScreen()
        .toolbarBackground(MonoColor.bgBase, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .principal) {
                MonoLabel(text: "BODY COMP // CHECK-IN", color: MonoColor.primary)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button(action: onClose) {
                    Image(systemName: "xmark").foregroundStyle(MonoColor.secondary)
                }
            }
        }
    }

    private var angleStrip: some View {
        HStack(spacing: MonoSpacing.s8) {
            ForEach(BodyCompModels.CaptureAngle.allCases) { angle in
                let isCurrent = angle == currentAngle
                let isDone = captured.contains(angle)
                Button { currentAngle = angle } label: {
                    HStack {
                        Text(angle.title)
                            .font(MonoFont.mono(MonoTypeSize.label2))
                            .foregroundStyle(isCurrent || isDone ? MonoColor.primary : MonoColor.secondary)
                        Spacer()
                        if isDone {
                            Image(systemName: "checkmark.circle")
                                .font(.system(size: MonoTypeSize.label1))
                                .foregroundStyle(MonoColor.primary)
                        } else if isCurrent {
                            Rectangle().fill(MonoColor.primary).frame(width: 8, height: 8)
                        } else {
                            Text(angle.stepNumber)
                                .font(MonoFont.mono(MonoTypeSize.label3))
                                .foregroundStyle(MonoColor.secondary)
                        }
                    }
                    .padding(.horizontal, MonoSpacing.s8)
                    .padding(.vertical, MonoSpacing.s12)
                    .background(isCurrent ? MonoColor.surfaceContainer : MonoColor.surfaceLow)
                    .overlay(alignment: .leading) {
                        if isDone { Rectangle().fill(MonoColor.primary).frame(width: 2) }
                    }
                    .overlay(Rectangle().stroke(isCurrent ? MonoColor.primary : MonoColor.outlineGhost, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var viewfinderCard: some View {
        ZStack {
            Rectangle().fill(MonoColor.bgBase)
            viewfinderGrid
            silhouetteGuide
            VStack {
                HStack {
                    Text(currentAngle.cameraTag)
                        .font(MonoFont.mono(MonoTypeSize.label3))
                        .foregroundStyle(MonoColor.secondary)
                    Spacer()
                    Button { timerEnabled.toggle() } label: {
                        HStack(spacing: MonoSpacing.s4) {
                            Image(systemName: "timer")
                            Text(timerEnabled ? "5S TIMER" : "TIMER OFF")
                        }
                        .font(MonoFont.mono(MonoTypeSize.label3))
                        .foregroundStyle(timerEnabled ? MonoColor.primary : MonoColor.secondary)
                        .padding(.horizontal, MonoSpacing.s8)
                        .padding(.vertical, MonoSpacing.s4)
                        .background(MonoColor.surfaceLow)
                        .overlay(Rectangle().stroke(timerEnabled ? MonoColor.primary : MonoColor.outlineGhost, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
                MonoLabel(text: "M6 CAMERA FEED // UI PLACEHOLDER", color: MonoColor.primary)
                    .padding(.horizontal, MonoSpacing.s8)
                    .padding(.vertical, MonoSpacing.s4)
                    .background(MonoColor.surface.opacity(0.9))
                    .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
                VStack(spacing: MonoSpacing.s8) {
                    HStack(spacing: MonoSpacing.s8) {
                        cueChip("SAME LIGHT")
                        cueChip("FITTED CLOTHING")
                    }
                    cueChip("PHONE AT HIP HEIGHT")
                }
                .padding(.top, MonoSpacing.s8)
            }
            .padding(MonoSpacing.s12)
        }
        .frame(height: 360)
        .overlay(cornerBrackets)
        .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
    }

    private var viewfinderGrid: some View {
        Canvas { ctx, size in
            var path = Path()
            let step: CGFloat = 28
            for x in stride(from: step, to: size.width, by: step) {
                path.move(to: CGPoint(x: x, y: 0))
                path.addLine(to: CGPoint(x: x, y: size.height))
            }
            for y in stride(from: step, to: size.height, by: step) {
                path.move(to: CGPoint(x: 0, y: y))
                path.addLine(to: CGPoint(x: size.width, y: y))
            }
            ctx.stroke(path, with: .color(MonoColor.surfaceHighest.opacity(0.6)), lineWidth: 0.5)
        }
    }

    private var silhouetteGuide: some View {
        VStack(spacing: MonoSpacing.s4) {
            Circle().stroke(MonoColor.primary, lineWidth: 1.5).frame(width: 26, height: 26)
            Rectangle()
                .stroke(MonoColor.primary, style: StrokeStyle(lineWidth: 1.5, dash: currentAngle == .side ? [4, 3] : []))
                .frame(width: currentAngle == .side ? 34 : 58, height: 84)
            Rectangle()
                .stroke(MonoColor.primary, lineWidth: 1.5)
                .frame(width: currentAngle == .side ? 26 : 44, height: 76)
        }
        .offset(y: -14)
    }

    private var cornerBrackets: some View {
        VStack {
            HStack {
                bracket(top: true, left: true); Spacer(); bracket(top: true, left: false)
            }
            Spacer()
            HStack {
                bracket(top: false, left: true); Spacer(); bracket(top: false, left: false)
            }
        }
        .allowsHitTesting(false)
    }

    private func bracket(top: Bool, left: Bool) -> some View {
        Rectangle().fill(Color.clear).frame(width: 22, height: 22)
            .overlay(alignment: top ? .top : .bottom) { Rectangle().fill(MonoColor.primary).frame(height: 2) }
            .overlay(alignment: left ? .leading : .trailing) { Rectangle().fill(MonoColor.primary).frame(width: 2) }
    }

    private func cueChip(_ text: String) -> some View {
        Text(text)
            .font(MonoFont.mono(MonoTypeSize.label3))
            .tracking(0.8)
            .foregroundStyle(MonoColor.textPrimary)
            .padding(.horizontal, MonoSpacing.s8)
            .padding(.vertical, MonoSpacing.s4)
            .background(MonoColor.surfaceContainer)
            .overlay(alignment: .leading) { Rectangle().fill(MonoColor.primary).frame(width: 2) }
    }

    private func captureCurrent() {
        captured.insert(currentAngle)
        if let next = currentAngle.next {
            currentAngle = next
        } else {
            onFinishCapture()
        }
    }
}
