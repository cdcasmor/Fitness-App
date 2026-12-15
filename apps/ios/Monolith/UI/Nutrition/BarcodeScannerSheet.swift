import DesignSystem
import SwiftUI
import VisionKit

/// N1: Barcode scanner using VisionKit `DataScannerViewController` with manual barcode fallback.
struct BarcodeScannerSheet: View {
    let servings: Double
    let onFound: (FoodItem) -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var manualCode = ""
    @State private var scannedItem: FoodItem?
    @State private var busy = false
    @State private var statusMessage: String?

    private var scannerAvailable: Bool {
        DataScannerViewController.isSupported && DataScannerViewController.isAvailable
    }

    var body: some View {
        VStack(spacing: 0) {
            nutritionSheetHeader(title: "Scan barcode") { dismiss() }
            ScrollView {
                VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                    if scannerAvailable && scannedItem == nil {
                        VisionBarcodeScannerView { code in
                            Task { await lookup(code) }
                        }
                        .frame(height: 260)
                        .clipped()
                        .overlay(alignment: .leading) { Rectangle().fill(MonoColor.primary).frame(width: 2) }
                    } else if scannedItem == nil {
                        Text("Camera barcode scanner is unavailable on this device. Enter the barcode digits below.")
                            .font(MonoFont.body(MonoTypeSize.label1))
                            .foregroundStyle(MonoColor.secondary)
                    }

                    if let item = scannedItem {
                        matchedCard(item)
                    } else {
                        manualEntrySection
                    }

                    if busy {
                        HStack(spacing: MonoSpacing.s8) {
                            ProgressView().tint(MonoColor.primary)
                            MonoLabel(text: "Looking up Open Food Facts...", color: MonoColor.primary)
                        }
                    } else if let statusMessage {
                        Text(statusMessage)
                            .font(MonoFont.body(MonoTypeSize.label1))
                            .foregroundStyle(MonoColor.secondary)
                    }
                }
                .padding(MonoSpacing.s16)
            }
        }
        .monoScreen()
    }

    private var manualEntrySection: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            StitchInputField(label: "Barcode digits (EAN / UPC)", tag: "", text: $manualCode, keyboard: .numberPad)
            PrimaryButton(title: "Look up barcode →", enabled: !busy && manualCode.filter(\.isNumber).count >= 6) {
                Task { await lookup(manualCode) }
            }
        }
    }

    private func matchedCard(_ item: FoodItem) -> some View {
        let mult = max(0.25, servings)
        return VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            MonoLabel(text: "Open Food Facts match (per 100 g)", color: MonoColor.primary)
            Text(item.name).font(MonoFont.display(MonoTypeSize.headline2)).foregroundStyle(MonoColor.textPrimary)
            Text("\(Int((Double(item.kcal) * mult).rounded())) kcal · P \(Int((item.proteinG * mult).rounded()))g · C \(Int((item.carbsG * mult).rounded()))g · F \(Int((item.fatG * mult).rounded()))g")
                .font(MonoFont.mono(MonoTypeSize.label1))
                .foregroundStyle(MonoColor.secondary)
            PrimaryButton(title: "Log food →") {
                onFound(item)
                dismiss()
            }
            SecondaryButton(title: "Scan another") {
                scannedItem = nil
                manualCode = ""
                statusMessage = nil
            }
        }
        .padding(MonoSpacing.s16)
        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
    }

    private func lookup(_ rawCode: String) async {
        guard !busy else { return }
        let digits = rawCode.filter(\.isNumber)
        guard digits.count >= 6 else { return }
        busy = true
        statusMessage = nil
        defer { busy = false }
        do {
            if let item = try await FoodDatabaseClient().lookupBarcode(digits) {
                scannedItem = item
            } else {
                statusMessage = "Barcode \(digits) not found in Open Food Facts. Try Create custom food."
            }
        } catch AiAuthError.signedOut {
            statusMessage = AiAuthError.signedOut.localizedDescription
        } catch {
            statusMessage = "Couldn't reach food database right now."
        }
    }
}

/// UIViewControllerRepresentable wrapping VisionKit `DataScannerViewController` for barcode scanning.
struct VisionBarcodeScannerView: UIViewControllerRepresentable {
    let onBarcode: (String) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onBarcode: onBarcode) }

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let controller = DataScannerViewController(
            recognizedDataTypes: [.barcode()],
            qualityLevel: .balanced,
            recognizesMultipleItems: false,
            isHighFrameRateTrackingEnabled: false,
            isHighlightingEnabled: true
        )
        controller.delegate = context.coordinator
        try? controller.startScanning()
        return controller
    }

    func updateUIViewController(_ uiViewController: DataScannerViewController, context: Context) {}

    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        let onBarcode: (String) -> Void
        private var lastCode: String?

        init(onBarcode: @escaping (String) -> Void) { self.onBarcode = onBarcode }

        func dataScanner(_ dataScanner: DataScannerViewController,
                         didAdd addedItems: [RecognizedItem],
                         allItems: [RecognizedItem]) {
            for item in addedItems {
                if case .barcode(let barcode) = item,
                   let payload = barcode.payloadStringValue,
                   payload != lastCode {
                    lastCode = payload
                    dataScanner.stopScanning()
                    onBarcode(payload)
                    return
                }
            }
        }
    }
}
