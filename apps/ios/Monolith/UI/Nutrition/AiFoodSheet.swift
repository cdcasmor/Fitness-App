import DesignSystem
import PhotosUI
import SwiftUI
import UIKit

/// AI3 (F-13): Meal logging via text or photo with editable macro confirmation. Never auto-logs.
struct AiFoodSheet: View {
    let units: Units
    let onConfirm: (FoodEntry) -> Void
    var initialPhoto: Data? = nil
    @Environment(\.dismiss) private var dismiss

    @State private var mealText = ""
    @State private var pickedItem: PhotosPickerItem?
    @State private var showCamera = false
    @State private var selectedImageData: Data?
    @State private var busy = false
    @State private var elapsedSeconds = 0
    @State private var activeTask: Task<Void, Never>?
    @State private var statusMessage: String?
    @State private var draft: AiFoodClient.EditableDraft?

    var body: some View {
        VStack(spacing: 0) {
            nutritionSheetHeader(title: "✦ AI meal log") { dismiss() }
            ScrollView {
                VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                    if let current = draft {
                        confirmView(current)
                    } else {
                        inputView
                    }
                }
                .padding(MonoSpacing.s16)
            }
        }
        .monoScreen()
        .onAppear { if let initialPhoto, selectedImageData == nil { selectedImageData = initialPhoto; startAnalyze() } }
        .onDisappear { activeTask?.cancel(); activeTask = nil }
        .onChange(of: pickedItem) { _, item in Task { selectedImageData = try? await item?.loadTransferable(type: Data.self) } }
        .fullScreenCover(isPresented: $showCamera) {
            LiveCameraView(title: "MEAL PHOTO") { DocumentFrameGuide() } onFinish: { showCamera = false; if let d = $0 { selectedImageData = d } }
        }
    }
    private var inputView: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s16) {
            MonoHeading(text: "Describe or photograph your meal", size: MonoTypeSize.display3)
            Text("Monolith estimates items and macros for you to review and edit. Nothing is logged until you confirm.")
                .font(MonoFont.body(MonoTypeSize.label1))
                .foregroundStyle(MonoColor.secondary)

            TextField("e.g. 200g grilled chicken, 150g rice, avocado", text: $mealText, axis: .vertical)
                .lineLimit(2...4)
                .font(MonoFont.body())
                .foregroundStyle(MonoColor.textPrimary)
                .padding(MonoSpacing.s12)
                .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))

            let hasMealPhoto = selectedImageData != nil
            Button { showCamera = true } label: {
                Label("TAKE MEAL PHOTO", systemImage: "camera.fill").font(MonoFont.mono(MonoTypeSize.label2)).foregroundStyle(MonoColor.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(MonoSpacing.s12).background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
            }.buttonStyle(.plain)
            PhotosPicker(selection: $pickedItem, matching: .images) {
                HStack(spacing: MonoSpacing.s8) {
                    Image(systemName: "camera.viewfinder").foregroundStyle(MonoColor.primary)
                    Text(hasMealPhoto ? "PHOTO ATTACHED · TAP TO CHANGE" : "CHOOSE MEAL PHOTO")
                        .font(MonoFont.mono(MonoTypeSize.label2))
                        .foregroundStyle(MonoColor.textPrimary)
                    Spacer()
                }
                .padding(MonoSpacing.s12)
                .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
            }

            if let data = selectedImageData, let uiImage = UIImage(data: data) {
                Image(uiImage: uiImage)
                    .resizable().scaledToFill().allowsHitTesting(false)
                    .frame(maxWidth: .infinity, maxHeight: 180)
                    .clipShape(RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
            }

            PrimaryButton(
                title: busy ? (elapsedSeconds >= 20 ? "Taking longer than usual (\(elapsedSeconds)s)..." : "Analyzing (\(elapsedSeconds)s)...") : "Estimate macros →",
                enabled: !busy && (!mealText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || selectedImageData != nil)
            ) {
                startAnalyze()
            }

            if let statusMessage {
                VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                    Text(statusMessage).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
                    if !busy {
                        SecondaryButton(title: "Retry") { startAnalyze() }
                    }
                }
            } else if AiAuthToken.loadAccessToken() == nil {
                Text(AiAuthError.signedOut.localizedDescription)
                    .font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
            }
        }
    }

    private func confirmView(_ current: AiFoodClient.EditableDraft) -> some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s16) {
            AIEstimateBadge(confidence: current.confidence)

            StitchInputField(
                label: "Meal name",
                tag: "",
                text: Binding(
                    get: { draft?.title ?? "" },
                    set: { draft?.title = $0 }
                )
            )

            HStack(spacing: MonoSpacing.s8) {
                totalBadge("KCAL", "\(current.totalKcal)", accent: true)
                totalBadge("P", "\(Int(current.totalProtein.rounded()))G", accent: false)
                totalBadge("C", "\(Int(current.totalCarbs.rounded()))G", accent: false)
                totalBadge("F", "\(Int(current.totalFat.rounded()))G", accent: false)
            }

            ForEach(Array(current.items.enumerated()), id: \.offset) { idx, item in
                VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                    HStack {
                        Text(item.name.uppercased())
                            .font(MonoFont.mono(MonoTypeSize.label1))
                            .foregroundStyle(MonoColor.textPrimary)
                        Spacer()
                        Text("\(Int(item.grams))g")
                            .font(MonoFont.mono(MonoTypeSize.label2))
                            .foregroundStyle(MonoColor.secondary)
                    }
                    HStack(spacing: MonoSpacing.s8) {
                        Button("-25%") { draft?.scale(item: idx, by: 0.75) }
                            .font(MonoFont.mono(MonoTypeSize.label3)).foregroundStyle(MonoColor.secondary)
                        Button("+25%") { draft?.scale(item: idx, by: 1.25) }
                            .font(MonoFont.mono(MonoTypeSize.label3)).foregroundStyle(MonoColor.primary)
                        Spacer()
                        Text("\(item.kcal) kcal · P\(Int(item.protein)) C\(Int(item.carbs)) F\(Int(item.fat))")
                            .font(MonoFont.mono(MonoTypeSize.label3))
                            .foregroundStyle(MonoColor.secondary)
                    }
                }
                .padding(MonoSpacing.s12)
                .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
            }

            if !current.questions.isEmpty {
                VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                    MonoLabel(text: "Check before logging", color: MonoColor.secondary)
                    ForEach(current.questions, id: \.self) { q in
                        Text("• \(q)").font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
                    }
                }
            }

            PrimaryButton(title: "Confirm & log meal →") {
                guard let confirmed = draft?.makeConfirmedEntry() else { return }
                onConfirm(confirmed)
                dismiss()
            }
            SecondaryButton(title: "Start over") { draft = nil }
        }
    }

    private func totalBadge(_ label: String, _ value: String, accent: Bool) -> some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s4) {
            Text(label).font(MonoFont.mono(MonoTypeSize.label3)).foregroundStyle(MonoColor.secondary)
            Text(value).font(MonoFont.number(MonoTypeSize.title))
                .foregroundStyle(accent ? MonoColor.primary : MonoColor.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(MonoSpacing.s8)
        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
    }

    private func startAnalyze() {
        activeTask?.cancel()
        elapsedSeconds = 0
        activeTask = Task { await analyze() }
    }

    private func analyze() async {
        busy = true
        statusMessage = nil
        let timer = Task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                if !Task.isCancelled { elapsedSeconds += 1 }
            }
        }
        defer { timer.cancel(); busy = false }
        let trimmed = mealText.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            // The photo goes to private storage; the AI gets a 2-minute signed link to it, never a public URL.
            // It is deleted as soon as the estimate is back (or fails): only the breakdown is kept.
            var imageURL: URL?
            var uploadedPath: String?
            if let data = selectedImageData {
                let receipt = try await PrivateMediaClient().uploadPrivatePhoto(jpegData: ProgressPhotoCompressor.compress(data), kind: .food)
                (imageURL, uploadedPath) = (receipt.signedURL, receipt.storagePath)
            }
            defer { if let path = uploadedPath { Task { try? await PrivateMediaClient().deletePrivatePhoto(at: path) } } }
            let response = try await AiFoodClient().analyze(
                text: trimmed.isEmpty ? nil : trimmed,
                signedImageUrl: imageURL,
                units: units
            )
            draft = AiFoodClient.EditableDraft(from: response)
        } catch AiAuthError.signedOut {
            statusMessage = AiAuthError.signedOut.localizedDescription
        } catch {
            statusMessage = AiErrorText.message(for: error) + " You can still use Search or Quick add."
        }
    }
}
