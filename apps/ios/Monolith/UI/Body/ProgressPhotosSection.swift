import DesignSystem
import SwiftUI
import UIKit

/// Private progress photo sets (on this phone only), newest first, with a first-vs-selected compare.
struct ProgressPhotosSection: View {
    @State private var sets = ProgressPhotoStore.shared.sets()
    @State private var comparing: ProgressPhotoSet?
    @State private var pendingDelete: ProgressPhotoSet?

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s8) {
            HStack {
                MonoLabel(text: "PROGRESS PHOTOS")
                Spacer()
                MonoLabel(text: "ON THIS PHONE ONLY · \(sets.count)/\(ProgressPhotoStore.maxSets)")
            }
            if sets.isEmpty {
                Text("Take a photo set once a week, same light and pose, to see change the scale misses.")
                    .font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: MonoSpacing.s8) {
                        ForEach(sets.reversed()) { set in
                            Button { comparing = set } label: { thumb(set) }
                                .buttonStyle(.plain)
                                .contextMenu {
                                    Button("Delete photos", systemImage: "trash", role: .destructive) { pendingDelete = set }
                                }
                        }
                    }
                }
            }
        }
        .onAppear { sets = ProgressPhotoStore.shared.sets() }
        .sheet(item: $comparing) { set in
            ProgressCompareView(first: sets.first ?? set, selected: set)
        }
        .confirmationDialog("Delete this photo set? It can't be undone.",
                            isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }),
                            titleVisibility: .visible) {
            Button("Delete photos", role: .destructive) {
                if let set = pendingDelete { ProgressPhotoStore.shared.delete(id: set.id) }
                sets = ProgressPhotoStore.shared.sets()
                pendingDelete = nil
            }
        }
    }

    private func thumb(_ set: ProgressPhotoSet) -> some View {
        VStack(spacing: MonoSpacing.s4) {
            ProgressPhotoImage(setId: set.id, angle: set.angles.first ?? "FRONT")
                .frame(width: 84, height: 112)
                .clipShape(RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
            Text(set.date.formatted(.dateTime.month(.abbreviated).day()))
                .font(MonoFont.mono(MonoTypeSize.label3)).foregroundStyle(MonoColor.secondary)
        }
    }
}

/// First set next to the selected one, angle by angle.
struct ProgressCompareView: View {
    let first: ProgressPhotoSet
    let selected: ProgressPhotoSet
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: MonoSpacing.s16) {
                    ForEach(selected.angles, id: \.self) { angle in
                        VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                            MonoLabel(text: angle, color: MonoColor.primary)
                            HStack(spacing: MonoSpacing.s8) {
                                column(first, angle)
                                if first.id != selected.id { column(selected, angle) }
                            }
                        }
                    }
                }
                .padding(MonoSpacing.s16)
            }
            .monoScreen()
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
        }
    }

    private func column(_ set: ProgressPhotoSet, _ angle: String) -> some View {
        VStack(spacing: MonoSpacing.s4) {
            ProgressPhotoImage(setId: set.id, angle: angle)
                .aspectRatio(3 / 4, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
            Text(set.date.formatted(.dateTime.month(.abbreviated).day().year()))
                .font(MonoFont.mono(MonoTypeSize.label3)).foregroundStyle(MonoColor.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

struct ProgressPhotoImage: View {
    let setId: UUID
    let angle: String

    var body: some View {
        if let data = ProgressPhotoStore.shared.photo(setId: setId, angle: angle), let img = UIImage(data: data) {
            Image(uiImage: img).resizable().scaledToFill().allowsHitTesting(false)
        } else {
            Rectangle().fill(MonoColor.surfaceContainer)
        }
    }
}

enum ProgressPhotoCompressor {
    /// Downscales to 1600 px on the long edge at JPEG 0.7 (about 300 KB) before saving.
    static func compress(_ data: Data) -> Data {
        guard let image = UIImage(data: data) else { return data }
        let scale = min(1, 1600 / max(image.size.width, image.size.height))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let resized = UIGraphicsImageRenderer(size: size).image { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
        return resized.jpegData(compressionQuality: 0.7) ?? data
    }
}
