import DesignSystem
import SwiftUI

/// NavigationStack container for the UI-only Check-In Due Lock -> 3-Angle Capture -> Result flow.
/// Preserves native iOS glass back navigation between steps.
struct BodyCompFlowView: View {
    let week: Int
    let weightKg: Double
    let onClose: () -> Void
    @State private var path: [Route] = []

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
                        onFinishCapture: { path.append(.result) },
                        onClose: onClose
                    )
                case .result:
                    BodyCompResultView(
                        preview: BodyCompModels.ResultPreview.placeholder(weightKg: weightKg),
                        onSave: onClose
                    )
                }
            }
        }
        .tint(MonoColor.primary)
    }
}
