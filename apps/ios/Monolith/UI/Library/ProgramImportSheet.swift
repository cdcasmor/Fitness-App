import DesignSystem
import PhotosUI
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// P1 (F-21): Import an existing training program from pasted text, a PDF, or a photo.
/// Sends input to Worker `POST /v1/ai/program-import`; displays every parsed exercise and
/// NSOD starting target for explicit user confirmation before replacing the active program.
struct ProgramImportSheet: View {
    @Bindable var profile: Profile
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var programText = ""
    @State private var showPdfPicker = false
    @State private var photoItem: PhotosPickerItem?
    @State private var mediaBase64: String?
    @State private var mediaMimeType: String?
    @State private var attachmentLabel: String?
    @State private var busy = false
    @State private var errorMessage: String?
    @State private var draft: AiProgramImportClient.EditableImport?

    private var canParse: Bool {
        !busy && (programText.trimmingCharacters(in: .whitespacesAndNewlines).count >= 5 || mediaBase64 != nil)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                    VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                        MonoLabel(text: "Import Program", color: MonoColor.primary)
                        MonoHeading(text: "Bring your split", size: MonoTypeSize.display2)
                    }

                    Text("Paste your routine or attach a PDF or screenshot. Exercises map to the catalog and NSOD sets every load, rep target, and RPE. Nothing saves until you confirm.")
                        .font(MonoFont.body(MonoTypeSize.label1))
                        .foregroundStyle(MonoColor.secondary)

                    TextField("Paste days and exercises (e.g. Day 1: Bench Press, Barbell Row...)", text: $programText, axis: .vertical)
                        .lineLimit(4...8)
                        .font(MonoFont.body())
                        .foregroundStyle(MonoColor.textPrimary)
                        .padding(MonoSpacing.s12)
                        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))

                    attachmentControls

                    if let attachmentLabel {
                        HStack {
                            MonoLabel(text: "ATTACHED: \(attachmentLabel)", color: MonoColor.primary)
                            Spacer()
                            Button("REMOVE") {
                                mediaBase64 = nil
                                mediaMimeType = nil
                                self.attachmentLabel = nil
                                photoItem = nil
                            }
                            .font(MonoFont.mono(MonoTypeSize.label3))
                            .foregroundStyle(MonoColor.secondary)
                        }
                        .padding(MonoSpacing.s12)
                        .background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                    }

                    PrimaryButton(title: busy ? "Parsing program..." : "Parse program →", enabled: canParse) {
                        Task { await parseProgram() }
                    }

                    if let errorMessage {
                        Text(errorMessage).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
                    } else if AiAuthToken.loadAccessToken() == nil {
                        Text(AiAuthError.signedOut.localizedDescription)
                            .font(MonoFont.body(MonoTypeSize.label1))
                            .foregroundStyle(MonoColor.secondary)
                    }

                    if let draftBinding = Binding($draft) {
                        ProgramImportReviewSection(draft: draftBinding, onConfirm: confirmImport)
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
            .fileImporter(isPresented: $showPdfPicker, allowedContentTypes: [.pdf]) { result in
                handlePdfSelection(result)
            }
            .onChange(of: photoItem) { _, item in
                guard let item else { return }
                Task { await handlePhotoSelection(item) }
            }
        }
    }

    private var attachmentControls: some View {
        let hasPhoto = mediaMimeType?.hasPrefix("image/") == true
        return HStack(spacing: MonoSpacing.s8) {
            Button { showPdfPicker = true } label: {
                MonoLabel(text: "ATTACH PDF", color: MonoColor.textPrimary)
                    .frame(maxWidth: .infinity, minHeight: 42)
                    .background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
            }
            .buttonStyle(.plain)

            PhotosPicker(selection: $photoItem, matching: .images) {
                MonoLabel(text: hasPhoto ? "CHANGE IMAGE" : "ATTACH IMAGE", color: MonoColor.textPrimary)
                    .frame(maxWidth: .infinity, minHeight: 42)
                    .background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
            }
            .buttonStyle(.plain)
        }
    }

    private func handlePdfSelection(_ result: Result<URL, Error>) {
        guard case .success(let url) = result else {
            errorMessage = "Could not open the selected PDF."
            return
        }
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url), data.count <= 5_000_000 else {
            errorMessage = "PDF must be readable and under 5 MB."
            return
        }
        mediaBase64 = data.base64EncodedString()
        mediaMimeType = "application/pdf"
        attachmentLabel = url.lastPathComponent
        errorMessage = nil
    }

    private func handlePhotoSelection(_ item: PhotosPickerItem) async {
        guard let data = try? await item.loadTransferable(type: Data.self), data.count <= 5_000_000 else {
            errorMessage = "Image must be readable and under 5 MB."
            return
        }
        let isPng = data.prefix(4).elementsEqual([0x89, 0x50, 0x4E, 0x47])
        mediaBase64 = data.base64EncodedString()
        mediaMimeType = isPng ? "image/png" : "image/jpeg"
        attachmentLabel = isPng ? "PROGRAM.PNG" : "PROGRAM.JPG"
        errorMessage = nil
    }

    private func parseProgram() async {
        busy = true
        errorMessage = nil
        defer { busy = false }
        let trimmed = programText.trimmingCharacters(in: .whitespacesAndNewlines)
        let req = AiProgramImportClient.Request(
            text: trimmed.count >= 5 ? trimmed : nil,
            mediaBase64: mediaBase64,
            mimeType: mediaMimeType,
            goal: profile.goal.rawValue,
            experience: profile.experience.rawValue,
            equipment: profile.ownedEquipment.isEmpty ? ["barbell", "dumbbell"] : profile.ownedEquipment.map(\.rawValue)
        )
        do {
            let response = try await AiProgramImportClient().parse(request: req)
            draft = AiProgramImportClient.EditableImport(from: response)
        } catch AiAuthError.signedOut {
            errorMessage = AiAuthError.signedOut.localizedDescription
        } catch {
            errorMessage = "Couldn't parse that program right now. Your current program is unchanged."
        }
    }

    private func confirmImport() {
        guard let draft, draft.unconfirmedCount == 0 else { return }
        let program = AiProgramImportClient.buildSixWeekProgram(from: draft, goal: profile.goal)
        ProgramStore.replaceProgram(with: program, in: context)
        profile.daysPerWeek = max(1, draft.sessions.count)
        profile.completedSessions = 0
        ScheduleStore.shared.startProgram(profile: profile, trainedToday: false)
        try? context.save()
        dismiss()
    }
}
