import DesignSystem
import SwiftUI

/// Top of Today: four rings and the week, so one glance says whether today is on track.
struct TodayRingsCard: View {
    let rings: [TodayRings.Ring]
    let trainedDays: Set<Int>   // Mon = 0 … Sun = 6, this week
    let streakWeeks: Int
    /// Opens the readiness breakdown; nil until Apple Health is connected.
    var onReadinessTap: (() -> Void)? = nil

    private let days = ["M", "T", "W", "T", "F", "S", "S"]
    private var todayIndex: Int { (Calendar(identifier: .iso8601).component(.weekday, from: .now) + 5) % 7 }

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s16) {
            HStack(alignment: .top, spacing: MonoSpacing.s8) {
                ForEach(rings) { ring in
                    if ring.kind == .readiness, let onReadinessTap {
                        Button(action: onReadinessTap) { RingView(ring: ring) }
                            .buttonStyle(.plain)
                            .frame(maxWidth: .infinity)
                            .accessibilityHint("Shows how readiness is calculated")
                    } else {
                        RingView(ring: ring).frame(maxWidth: .infinity)
                    }
                }
            }
            HStack(spacing: MonoSpacing.s8) {
                ForEach(0..<7, id: \.self) { i in
                    Text(days[i])
                        .font(MonoFont.mono(MonoTypeSize.label3))
                        .frame(width: 26, height: 26)
                        .foregroundStyle(trainedDays.contains(i) ? MonoColor.onPrimary : MonoColor.secondary)
                        .background(trainedDays.contains(i) ? MonoColor.primary : MonoColor.surfaceLow, in: Circle())
                        .overlay(Circle().stroke(i == todayIndex ? MonoColor.textPrimary : .clear, lineWidth: 1))
                }
                Spacer()
                if streakWeeks > 0 {
                    Text("\(streakWeeks)-week streak").font(MonoFont.mono(MonoTypeSize.label2)).foregroundStyle(MonoColor.primary)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Trained \(trainedDays.count) days this week" + (streakWeeks > 0 ? ", \(streakWeeks)-week streak" : ""))
        }
        .padding(MonoSpacing.s16)
        .monoGlassTile()
    }
}

private struct RingView: View {
    let ring: TodayRings.Ring

    private var tint: Color {
        switch ring.kind {
        case .readiness: MonoColor.ringReadiness
        case .protein: MonoColor.ringProtein
        case .steps: MonoColor.ringSteps
        case .sleep: MonoColor.ringSleep
        }
    }

    var body: some View {
        VStack(spacing: MonoSpacing.s4) {
            ZStack {
                Circle().stroke(tint.opacity(0.22), lineWidth: 6)
                if let p = ring.progress {
                    Circle().trim(from: 0, to: max(0.001, p))
                        .stroke(tint, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                }
                if ring.closed {
                    Image(systemName: "checkmark").font(.system(size: 14, weight: .bold)).foregroundStyle(tint)
                }
            }
            .frame(width: 52, height: 52)
            Text(ring.kind.rawValue).font(MonoFont.label(MonoTypeSize.label3)).foregroundStyle(MonoColor.textPrimary)
            Text(ring.detail).font(MonoFont.tinyData()).foregroundStyle(MonoColor.secondary).lineLimit(1).minimumScaleFactor(0.8)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(ring.kind.rawValue): \(ring.detail)\(ring.closed ? ", closed" : "")")
    }
}
