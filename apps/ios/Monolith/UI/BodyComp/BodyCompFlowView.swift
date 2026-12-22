import DesignSystem
import SwiftUI

/// NavigationStack container for Check-In Due Lock -> Guided 3-Angle / InBody Scan -> Result flow.
struct BodyCompFlowView: View {
    let week: Int
    let weightKg: Double
    let onClose: () -> Void
    /// From the + menus: skip the intro and open the camera (owner, 22 Dec).
    var startsInCamera = false
    @State private var path: [Route] = []
    @State private var readings: [BodyCompSmoothing.Reading] = BodyCompStore.shared.loadAll()
    @State private var pendingPhotos: [String: Data]?
    @State private var oldestToDelete: UUID?

    enum Route: Hashable {
        case capture
        case result
    }

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if startsInCamera {
                    capture(opensCamera: true)
                } else {
                    CheckInDueLockView(week: week, onStartCheckIn: { path.append(.capture) }, onDismiss: onClose)
                }
            }
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .capture:
                    capture(opensCamera: false)
                case .result:
                    BodyCompResultView(
                        preview: BodyCompSmoothing.makePreview(from: readings, weightKg: weightKg),
                        onSave: onClose
                    )
                }
            }
        }
        .tint(MonoColor.primary)
        .confirmationDialog(
            "You have \(ProgressPhotoStore.maxSets) photo sets on this phone. Delete the oldest set to save this one?",
            isPresented: Binding(get: { oldestToDelete != nil }, set: { if !$0 { oldestToDelete = nil } }),
            titleVisibility: .visible
        ) {
            Button("Delete oldest and save", role: .destructive) {
                if let id = oldestToDelete { ProgressPhotoStore.shared.delete(id: id) }
                oldestToDelete = nil
                if let photos = pendingPhotos { store(photos) }
            }
            Button("Don't save photos", role: .cancel) {
                oldestToDelete = nil
                pendingPhotos = nil
                finish()
            }
        }
    }

    private func capture(opensCamera: Bool) -> some View {
        BodyCompCaptureView(
            onFinishCapture: { photos in savePhotos(photos) },
            onSavedScanAnchor: { _ in
                readings = BodyCompStore.shared.loadAll()
                path.append(.result)
            },
            onClose: onClose,
            opensCamera: opensCamera
        )
    }

    /// D-55 guardrails: compressed, on this phone only, one set per week (a second set that week
    /// replaces the first), at most 12 sets (asks before deleting the oldest).
    private func savePhotos(_ captured: [BodyCompModels.CaptureAngle: Data]) {
        let photos = Dictionary(uniqueKeysWithValues: captured.filter { $0.value.count > 16 }
            .map { ($0.key.title, ProgressPhotoCompressor.compress($0.value)) })
        guard !photos.isEmpty else { return finish() }
        if case let .needsRoom(oldest) = ProgressPhotoStore.shared.decision() {
            pendingPhotos = photos
            oldestToDelete = oldest
        } else {
            store(photos)
        }
    }

    private func store(_ photos: [String: Data]) {
        ProgressPhotoStore.shared.save(photos: photos)
        pendingPhotos = nil
        finish()
    }

    private func finish() {
        readings = BodyCompStore.shared.loadAll()
        path.append(.result)
    }
}
