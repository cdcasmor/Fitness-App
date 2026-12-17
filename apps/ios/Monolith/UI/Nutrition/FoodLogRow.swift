import DesignSystem
import SwiftUI

/// A logged meal. Tap to show what it was made of (when a breakdown was kept); long-press to delete.
struct FoodLogRow: View {
    let entry: FoodEntry
    let onDelete: () -> Void
    @State private var expanded = false

    var body: some View {
        let items = entry.items
        VStack(alignment: .leading, spacing: MonoSpacing.s8) {
            HStack {
                VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                    Text(entry.name.uppercased())
                        .font(MonoFont.mono(MonoTypeSize.label1))
                        .foregroundStyle(MonoColor.textPrimary)
                    Text("P \(Int(entry.proteinG))G · C \(Int(entry.carbsG))G · F \(Int(entry.fatG))G")
                        .font(MonoFont.mono(MonoTypeSize.label3))
                        .foregroundStyle(MonoColor.secondary)
                }
                Spacer()
                MonoLabel(text: "\(entry.kcal) KCAL", color: MonoColor.primary)
                if !items.isEmpty {
                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: MonoTypeSize.label3, weight: .semibold))
                        .foregroundStyle(MonoColor.secondary)
                }
            }
            if expanded {
                ForEach(items) { item in FoodItemLineRow(item: item) }
            }
        }
        .padding(MonoSpacing.s12)
        .monoGlassTile()
        .contentShape(Rectangle())
        .onTapGesture { if !items.isEmpty { withAnimation(.easeOut(duration: 0.2)) { expanded.toggle() } } }
        .contextMenu {
            Button("Delete", role: .destructive, action: onDelete)
        }
        .accessibilityHint(items.isEmpty ? "" : "Shows what this meal was made of")
    }
}

/// "ROAST CHICKEN   180 G · 300 KCAL" with its macros underneath.
struct FoodItemLineRow: View {
    let item: FoodItemLine

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(item.name)
                    .font(MonoFont.body(MonoTypeSize.label1))
                    .foregroundStyle(MonoColor.textPrimary)
                Spacer()
                Text("\(Int(item.grams.rounded())) G · \(item.kcal) KCAL")
                    .font(MonoFont.mono(MonoTypeSize.label3))
                    .foregroundStyle(MonoColor.textPrimary)
            }
            Text("P \(Int(item.protein.rounded()))G · C \(Int(item.carbs.rounded()))G · F \(Int(item.fat.rounded()))G")
                .font(MonoFont.mono(MonoTypeSize.label3))
                .foregroundStyle(MonoColor.secondary)
        }
        .padding(.top, MonoSpacing.s4)
        .overlay(alignment: .top) { Rectangle().fill(MonoColor.surfaceHighest).frame(height: 1) }
    }
}
