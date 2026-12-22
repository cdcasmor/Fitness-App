import DesignSystem
import SwiftUI

/// W1–W6 pills on the workout screen; the deload week carries a small arrow.
struct WorkoutWeekSelector: View {
    let active: Int
    let select: (Int) -> Void

    var body: some View {
        HStack(spacing: MonoSpacing.s8) {
            ForEach(1...ProgramTemplate.totalWeeks, id: \.self) { week in
                let isSelected = active == week
                Button { select(week) } label: {
                    // Every week is the same pill; the deload week is marked with a small icon, not a wider label.
                    HStack(spacing: 2) {
                        Text("W\(week)")
                        if week == ProgramTemplate.totalWeeks {
                            Image(systemName: "arrow.down.right").font(.system(size: 9, weight: .bold))
                        }
                    }
                    .font(MonoFont.mono(MonoTypeSize.label2))
                    .foregroundStyle(isSelected ? MonoColor.onPrimary : MonoColor.secondary)
                    .padding(.vertical, MonoSpacing.s8)
                    .frame(maxWidth: .infinity)
                    .background(isSelected ? MonoColor.primary : MonoColor.surfaceContainer, in: Capsule())
                    .accessibilityLabel(week == ProgramTemplate.totalWeeks ? "Week 6, deload" : "Week \(week)")
                }
                .buttonStyle(.plain)
            }
        }
    }
}
