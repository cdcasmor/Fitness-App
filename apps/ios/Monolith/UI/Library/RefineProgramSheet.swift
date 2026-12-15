import DesignSystem
import SwiftData
import SwiftUI

/// AI2 (F-11): Refine program sheet with free-text input, safety notice, clarifying chips,
/// and diff preview that the athlete explicitly confirms before applying.
struct RefineProgramSheet: View {
    let profile: Profile
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: [SortDescriptor(\PlannedExercise.sessionIndex), SortDescriptor(\PlannedExercise.order)])
    private var planned: [PlannedExercise]

    @State private var feedbackText = ""
    @State private var busy = false
    @State private var errorMessage: String?
    @State private var preview: AiRefineClient.Response?

    private let suggestions = [
        "Too much volume this week",
        "Lower back sore on deadlifts",
        "Feeling weak — drop weights slightly",
        "Focus more on upper back",
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                    VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                        AILabel(text: "Program refine", color: MonoColor.primary)
                        MonoHeading(text: "Adjust your block", size: MonoTypeSize.display2)
                    }

                    Text("Describe what feels off — volume, soreness, equipment, or focus. Nothing changes until you confirm the preview.")
                        .font(MonoFont.body(MonoTypeSize.label1))
                        .foregroundStyle(MonoColor.secondary)

                    TextField("e.g. Lower back sore on deadlifts", text: $feedbackText, axis: .vertical)
                        .lineLimit(3...5)
                        .font(MonoFont.body())
                        .foregroundStyle(MonoColor.textPrimary)
                        .padding(MonoSpacing.s12)
                        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))

                    WrapChips(items: suggestions, selected: feedbackText) { feedbackText = $0 }

                    PrimaryButton(
                        title: busy ? "Analyzing..." : "Preview changes →",
                        enabled: !busy && feedbackText.trimmingCharacters(in: .whitespacesAndNewlines).count >= 2
                    ) {
                        Task { await requestPreview() }
                    }

                    if let errorMessage {
                        Text(errorMessage).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
                    } else if AiAuthToken.loadAccessToken() == nil {
                        Text(AiAuthError.signedOut.localizedDescription)
                            .font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
                    }

                    if let preview { AIEstimateBadge(confidence: nil); previewSection(preview) }
                }
                .padding(MonoSpacing.s16)
            }
            .monoScreen()
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").foregroundStyle(MonoColor.secondary).frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Close")
                }
            }
        }
    }

    @ViewBuilder
    private func previewSection(_ res: AiRefineClient.Response) -> some View {
        if let notice = res.safetyNotice {
            VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                MonoLabel(text: "SAFETY NOTICE", color: MonoColor.primary)
                Text(notice).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
            }
            .padding(MonoSpacing.s12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
            .overlay(alignment: .leading) { Rectangle().fill(MonoColor.primary).frame(width: 2) }
        }

        if res.status == "clarify" {
            VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                MonoLabel(text: "Pick a clearer option", color: MonoColor.secondary)
                ForEach(res.clarifyingChips, id: \.self) { chip in
                    SecondaryButton(title: chip) {
                        feedbackText = chip
                        Task { await requestPreview() }
                    }
                }
            }
        } else if res.diffs.isEmpty {
            Text("No changes needed for that note.").font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
        } else {
            VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                MonoLabel(text: "Proposed diff (\(res.diffs.count))", color: MonoColor.primary)
                ForEach(res.diffs) { diff in
                    VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                        Text("\(name(diff.exerciseId)) → \(name(diff.newExerciseId))")
                            .font(MonoFont.mono(MonoTypeSize.label1))
                            .foregroundStyle(MonoColor.textPrimary)
                        Text("Sets \(diff.setsBefore)→\(diff.setsAfter) · Load \(Format.kg(diff.loadBeforeKg))→\(Format.kg(diff.loadAfterKg)) KG")
                            .font(MonoFont.mono(MonoTypeSize.label3))
                            .foregroundStyle(MonoColor.primary)
                        Text(diff.summary).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(MonoSpacing.s12)
                    .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                }
                PrimaryButton(title: "Confirm & apply changes →") {
                    _ = AiRefineClient.apply(diffs: res.diffs, to: planned)
                    try? context.save()
                    dismiss()
                }
            }
        }
    }

    private func name(_ id: String) -> String {
        (ExerciseCatalog.exercise(id)?.name ?? id).uppercased()
    }

    private func requestPreview() async {
        busy = true
        errorMessage = nil
        defer { busy = false }
        let slots = planned.map { p in
            AiRefineClient.Slot(
                sessionIndex: p.sessionIndex, order: p.order, block: p.block, exerciseId: p.exerciseId,
                sets: p.sets, loadKg: p.loadKg, equipment: p.exercise?.equipment.rawValue ?? "barbell"
            )
        }
        let req = AiRefineClient.Request(
            text: feedbackText.trimmingCharacters(in: .whitespacesAndNewlines),
            slots: slots,
            ownedEquipment: profile.ownedEquipment.map(\.rawValue),
            recentAvgRpe: nil
        )
        do {
            preview = try await AiRefineClient().refine(request: req)
        } catch AiAuthError.signedOut {
            errorMessage = AiAuthError.signedOut.localizedDescription
        } catch {
            errorMessage = "Couldn't reach the refine engine right now. Your program is unchanged."
        }
    }
}
