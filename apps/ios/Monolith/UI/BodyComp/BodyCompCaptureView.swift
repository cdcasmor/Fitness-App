import DesignSystem
import PhotosUI
import SwiftUI
import UIKit

/// AI4 (F-14): Guided 3-angle FRONT/SIDE/BACK camera/library capture with outline overlay
/// plus InBody/DEXA scan anchor entry. Photos stay private.
struct BodyCompCaptureView: View {
    let onFinishCapture: ([BodyCompModels.CaptureAngle: Data]) -> Void
    let onSavedScanAnchor: (BodyCompSmoothing.Reading) -> Void
    let onClose: () -> Void
    /// From a + menu (22 Dec): camera at once, then straight on to the next angle.
    var opensCamera = false

    @State private var currentAngle: BodyCompModels.CaptureAngle = .front
    @State private var capturedPhotos: [BodyCompModels.CaptureAngle: Data] = [:]
    @State private var timerEnabled = true
    @State private var showCamera = false
    @State private var showScanSheet = false
    @State private var pickedItem: PhotosPickerItem?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                angleStrip
                viewfinderCard
                Text("Photos are private, encrypted, and never used to train AI.")
                    .font(MonoFont.mono(MonoTypeSize.label2))
                    .foregroundStyle(MonoColor.secondary)
                if AiAuthToken.loadAccessToken() == nil {
                    Text(AiAuthError.signedOut.localizedDescription)
                        .font(MonoFont.body(MonoTypeSize.label1))
                        .foregroundStyle(MonoColor.primary)
                }

                HStack(spacing: MonoSpacing.s8) {
                    PrimaryButton(title: "Capture \(currentAngle.title)") {
                        if CameraPickerView.isCameraAvailable {
                            showCamera = true
                        } else {
                            // Simulator fallback keeps angle progression testable without hardware camera.
                            recordCapture(Data([0xFF, 0xD8]))
                        }
                    }
                    PhotosPicker(selection: $pickedItem, matching: .images) {
                        Image(systemName: "photo.on.rectangle")
                            .font(.system(size: MonoTypeSize.headline2, weight: .semibold))
                            .foregroundStyle(MonoColor.primary)
                            .frame(width: 52, height: 52)
                            .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                    }
                }

                SecondaryButton(title: "Use a scan instead (InBody / DEXA)") {
                    showScanSheet = true
                }
            }
            .padding(MonoSpacing.s16)
        }
        .monoScreen()
        .toolbarBackground(MonoColor.bgBase, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .principal) {
                MonoLabel(text: "Body check-in", color: MonoColor.primary)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button(action: onClose) {
                    Image(systemName: "xmark").foregroundStyle(MonoColor.secondary)
                }
            }
        }
        .fullScreenCover(isPresented: $showCamera) {
            LiveCameraView(title: "\(currentAngle.title) PHOTO", allowTimer: true) {
                silhouetteGuide.scaleEffect(3.2)
            } onFinish: { data in
                showCamera = false
                if let data { recordCapture(data) }
            }
        }
        .sheet(isPresented: $showScanSheet) {
            ScanAnchorSheet { reading in
                onSavedScanAnchor(reading)
            }
        }
        .onAppear { if opensCamera, capturedPhotos.isEmpty, CameraPickerView.isCameraAvailable { showCamera = true } }
        .onChange(of: pickedItem) { _, item in
            Task {
                if let data = try? await item?.loadTransferable(type: Data.self) {
                    recordCapture(data)
                }
            }
        }
    }

    private var angleStrip: some View {
        HStack(spacing: MonoSpacing.s8) {
            ForEach(BodyCompModels.CaptureAngle.allCases) { angle in
                let isCurrent = angle == currentAngle
                let isDone = capturedPhotos[angle] != nil
                Button { currentAngle = angle } label: {
                    HStack {
                        Text(angle.title)
                            .font(MonoFont.mono(MonoTypeSize.label2))
                            .foregroundStyle(isCurrent || isDone ? MonoColor.primary : MonoColor.secondary)
                        Spacer()
                        if isDone {
                            Image(systemName: "checkmark.circle")
                                .font(.system(size: MonoTypeSize.label1))
                                .foregroundStyle(MonoColor.primary)
                        } else if isCurrent {
                            Rectangle().fill(MonoColor.primary).frame(width: 8, height: 8)
                        } else {
                            Text(angle.stepNumber)
                                .font(MonoFont.mono(MonoTypeSize.label3))
                                .foregroundStyle(MonoColor.secondary)
                        }
                    }
                    .padding(.horizontal, MonoSpacing.s8)
                    .padding(.vertical, MonoSpacing.s12)
                    .background(isCurrent ? MonoColor.surfaceContainer : MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                    .overlay(alignment: .leading) {
                        if isDone { Rectangle().fill(MonoColor.primary).frame(width: 2) }
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var viewfinderCard: some View {
        ZStack {
            if let data = capturedPhotos[currentAngle], let img = UIImage(data: data) {
                Image(uiImage: img).resizable().scaledToFill().allowsHitTesting(false).frame(height: 340).clipped().opacity(0.65)
            } else {
                Rectangle().fill(MonoColor.bgBase)
            }
            silhouetteGuide
            VStack {
                HStack {
                    Text(currentAngle.cameraTag)
                        .font(MonoFont.mono(MonoTypeSize.label3))
                        .foregroundStyle(MonoColor.secondary)
                    Spacer()
                    Button { timerEnabled.toggle() } label: {
                        HStack(spacing: MonoSpacing.s4) {
                            Image(systemName: "timer")
                            Text(timerEnabled ? "5S TIMER" : "TIMER OFF")
                        }
                        .font(MonoFont.mono(MonoTypeSize.label3))
                        .foregroundStyle(timerEnabled ? MonoColor.primary : MonoColor.secondary)
                        .padding(.horizontal, MonoSpacing.s8)
                        .padding(.vertical, MonoSpacing.s4)
                        .background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
                HStack(spacing: MonoSpacing.s8) {
                    cueChip("SAME LIGHT")
                    cueChip("HIP HEIGHT")
                    cueChip("FITTED CLOTHING")
                }
            }
            .padding(MonoSpacing.s12)
        }
        .frame(height: 340)
    }

    private var silhouetteGuide: some View {
        VStack(spacing: MonoSpacing.s4) {
            Circle().stroke(MonoColor.primary, lineWidth: 1.5).frame(width: 26, height: 26)
            Rectangle()
                .stroke(MonoColor.primary, style: StrokeStyle(lineWidth: 1.5, dash: currentAngle == .side ? [4, 3] : []))
                .frame(width: currentAngle == .side ? 34 : 58, height: 84)
            Rectangle()
                .stroke(MonoColor.primary, lineWidth: 1.5)
                .frame(width: currentAngle == .side ? 26 : 44, height: 76)
        }
        .offset(y: -14)
    }

    private func cueChip(_ text: String) -> some View {
        Text(text)
            .font(MonoFont.mono(MonoTypeSize.label3))
            .foregroundStyle(MonoColor.textPrimary)
            .padding(.horizontal, MonoSpacing.s8)
            .padding(.vertical, MonoSpacing.s4)
            .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
    }

    private func recordCapture(_ data: Data) {
        capturedPhotos[currentAngle] = data
        if let next = currentAngle.next {
            currentAngle = next
            if opensCamera, CameraPickerView.isCameraAvailable { DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { showCamera = true } }
        } else {
            onFinishCapture(capturedPhotos)
        }
    }
}
