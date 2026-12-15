import DesignSystem
import SwiftUI

/// R4-6: workout detail for an alternative — hero photo, icon meta rows, block list,
/// and one pinned capsule "Start workout" button.
struct AlternativeDetailView: View {
    let item: LibraryCatalog.ProtocolItem
    let onStart: (LibraryCatalog.ProtocolItem) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                AlternativeCard(item: item, width: nil, height: 280)
                VStack(alignment: .leading, spacing: MonoSpacing.s12) {
                    metaRow("clock", "Duration", "\(item.durationMinutes) min")
                    metaRow("flame", "Intensity", AlternativeGroups.intensity(for: item))
                    metaRow("figure.strengthtraining.traditional", "Focus", item.muscleTags.map(\.capitalized).joined(separator: ", "))
                    metaRow("timer", "Format", "\(item.timedBlocks.filter { !$0.isRest }.count) guided blocks, auto-advancing")
                }
                Text(item.overview)
                    .font(MonoFont.body(MonoTypeSize.label1))
                    .foregroundStyle(MonoColor.secondary)
                VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                    MonoLabel(text: "Blocks", color: MonoColor.secondary)
                    ForEach(Array(item.blocks.enumerated()), id: \.offset) { index, block in
                        HStack(alignment: .firstTextBaseline, spacing: MonoSpacing.s12) {
                            Text(String(format: "%02d", index + 1))
                                .font(MonoFont.mono(MonoTypeSize.label2)).foregroundStyle(MonoColor.primary)
                            Text(block).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
                        }
                    }
                }
                .padding(MonoSpacing.s12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
            }
            .padding(MonoSpacing.s16)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            PrimaryButton(title: "Start workout") {
                dismiss()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { onStart(item) }
            }
            .padding(MonoSpacing.s16)
            .background(MonoColor.bgBase)
        }
        .monoScreen()
        .navigationBarTitleDisplayMode(.inline)
    }

    private func metaRow(_ symbol: String, _ label: String, _ value: String) -> some View {
        HStack(spacing: MonoSpacing.s12) {
            Image(systemName: symbol)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(MonoColor.primary)
                .frame(width: 36, height: 36)
                .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.control, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(MonoFont.mono(MonoTypeSize.label3)).foregroundStyle(MonoColor.secondary)
                Text(value).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary).lineLimit(2)
            }
        }
    }
}
