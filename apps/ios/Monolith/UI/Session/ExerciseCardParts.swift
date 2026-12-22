import DesignSystem
import SwiftUI
import UIKit

/// Pieces of `ExerciseCard`, kept apart so the card stays readable (files ≤ 200 lines).

/// The one-line autoregulation note (M1) and the dismissible RPE sanity warning (#15).
struct ExerciseCardNotes: View {
    let note: String?
    /// Last time's numbers, until the first set is done.
    var source: String? = nil
    @Binding var warning: String?

    var body: some View {
        if let source, note == nil {
            Text(source).font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        if let note {
            Text(note)
                .font(MonoFont.mono(MonoTypeSize.label3))
                .foregroundStyle(MonoColor.primary)
                .fixedSize(horizontal: false, vertical: true)
        }
        if let text = warning {
            HStack(alignment: .top, spacing: MonoSpacing.s8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: MonoTypeSize.label2, weight: .semibold))
                    .foregroundStyle(MonoColor.statusLow)
                Text(text)
                    .font(MonoFont.mono(MonoTypeSize.label3))
                    .foregroundStyle(MonoColor.statusLow)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Button { warning = nil } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: MonoTypeSize.label3, weight: .bold))
                        .foregroundStyle(MonoColor.secondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Dismiss RPE check")
            }
            .padding(MonoSpacing.s8)
            .background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.all, style: .continuous))
        }
    }
}

/// Red "REMOVE" strip revealed behind a collapsed card while it is swiped left (M9).
struct SwipeRemoveBackground: View {
    var body: some View {
        Label("REMOVE", systemImage: "trash")
            .font(MonoFont.mono(MonoTypeSize.label2))
            .foregroundStyle(MonoColor.onPrimary)
            .padding(.horizontal, MonoSpacing.s16)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
            .background(MonoColor.statusOver, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
    }
}

/// Exercise photo, or the equipment badge when there is no photo.
struct ExerciseThumbnail: View {
    let exerciseId: String
    let equipment: Equipment?
    let size: CGFloat

    var body: some View {
        if let name = MediaAssets.exerciseThumbnail(forExerciseId: exerciseId), UIImage(named: name) != nil {
            Image(name)
                .resizable().scaledToFill().allowsHitTesting(false)
                .frame(width: size, height: size)
                .clipShape(RoundedRectangle(cornerRadius: MonoRadius.control, style: .continuous))
        } else {
            ZStack {
                Rectangle().fill(MonoColor.surfaceLow)
                Text(WorkoutEstimates.equipmentBadge(for: equipment))
                    .font(MonoFont.display(MonoTypeSize.label1))
                    .foregroundStyle(MonoColor.primary)
            }
            .frame(width: size, height: size)
        }
    }
}

/// Column titles above the set rows: SET · KG/LB · REPS · RPE · CHK.
struct SetTableHeader: View {
    let loadLabel: String

    var body: some View {
        HStack(spacing: MonoSpacing.s4) {
            ForEach(["SET", loadLabel, "REPS", "RPE", "CHK"], id: \.self) { col in
                Text(col)
                    .font(MonoFont.mono(MonoTypeSize.label3))
                    .tracking(1)
                    .foregroundStyle(MonoColor.secondary)
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(.bottom, MonoSpacing.s4)
    }
}

/// "+ ADD SET" under the set rows.
struct AddSetButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: MonoSpacing.s8) {
                Image(systemName: "plus").font(.system(size: MonoTypeSize.label2, weight: .bold))
                Text("ADD SET").font(MonoFont.mono(MonoTypeSize.label2)).tracking(1)
            }
            .foregroundStyle(MonoColor.primary)
            .frame(maxWidth: .infinity, minHeight: 36)
            .background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
        }
        .buttonStyle(.plain)
        .padding(.top, MonoSpacing.s4)
    }
}
