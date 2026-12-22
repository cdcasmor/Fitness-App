import DesignSystem
import PhotosUI
import SwiftUI
import UIKit

/// AI4 (F-14): InBody / DEXA printout scan capture & editable anchor confirmation sheet.
struct ScanAnchorSheet: View {
    let onSavedAnchor: (BodyCompSmoothing.Reading) -> Void
    var initialPhoto: Data? = nil
    @Environment(\.dismiss) private var dismiss

    @State private var modality = "inbody"
    @State private var pickedPhoto: PhotosPickerItem?
    @State private var showCamera = false
    @State private var scanImageData: Data?
    @State private var weightText = ""
    @State private var bodyFatText = ""
    @State private var smmText = ""
    @State private var statusNote: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                    VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                        AILabel(text: "Body scan anchor")
                        MonoHeading(text: "InBody or DEXA scan", size: MonoTypeSize.display3)
                    }

                    Text("Capture or pick a printout photo, then verify or edit the extracted values before saving as a scan anchor.")
                        .font(MonoFont.body(MonoTypeSize.label1))
                        .foregroundStyle(MonoColor.secondary)

                    HStack(spacing: MonoSpacing.s8) {
                        modalityChip("inbody", label: "INBODY")
                        modalityChip("dexa", label: "DEXA")
                        modalityChip("other", label: "OTHER")
                    }

                    let hasScanPhoto = scanImageData != nil
                    HStack(spacing: MonoSpacing.s8) {
                        if CameraPickerView.isCameraAvailable {
                            SecondaryButton(title: "Take photo") { showCamera = true }
                        }
                        PhotosPicker(selection: $pickedPhoto, matching: .images) {
                            Text(hasScanPhoto ? "CHANGE PHOTO" : "CHOOSE PRINTOUT")
                                .font(MonoFont.mono(MonoTypeSize.label2))
                                .foregroundStyle(MonoColor.textPrimary)
                                .frame(maxWidth: .infinity, minHeight: 48)
                                .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                        }
                    }

                    if let data = scanImageData, let img = UIImage(data: data) {
                        Image(uiImage: img)
                            .resizable().scaledToFill().allowsHitTesting(false)
                            .frame(maxWidth: .infinity, maxHeight: 160).clipped()
                    }

                    if let statusNote {
                        Text(statusNote).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.primary)
                    } else if AiAuthToken.loadAccessToken() == nil {
                        Text(AiAuthError.signedOut.localizedDescription)
                            .font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.primary)
                    }

                    MonoField(label: "BODY FAT % (REQUIRED)", text: $bodyFatText, keyboard: .decimalPad)
                    MonoField(label: "WEIGHT (KG)", text: $weightText, keyboard: .decimalPad)
                    MonoField(label: "SKELETAL MUSCLE MASS (KG)", text: $smmText, keyboard: .decimalPad)

                    PrimaryButton(
                        title: "Save scan anchor →",
                        enabled: parsedDouble(bodyFatText).map { $0 >= 3 && $0 <= 65 } ?? false
                    ) {
                        saveAnchor()
                    }
                }
                .padding(MonoSpacing.s16)
            }
            .monoScreen()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("CLOSE") { dismiss() }
                        .font(MonoFont.mono(MonoTypeSize.label2))
                        .foregroundStyle(MonoColor.secondary)
                }
            }
            .fullScreenCover(isPresented: $showCamera) {
                LiveCameraView(title: "SCAN PRINTOUT") { DocumentFrameGuide() } onFinish: { data in
                    showCamera = false
                    if let data { attachScanPhoto(data) }
                }
            }
            .onAppear { if let initialPhoto, scanImageData == nil { attachScanPhoto(initialPhoto) } }
            .onChange(of: pickedPhoto) { _, item in
                Task {
                    if let data = try? await item?.loadTransferable(type: Data.self) {
                        attachScanPhoto(data)
                    }
                }
            }
        }
    }

    private func modalityChip(_ value: String, label: String) -> some View {
        let active = modality == value
        return Button { modality = value } label: {
            Text(label)
                .font(MonoFont.mono(MonoTypeSize.label2))
                .foregroundStyle(active ? MonoColor.onPrimary : MonoColor.secondary)
                .frame(maxWidth: .infinity, minHeight: 38)
                .background(active ? MonoColor.primary : MonoColor.surfaceContainer, in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private func attachScanPhoto(_ data: Data) {
        scanImageData = data
        statusNote = AiAuthToken.loadAccessToken() == nil
            ? AiAuthError.signedOut.localizedDescription
            : "Printout attached privately. Confirm or adjust the values below to save your scan anchor."
    }

    private func parsedDouble(_ text: String) -> Double? {
        Double(text.replacingOccurrences(of: ",", with: ".").trimmingCharacters(in: .whitespaces))
    }

    private func saveAnchor() {
        guard let bf = parsedDouble(bodyFatText) else { return }
        let reading = BodyCompSmoothing.Reading(
            recordedAt: .now,
            rawBfPct: BodyCompSmoothing.roundTenth(bf),
            smoothedBfPct: BodyCompSmoothing.roundTenth(bf),
            confidence: 0.98,
            isScanAnchor: true,
            modality: modality,
            weightKg: parsedDouble(weightText),
            skeletalMuscleMassKg: parsedDouble(smmText)
        )
        BodyCompStore.shared.append(reading)
        onSavedAnchor(reading)
        dismiss()
    }
}
