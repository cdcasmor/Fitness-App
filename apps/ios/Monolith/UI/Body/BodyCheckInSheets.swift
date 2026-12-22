import SwiftData
import SwiftUI

/// The three body check-in paths (M10), shared by Progress and Today so both save the same normalised entry.
enum BodyCheckIn: String, Identifiable {
    case manual, photo, scan
    var id: String { rawValue }
}

extension View {
    /// Presents the chosen check-in: manual log (sheet), photo AI estimate (full screen) or InBody/DEXA scan (sheet).
    func bodyCheckInSheets(_ selection: Binding<BodyCheckIn?>, profile: Profile, context: ModelContext) -> some View {
        modifier(BodyCheckInSheets(selection: selection, profile: profile, context: context))
    }
}

private struct BodyCheckInSheets: ViewModifier {
    @Binding var selection: BodyCheckIn?
    let profile: Profile
    let context: ModelContext

    private func binding(_ kind: BodyCheckIn) -> Binding<Bool> {
        Binding(get: { selection == kind }, set: { if !$0, selection == kind { selection = nil } })
    }

    func body(content: Content) -> some View {
        content
            .sheet(isPresented: binding(.manual)) {
                BodyLogSheet(entry: BodyLogEntry(date: .now, source: .manual)) { entry in
                    BodyLogStore.shared.upsert(entry)
                    Task { await AuthManager.shared.syncNow(in: context) }
                }
            }
            .fullScreenCover(isPresented: binding(.photo)) {
                BodyCompFlowView(week: profile.week, weightKg: profile.weightKg, onClose: { selection = nil },
                                 startsInCamera: true)
            }
            .cameraFirst(binding(.scan), title: "SCAN PRINTOUT") { photo in
                ScanAnchorSheet(onSavedAnchor: { reading in
                    BodyLogStore.shared.upsert(BodyLogEntry(
                        date: reading.recordedAt, weightKg: reading.weightKg, bfPct: reading.rawBfPct,
                        source: .scan, confidence: reading.confidence
                    ))
                    Task { await AuthManager.shared.syncNow(in: context) }
                }, initialPhoto: photo)
            }
    }
}

extension BodyCheckIn {
    /// Menu rows for the check-in options; the photo row shows a dot when this week's photos are due.
    static func actions(select: @escaping (BodyCheckIn) -> Void) -> [QuickAction] {
        [
            QuickAction(id: "body-manual", title: "Log weight & measurements", systemImage: "scalemass") { select(.manual) },
            QuickAction(id: "body-photo", title: "Body scan photos", systemImage: "camera.viewfinder",
                        subtitle: "Opens the camera · AI body-fat estimate (±3–5%)", badge: ProgressPhotoStore.shared.isDue()) { select(.photo) },
            QuickAction(id: "body-scan", title: "Photo of a scan", systemImage: "doc.text.viewfinder",
                        subtitle: "Opens the camera · InBody or DEXA printout") { select(.scan) },
        ]
    }
}
