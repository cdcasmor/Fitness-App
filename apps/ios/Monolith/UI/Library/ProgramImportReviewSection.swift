import DesignSystem
import SwiftUI

/// Confirmation and exercise-mapping review section for P1 (F-21) program import.
/// Highlights any exercise that was fuzzy-matched (`!matchedFromCatalog`) so the user can
/// confirm or swap to an alternative catalog exercise before saving.
struct ProgramImportReviewSection: View {
    @Binding var draft: AiProgramImportClient.EditableImport
    let onConfirm: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s16) {
            AIEstimateBadge(confidence: nil)
            headerCard

            if draft.unconfirmedCount > 0 {
                HStack(alignment: .top, spacing: MonoSpacing.s8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(MonoColor.primary)
                        .font(.system(size: 14))
                    Text("\(draft.unconfirmedCount) exercise(s) matched to closest catalog movement — confirm or swap below before importing.")
                        .font(MonoFont.body(MonoTypeSize.label1))
                        .foregroundStyle(MonoColor.textPrimary)
                }
                .padding(MonoSpacing.s12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                .overlay(alignment: .leading) { Rectangle().fill(MonoColor.primary).frame(width: 2) }
            }

            ForEach($draft.sessions) { $session in
                VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                    MonoLabel(text: session.label, color: MonoColor.primary)
                    ForEach($session.exercises) { $slot in
                        slotRow(slot: $slot)
                    }
                }
            }

            PrimaryButton(
                title: draft.unconfirmedCount == 0
                    ? "Confirm & import program →"
                    : "Confirm all matches (\(draft.unconfirmedCount) remaining)",
                enabled: draft.unconfirmedCount == 0
            ) {
                onConfirm()
            }
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s4) {
            MonoLabel(text: "6-Week Preview · \(draft.periodization.capitalized)", color: MonoColor.primary)
            Text(draft.split)
                .font(MonoFont.display(MonoTypeSize.headline1))
                .foregroundStyle(MonoColor.textPrimary)
            Text(draft.rationale)
                .font(MonoFont.body(MonoTypeSize.label1))
                .foregroundStyle(MonoColor.secondary)
            Text("All sets, reps, loads and RPE are assigned by NSOD. Nothing is saved until you confirm.")
                .font(MonoFont.mono(MonoTypeSize.label3))
                .foregroundStyle(MonoColor.secondary)
                .padding(.top, MonoSpacing.s4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(MonoSpacing.s12)
        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
    }

    private func slotRow(slot: Binding<AiProgramImportClient.EditableSlot>) -> some View {
        let s = slot.wrappedValue
        let catalogName = ExerciseCatalog.exercise(s.exerciseId)?.name ?? s.exerciseId
        let needsReview = !s.confirmed
        return VStack(alignment: .leading, spacing: MonoSpacing.s8) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(catalogName.uppercased())
                        .font(MonoFont.mono(MonoTypeSize.label1))
                        .foregroundStyle(MonoColor.textPrimary)
                    if s.rawName.lowercased() != catalogName.lowercased() {
                        Text("From source: \"\(s.rawName)\"")
                            .font(MonoFont.body(MonoTypeSize.label2))
                            .foregroundStyle(MonoColor.secondary)
                    }
                }
                Spacer()
                if needsReview {
                    MonoLabel(text: "CLOSEST MATCH", color: MonoColor.primary)
                } else {
                    MonoLabel(text: "MATCHED", color: MonoColor.secondary)
                }
            }

            Text("B\(s.block) · \(s.sets) × \(s.repMin)–\(s.repMax) · \(Format.kg(s.loadKg)) KG · RPE \(String(format: "%.1f", s.rpeTarget))")
                .font(MonoFont.mono(MonoTypeSize.label3))
                .foregroundStyle(MonoColor.primary)

            HStack(spacing: MonoSpacing.s8) {
                if needsReview {
                    Button {
                        slot.wrappedValue.confirmed = true
                    } label: {
                        MonoLabel(text: "KEEP MATCH", color: MonoColor.onPrimary)
                            .padding(.horizontal, MonoSpacing.s12)
                            .padding(.vertical, MonoSpacing.s8)
                            .background(MonoColor.primary)
                    }
                    .buttonStyle(.plain)
                }

                Menu {
                    if !s.alternatives.isEmpty {
                        Section("Suggested closest matches") {
                            ForEach(s.alternatives, id: \.self) { altId in
                                if let ex = ExerciseCatalog.exercise(altId) {
                                    Button(ex.name) {
                                        slot.wrappedValue.exerciseId = ex.id
                                        slot.wrappedValue.confirmed = true
                                    }
                                }
                            }
                        }
                    }
                    Section("Full catalog") {
                        ForEach(ExerciseCatalog.all) { ex in
                            Button(ex.name) {
                                slot.wrappedValue.exerciseId = ex.id
                                slot.wrappedValue.confirmed = true
                            }
                        }
                    }
                } label: {
                    MonoLabel(text: "SWAP EXERCISE ▾", color: MonoColor.textPrimary)
                        .padding(.horizontal, MonoSpacing.s12)
                        .padding(.vertical, MonoSpacing.s8)
                        .background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(MonoSpacing.s12)
        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
        .overlay(alignment: .leading) {
            if needsReview { Rectangle().fill(MonoColor.primary).frame(width: 2) }
        }
    }
}
