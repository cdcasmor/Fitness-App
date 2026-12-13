import DesignSystem
import SwiftUI

/// Stitch `body_composition_result`: smoothed body-fat headline, 12-week trend Canvas chart
/// (RAW + SMOOTHED + SCAN anchors), 3-col telemetry row, and labelled M6 AI placeholders.
struct BodyCompResultView: View {
    let preview: BodyCompModels.ResultPreview
    let onSave: () -> Void
    @State private var showScanSheet = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                HStack {
                    MonoLabel(text: "Body fat (smoothed)", color: MonoColor.primary)
                    Spacer()
                    MonoLabel(text: "Sample preview", color: MonoColor.secondary)
                        .padding(.horizontal, MonoSpacing.s8)
                        .padding(.vertical, MonoSpacing.s4)
                        .background(MonoColor.surfaceContainer)
                        .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
                }

                VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                    Text(String(format: "%.1f%%", preview.smoothedBodyFatPct))
                        .font(MonoFont.number(MonoTypeSize.display1))
                        .foregroundStyle(MonoColor.textPrimary)
                    Text(String(format: "Raw %.1f%% · Confidence %.2f · Sample", preview.rawBodyFatPct, preview.confidence))
                        .font(MonoFont.label(MonoTypeSize.label1))
                        .foregroundStyle(MonoColor.secondary)
                }

                trendChartCard
                metricsStrip

                Text("Photo estimates are approximate; scans anchor the trend. Automatic photo estimation is coming soon.")
                    .font(MonoFont.body(MonoTypeSize.label1))
                    .foregroundStyle(MonoColor.secondary)

                VStack(spacing: MonoSpacing.s12) {
                    PrimaryButton(title: "Save", action: onSave)
                    SecondaryButton(title: "Add scan result") { showScanSheet = true }
                }
                .padding(.top, MonoSpacing.s8)
            }
            .padding(MonoSpacing.s16)
        }
        .monoScreen()
        .toolbarBackground(MonoColor.bgBase, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .principal) {
                MonoLabel(text: "Check-in result", color: MonoColor.textPrimary)
            }
        }
        .sheet(isPresented: $showScanSheet) {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                MonoLabel(text: "Body scan anchor", color: MonoColor.primary)
                MonoHeading(text: "Add scan result", size: MonoTypeSize.display3)
                Text("Manual DEXA and InBody scan entries will calibrate your photo-based body-fat trend once body composition analysis launches.")
                    .font(MonoFont.body())
                    .foregroundStyle(MonoColor.secondary)
                Spacer()
                PrimaryButton(title: "Close") { showScanSheet = false }
            }
            .padding(MonoSpacing.s24)
            .monoScreen()
            .presentationDetents([.fraction(0.4)])
        }
    }

    private var trendChartCard: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            HStack {
                MonoLabel(text: "12-WEEK TREND", color: MonoColor.secondary)
                Spacer()
                HStack(spacing: MonoSpacing.s8) {
                    legendChip("RAW", color: MonoColor.secondary, square: false)
                    legendChip("SMOOTHED", color: MonoColor.primary, square: false)
                    legendChip("SCAN", color: MonoColor.primary, square: true)
                }
            }

            HStack(spacing: MonoSpacing.s8) {
                VStack {
                    ForEach(["22%", "21%", "20%", "19%"], id: \.self) { label in
                        Text(label).font(MonoFont.mono(MonoTypeSize.label3)).foregroundStyle(MonoColor.secondary)
                        if label != "19%" { Spacer() }
                    }
                }
                .frame(height: 150)

                Canvas { ctx, size in
                    drawTrend(ctx: ctx, size: size, points: preview.trend)
                }
                .frame(height: 150)
            }

            HStack {
                Spacer().frame(width: 30)
                ForEach(["W01", "W03", "W05", "W07", "W09", "W12"], id: \.self) { w in
                    Text(w).font(MonoFont.mono(MonoTypeSize.label3)).foregroundStyle(MonoColor.secondary)
                    if w != "W12" { Spacer() }
                }
            }
        }
        .padding(MonoSpacing.s12)
        .background(MonoColor.surfaceLow)
        .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
    }

    private var metricsStrip: some View {
        HStack(spacing: 0) {
            statCell(label: "WEIGHT", value: "\(Format.kg(preview.weightKg)) KG", accent: false)
            Rectangle().fill(MonoColor.outlineGhost).frame(width: 1)
            statCell(label: "LEAN MASS", value: "\(Format.kg(preview.leanMassKg)) KG", accent: false)
            Rectangle().fill(MonoColor.outlineGhost).frame(width: 1)
            statCell(label: "CHANGE", value: String(format: "%.1f%%", preview.fourWeekDeltaPct), accent: true)
        }
        .background(MonoColor.surfaceLow)
        .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
    }

    private func statCell(label: String, value: String, accent: Bool) -> some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s4) {
            Text(label).font(MonoFont.mono(MonoTypeSize.label3)).foregroundStyle(MonoColor.secondary)
            Text(value)
                .font(MonoFont.mono(MonoTypeSize.body))
                .foregroundStyle(accent ? MonoColor.primary : MonoColor.textPrimary)
                .minimumScaleFactor(0.8)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(MonoSpacing.s12)
    }

    private func legendChip(_ label: String, color: Color, square: Bool) -> some View {
        HStack(spacing: MonoSpacing.s4) {
            Rectangle().fill(color).frame(width: square ? 6 : 10, height: square ? 6 : 2)
            Text(label).font(MonoFont.mono(MonoTypeSize.label3)).foregroundStyle(color == MonoColor.primary ? MonoColor.primary : MonoColor.secondary)
        }
    }

    private func drawTrend(ctx: GraphicsContext, size: CGSize, points: [BodyCompModels.TrendPoint]) {
        let minVal = 19.0
        let maxVal = 22.0
        for row in 0...3 {
            let y = size.height * CGFloat(row) / 3.0
            var grid = Path()
            grid.move(to: CGPoint(x: 0, y: y))
            grid.addLine(to: CGPoint(x: size.width, y: y))
            ctx.stroke(grid, with: .color(MonoColor.surfaceHighest), lineWidth: 1)
        }
        guard points.count > 1 else { return }
        func pt(_ i: Int, _ val: Double) -> CGPoint {
            let x = size.width * CGFloat(i) / CGFloat(points.count - 1)
            let norm = (val - minVal) / (maxVal - minVal)
            return CGPoint(x: x, y: size.height * (1.0 - CGFloat(min(max(norm, 0), 1))))
        }
        var rawPath = Path()
        var smoothPath = Path()
        for (i, p) in points.enumerated() {
            let r = pt(i, p.rawPct)
            let s = pt(i, p.smoothedPct)
            if i == 0 { rawPath.move(to: r); smoothPath.move(to: s) } else { rawPath.addLine(to: r); smoothPath.addLine(to: s) }
        }
        ctx.stroke(rawPath, with: .color(MonoColor.secondary), lineWidth: 1.2)
        ctx.stroke(smoothPath, with: .color(MonoColor.primary), lineWidth: 2)
        for (i, p) in points.enumerated() where p.isScanAnchor {
            let c = pt(i, p.smoothedPct)
            ctx.fill(Path(CGRect(x: c.x - 3, y: c.y - 3, width: 6, height: 6)), with: .color(MonoColor.primary))
        }
    }
}
