import AVFoundation
import DesignSystem
import PhotosUI
import SwiftUI

/// U4: full-screen live camera — shutter, flip, flash, 3-2-1 timer, upload from library, retake/use.
/// The guide overlay (silhouette or document frame) only helps framing; it is never part of the photo.
struct LiveCameraView<Guide: View>: View {
    var title: String
    var allowTimer = false
    @ViewBuilder var guide: () -> Guide
    let onFinish: (Data?) -> Void

    @State private var camera = CameraController()
    @State private var authorized: Bool?
    @State private var flash = false
    @State private var useTimer = false
    @State private var countdown: Int?
    @State private var captured: Data?
    @State private var picked: PhotosPickerItem?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let captured, let image = UIImage(data: captured) {
                Image(uiImage: image).resizable().scaledToFit().ignoresSafeArea()
            } else if authorized == true {
                CameraPreview(session: camera.session).ignoresSafeArea()
                guide().allowsHitTesting(false)
            } else if authorized == false {
                deniedState
            }
            if let countdown {
                Text("\(countdown)").font(MonoFont.display(120)).foregroundStyle(MonoColor.primary)
            }
            VStack { topBar; Spacer(); bottomBar }.padding(MonoSpacing.s16)
        }
        .statusBarHidden()
        .task {
            authorized = await CameraController.authorize()
            if authorized == true { camera.start(position: .back) }
        }
        .onDisappear { camera.stop() }
        .onChange(of: picked) { _, item in
            Task { if let data = try? await item?.loadTransferable(type: Data.self) { captured = data } }
        }
    }

    private var topBar: some View {
        HStack {
            circleButton("xmark", label: "Close") { onFinish(nil) }
            Spacer()
            Text(title).font(MonoFont.mono(MonoTypeSize.label1)).foregroundStyle(.white)
            Spacer()
            if captured == nil {
                circleButton(flash ? "bolt.fill" : "bolt.slash", label: "Flash") { flash.toggle() }
            } else {
                Color.clear.frame(width: 44, height: 44)
            }
        }
    }

    @ViewBuilder private var bottomBar: some View {
        if captured != nil {
            HStack(spacing: MonoSpacing.s16) {
                SecondaryButton(title: "Retake") { captured = nil }
                PrimaryButton(title: "Use photo") { onFinish(captured) }
            }
        } else {
            HStack {
                PhotosPicker(selection: $picked, matching: .images) {
                    Image(systemName: "photo.on.rectangle").font(.system(size: 22)).foregroundStyle(.white)
                        .frame(width: 52, height: 52).background(.ultraThinMaterial, in: Circle())
                }
                .accessibilityLabel("Upload from library")
                Spacer()
                Button(action: shoot) {
                    Circle().fill(.white).frame(width: 72, height: 72)
                        .overlay(Circle().stroke(MonoColor.primary, lineWidth: 4).frame(width: 84, height: 84))
                }
                .accessibilityLabel("Take photo")
                .disabled(authorized != true || countdown != nil)
                Spacer()
                VStack(spacing: MonoSpacing.s8) {
                    if allowTimer {
                        circleButton(useTimer ? "timer" : "timer.circle", label: "3 second timer") { useTimer.toggle() }
                    }
                    circleButton("arrow.triangle.2.circlepath.camera", label: "Flip camera") {
                        camera.start(position: camera.position == .back ? .front : .back)
                    }
                }
            }
        }
    }

    private var deniedState: some View {
        VStack(spacing: MonoSpacing.s16) {
            Text("Camera access is off. Turn it on in Settings, or upload a photo instead.")
                .font(MonoFont.body()).foregroundStyle(.white).multilineTextAlignment(.center)
            PrimaryButton(title: "Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
            }
        }
        .padding(MonoSpacing.s24)
    }

    private func shoot() {
        guard useTimer else { return take() }
        Task { @MainActor in
            for n in stride(from: 3, through: 1, by: -1) {
                countdown = n
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                try? await Task.sleep(for: .seconds(1))
            }
            countdown = nil
            take()
        }
    }

    private func take() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        camera.capture(flash: flash) { data in captured = data }
    }

    private func circleButton(_ icon: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 18, weight: .semibold)).foregroundStyle(.white)
                .frame(width: 44, height: 44).background(.ultraThinMaterial, in: Circle())
        }
        .accessibilityLabel(label)
    }
}

/// Live preview layer for the capture session.
struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {}
}

/// U4: translucent framing guide for printouts and meals.
struct DocumentFrameGuide: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 12)
            .stroke(MonoColor.primary.opacity(0.8), style: StrokeStyle(lineWidth: 2, dash: [10, 8]))
            .padding(.horizontal, 32).padding(.vertical, 160)
    }
}
