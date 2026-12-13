import DesignSystem
import SwiftUI

/// Pre-workout check-in (`pre_workout_check_in_1`, F-32): soreness rating + optional 6-min mobility set.
struct PreCheckInSheet: View {
    static let mobility = [
        "THORACIC ROTATIONS 2×8",
        "BAND PULL-APARTS 2×15",
        "DOORWAY PEC STRETCH 2×30S",
        "HIP 90/90 SWITCHES 2×6",
    ]

    static let mobilityRows: [(name: String, dose: String)] = [
        ("Thoracic rotations", "2×8"),
        ("Band pull-aparts", "2×15"),
        ("Doorway pec stretch", "2×30s"),
        ("Hip 90/90 switches", "2×6"),
    ]

    let onStart: (Soreness, Bool) -> Void
    @State private var soreness: Soreness = .none
    @State private var addMobility = true

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s16) {
            HStack {
                MonoLabel(text: "PRE-SESSION // CHECK-IN", color: MonoColor.primary)
                Spacer()
                MonoLabel(text: "BIOMETRIC_CHECK", color: MonoColor.secondary)
            }
            VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                MonoHeading(text: "How sore are you?", size: MonoTypeSize.display2)
                Text("From your last session of this type.")
                    .font(MonoFont.body())
                    .foregroundStyle(MonoColor.secondary)
            }

            HStack(spacing: MonoSpacing.s8) {
                ForEach(Array(Soreness.allCases.enumerated()), id: \.element) { idx, level in
                    let active = soreness == level
                    Button { soreness = level } label: {
                        VStack(spacing: MonoSpacing.s4) {
                            Text(level.label)
                                .font(MonoFont.display(MonoTypeSize.body))
                                .foregroundStyle(active ? MonoColor.onPrimary : MonoColor.secondary)
                                .multilineTextAlignment(.center)
                                .minimumScaleFactor(0.8)
                                .lineLimit(1)
                            Text(String(format: "LVL_%02d", idx))
                                .font(MonoFont.mono(MonoTypeSize.label3))
                                .foregroundStyle(active ? MonoColor.onPrimary : MonoColor.secondary)
                        }
                        .frame(maxWidth: .infinity, minHeight: 72)
                        .padding(.horizontal, MonoSpacing.s4)
                        .background(active ? MonoColor.primary : MonoColor.surfaceLow)
                        .overlay(Rectangle().stroke(active ? MonoColor.primary : MonoColor.outlineGhost, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }

            if soreness == .verySore {
                mobilityRecommendationCard
            }

            Spacer()

            MonoLabel(text: "SORENESS ADJUSTS SETS NEXT SESSION, NOT TODAY.", color: MonoColor.secondary)
            PrimaryButton(title: "Start workout") {
                onStart(soreness, soreness == .verySore && addMobility)
            }
        }
        .padding(MonoSpacing.s24)
        .monoScreen()
    }

    private var mobilityRecommendationCard: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            HStack {
                Text("ADD A 6-MIN MOBILITY SET?")
                    .font(MonoFont.display(MonoTypeSize.title))
                    .foregroundStyle(MonoColor.textPrimary)
                Spacer()
                Text("REC_01")
                    .font(MonoFont.mono(MonoTypeSize.label3))
                    .foregroundStyle(MonoColor.onPrimary)
                    .padding(.horizontal, MonoSpacing.s8)
                    .padding(.vertical, MonoSpacing.s4)
                    .background(MonoColor.primary)
            }
            VStack(spacing: MonoSpacing.s8) {
                ForEach(Self.mobilityRows, id: \.name) { row in
                    HStack {
                        Rectangle().fill(MonoColor.primary).frame(width: 5, height: 5)
                        Text(row.name)
                            .font(MonoFont.body(MonoTypeSize.label1))
                            .foregroundStyle(MonoColor.textPrimary)
                        Spacer()
                        Text(row.dose)
                            .font(MonoFont.mono(MonoTypeSize.label2))
                            .foregroundStyle(MonoColor.secondary)
                    }
                }
            }
            HStack(spacing: MonoSpacing.s8) {
                Button { addMobility = true } label: {
                    Text("ADD TO WORKOUT")
                        .font(MonoFont.mono(MonoTypeSize.label2))
                        .tracking(0.8)
                        .frame(maxWidth: .infinity, minHeight: 42)
                        .foregroundStyle(addMobility ? MonoColor.onPrimary : MonoColor.textPrimary)
                        .background(addMobility ? MonoColor.primary : MonoColor.surfaceLow)
                        .overlay(Rectangle().stroke(addMobility ? MonoColor.primary : MonoColor.outlineGhost, lineWidth: 1))
                }
                .buttonStyle(.plain)
                Button { addMobility = false } label: {
                    Text("SKIP")
                        .font(MonoFont.mono(MonoTypeSize.label2))
                        .tracking(0.8)
                        .frame(maxWidth: .infinity, minHeight: 42)
                        .foregroundStyle(!addMobility ? MonoColor.onPrimary : MonoColor.textPrimary)
                        .background(!addMobility ? MonoColor.primary : MonoColor.surfaceLow)
                        .overlay(Rectangle().stroke(!addMobility ? MonoColor.primary : MonoColor.outlineGhost, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(MonoSpacing.s16)
        .background(MonoColor.surfaceContainer)
        .overlay(alignment: .leading) { Rectangle().fill(MonoColor.primary).frame(width: 2) }
        .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
    }
}
