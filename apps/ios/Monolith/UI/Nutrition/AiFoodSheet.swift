import DesignSystem
import PhotosUI
import SwiftUI
import UIKit

/// AI3 (F-13): Meal logging via text or photo with editable macro confirmation. Never auto-logs.
struct AiFoodSheet: View {
    let units: Units
    let onConfirm: (FoodEntry) -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var mealText = ""
    @State private var pickedItem: PhotosPickerItem?
    @State private var showCamera = false
    @State private var selectedImageData: Data?
    @State private var busy = false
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
        .onChange(of: pickedItem) { _, item in Task { selectedImageData = try? await item?.loadTransferable(type: Data.self) } }
        .fullScreenCover(isPresented: $showCamera) {
            LiveCameraView(title: "MEAL PHOTO") { DocumentFrameGuide() } onFinish: { showCamera = false; if let d = $0 { selectedImageData = d } }
        }
    }
    private var inputView: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s16) {
            MonoHeading(text: "Describe or photograph your meal", size: MonoTypeSize.display3)
            Text("MONOLITH estimates items and macros for you to review and edit. Nothing is logged until you confirm.")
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
                title: busy ? "Analyzing..." : "Estimate macros →",
                enabled: !busy && (!mealText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || selectedImageData != nil)
            ) {
                Task { await analyze() }
            }

            if let statusMessage {
                Text(statusMessage).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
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
                        Button("-25%") { scaleItem(idx, factor: 0.75) }
                            .font(MonoFont.mono(MonoTypeSize.label3)).foregroundStyle(MonoColor.secondary)
                        Button("+25%") { scaleItem(idx, factor: 1.25) }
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

    private func scaleItem(_ index: Int, factor: Double) {
        guard draft?.items.indices.contains(index) == true else { return }
        draft!.items[index].grams = max(5, (draft!.items[index].grams * factor).rounded())
        draft!.items[index].kcal = max(1, Int((Double(draft!.items[index].kcal) * factor).rounded()))
        draft!.items[index].protein = ((draft!.items[index].protein * factor) * 10).rounded() / 10
        draft!.items[index].carbs = ((draft!.items[index].carbs * factor) * 10).rounded() / 10
        draft!.items[index].fat = ((draft!.items[index].fat * factor) * 10).rounded() / 10
    }

    private func analyze() async {
        busy = true
        statusMessage = nil
        defer { busy = false }
        let trimmed = mealText.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            let response = try await AiFoodClient().analyze(
                text: trimmed.isEmpty ? "Meal photo estimate" : trimmed,
                signedImageUrl: nil,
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
