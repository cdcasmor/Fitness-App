import DesignSystem
import SwiftUI

/// L1: Stitch search field ("FILTER BY PROTOCOL OR MUSCLE") and category chips (ALL / STRENGTH / ENDURANCE).
struct LibraryFilterHeader: View {
    @Binding var query: String
    @Binding var filter: LibraryCatalog.Filter
    @FocusState private var searchFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            searchBar
            categoryChips
        }
    }

    private var searchBar: some View {
        HStack(spacing: MonoSpacing.s8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: MonoTypeSize.label1, weight: .semibold))
                .foregroundStyle(searchFocused ? MonoColor.primary : MonoColor.secondary)
            TextField(
                "",
                text: $query,
                prompt: Text("FILTER BY PROTOCOL OR MUSCLE")
                    .font(MonoFont.mono(MonoTypeSize.label2))
                    .foregroundStyle(MonoColor.secondary)
            )
            .focused($searchFocused)
            .font(MonoFont.mono(MonoTypeSize.label1))
            .foregroundStyle(MonoColor.textPrimary)
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)
            if !query.isEmpty {
                Button { query = "" } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: MonoTypeSize.label2, weight: .bold))
                        .foregroundStyle(MonoColor.secondary)
                }
                .buttonStyle(.plain)
            } else {
                Text("INPUT_01")
                    .font(MonoFont.mono(MonoTypeSize.label3))
                    .foregroundStyle(MonoColor.secondary)
            }
        }
        .padding(MonoSpacing.s12)
        .background(MonoColor.surfaceHigh)
        .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
        .overlay(alignment: .bottom) {
            if searchFocused || !query.isEmpty {
                Rectangle().fill(MonoColor.primary).frame(height: 2)
            }
        }
    }

    private var categoryChips: some View {
        HStack(spacing: MonoSpacing.s8) {
            ForEach(LibraryCatalog.Filter.allCases) { item in
                let active = filter == item
                Button { filter = item } label: {
                    Text(item.rawValue)
                        .font(MonoFont.mono(MonoTypeSize.label2))
                        .tracking(1)
                        .padding(.horizontal, MonoSpacing.s12)
                        .padding(.vertical, MonoSpacing.s8)
                        .foregroundStyle(active ? MonoColor.onPrimary : MonoColor.secondary)
                        .background(active ? MonoColor.primary : MonoColor.surfaceLow)
                        .overlay(Rectangle().stroke(active ? MonoColor.primary : MonoColor.outlineGhost, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
            Spacer()
        }
    }
}

/// Detail sheet for standalone on-device conditioning/endurance protocols.
struct ProtocolPreviewSheet: View {
    let item: LibraryCatalog.ProtocolItem
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                HStack {
                    MonoLabel(text: "PROTOCOL // \(item.category.rawValue)", color: MonoColor.primary)
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .foregroundStyle(MonoColor.secondary)
                            .frame(width: 36, height: 36)
                            .background(MonoColor.surfaceLow)
                            .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
                MonoHeading(text: item.title, size: MonoTypeSize.display3)
                MonoLabel(text: item.tagSummary, color: MonoColor.secondary)
                Text(item.overview).font(MonoFont.body()).foregroundStyle(MonoColor.textPrimary)
                MonoLabel(text: "01. STRUCTURE")
                ForEach(item.blocks, id: \.self) { block in
                    Text(block)
                        .font(MonoFont.mono(MonoTypeSize.label1))
                        .foregroundStyle(MonoColor.textPrimary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(MonoSpacing.s12)
                        .background(MonoColor.surfaceContainer)
                        .overlay(alignment: .leading) { Rectangle().fill(MonoColor.primary).frame(width: 2) }
                }
                Text("Standalone endurance logging and AI Refine arrive in M3–M7.")
                    .font(MonoFont.body(MonoTypeSize.label1))
                    .foregroundStyle(MonoColor.secondary)
                PrimaryButton(title: "Close") { dismiss() }
            }
            .padding(MonoSpacing.s24)
        }
        .monoScreen()
    }
}

/// Sheet opened by the square lime FAB `+` button.
struct LibraryQuickSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s16) {
            HStack {
                MonoLabel(text: "LIBRARY // QUICK ACTION", color: MonoColor.primary)
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .foregroundStyle(MonoColor.secondary)
                        .frame(width: 36, height: 36)
                        .background(MonoColor.surfaceLow)
                        .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
            MonoHeading(text: "Custom & AI Protocols", size: MonoTypeSize.display3)
            Text("Your active 6-week block runs offline with full NSOD progression. Natural-language Refine and custom protocol builder ship in M3–M7.")
                .font(MonoFont.body())
                .foregroundStyle(MonoColor.secondary)
            Spacer()
            PrimaryButton(title: "Done") { dismiss() }
        }
        .padding(MonoSpacing.s24)
        .monoScreen()
    }
}
