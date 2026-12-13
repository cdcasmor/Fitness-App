import DesignSystem
import SwiftUI

/// NavigationStack container for Check-In Due Lock -> Guided 3-Angle / InBody Scan -> Result flow.
struct BodyCompFlowView: View {
    let week: Int
    let weightKg: Double
    let onClose: () -> Void
    @State private var path: [Route] = []
    @State private var readings: [BodyCompSmoothing.Reading] = BodyCompStore.shared.loadAll()

    enum Route: Hashable {
        case capture
        case result
    }

    var body: some View {
        NavigationStack(path: $path) {
            CheckInDueLockView(
                week: week,
                onStartCheckIn: { path.append(.capture) },
                onDismiss: onClose
            )
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .capture:
                    BodyCompCaptureView(
                        onFinishCapture: { _ in
                            readings = BodyCompStore.shared.loadAll()
                            path.append(.result)
                        },
                        onSavedScanAnchor: { _ in
                            readings = BodyCompStore.shared.loadAll()
                            path.append(.result)
                        },
                        onClose: onClose
                    )
                case .result:
                    BodyCompResultView(
                        preview: BodyCompSmoothing.makePreview(from: readings, weightKg: weightKg),
                        onSave: onClose
                    )
                }
            }
        }
        .tint(MonoColor.primary)
    }
}
