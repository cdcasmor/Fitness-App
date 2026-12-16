import DesignSystem
import SwiftUI

/// R4-6: photo-led card — full-bleed image, bottom gradient, title + meta overlaid.
struct AlternativeCard: View {
    let item: LibraryCatalog.ProtocolItem
    var width: CGFloat? = 220
    var height: CGFloat = 150

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            Image(AlternativeGroups.heroAsset(forId: item.id))
                .resizable().scaledToFill().allowsHitTesting(false)
                .frame(width: width, height: height).frame(maxWidth: width == nil ? .infinity : nil)
                .clipped()
            LinearGradient(colors: [.clear, MonoColor.bgBase.opacity(0.9)], startPoint: .center, endPoint: .bottom)
            Image(systemName: AlternativeGroups.symbol(forId: item.id))
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(MonoColor.primary)
                .padding(MonoSpacing.s12)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title.capitalized)
                    .font(MonoFont.display(MonoTypeSize.headline2))
                    .foregroundStyle(MonoColor.textPrimary).lineLimit(1)
                Text("\(item.durationMinutes) min · \(AlternativeGroups.intensity(for: item))")
                    .font(MonoFont.mono(MonoTypeSize.label2))
                    .foregroundStyle(MonoColor.secondary)
            }
            .padding(MonoSpacing.s12)
        }
        .frame(width: width, height: height)
        .frame(maxWidth: width == nil ? .infinity : nil)
        .clipShape(RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// R4-6: one horizontal carousel with a section label and "View all".
struct AlternativeCarousel: View {
    let section: AlternativeGroups.Section
    let onStart: (LibraryCatalog.ProtocolItem) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s8) {
            HStack {
                Text(section.title).font(MonoFont.display(MonoTypeSize.headline2)).foregroundStyle(MonoColor.textPrimary)
                Spacer()
                NavigationLink { AlternativesListView(section: section, onStart: onStart) } label: {
                    Text("View all").font(MonoFont.mono(MonoTypeSize.label1)).foregroundStyle(MonoColor.primary)
                }
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: MonoSpacing.s12) {
                    ForEach(section.items) { item in
                        NavigationLink { AlternativeDetailView(item: item, onStart: onStart) } label: {
                            AlternativeCard(item: item)
                        }.buttonStyle(.plain)
                    }
                }
            }
            .scrollClipDisabled()
        }
    }
}

/// R4-6: "View all" — the section's alternatives as full-width photo cards.
struct AlternativesListView: View {
    let section: AlternativeGroups.Section
    let onStart: (LibraryCatalog.ProtocolItem) -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: MonoSpacing.s12) {
                ForEach(section.items) { item in
                    NavigationLink { AlternativeDetailView(item: item, onStart: onStart) } label: {
                        AlternativeCard(item: item, width: nil, height: 180)
                    }.buttonStyle(.plain)
                }
            }
            .padding(MonoSpacing.s16)
        }
        .monoScreen()
        .navigationTitle(section.title)
    }
}
