import SwiftUI

/// A photo taken (or picked from the library) in the camera-first flow.
struct CapturedPhoto: Identifiable {
    let id = UUID()
    let data: Data
}

extension View {
    /// Camera-first photo actions (owner, 22 Dec): a "photo" menu row opens the live camera straight away,
    /// with the library button bottom-left, and only shows the follow-up sheet once there is a photo.
    /// Closing the camera without a photo returns to where the user was.
    func cameraFirst<Sheet: View>(_ isPresented: Binding<Bool>, title: String,
                                  @ViewBuilder sheet: @escaping (Data) -> Sheet) -> some View {
        modifier(CameraFirstModifier(isPresented: isPresented, title: title, sheet: sheet))
    }
}

private struct CameraFirstModifier<Sheet: View>: ViewModifier {
    @Binding var isPresented: Bool
    let title: String
    let sheet: (Data) -> Sheet
    @State private var pending: Data?
    @State private var photo: CapturedPhoto?

    func body(content: Content) -> some View {
        content
            .fullScreenCover(isPresented: $isPresented, onDismiss: {
                if let pending { photo = CapturedPhoto(data: pending) }
                pending = nil
            }) {
                LiveCameraView(title: title) { DocumentFrameGuide() } onFinish: { data in
                    pending = data
                    isPresented = false
                }
            }
            .sheet(item: $photo) { sheet($0.data) }
    }
}
