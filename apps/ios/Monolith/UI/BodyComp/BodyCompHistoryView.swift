import DesignSystem
import SwiftUI

/// N2: Body-composition history screen loading `body_comp` rows and private `user_media` photos
/// strictly via short-lived signed URLs (never public URLs).
struct BodyCompHistoryView: View {
    @State private var entries: [PrivateMediaClient.BodyCompRecord] = []
    @State private var mediaByEntry: [String: [PrivateMediaClient.MediaRecord]] = [:]
    @State private var loading = false
    @State private var statusNote: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                    MonoLabel(text: "Private archive · signed URLs", color: MonoColor.primary)
                    MonoHeading(text: "Body-comp history", size: MonoTypeSize.display2)
                }

                if loading {
                    HStack(spacing: MonoSpacing.s8) {
                        ProgressView().tint(MonoColor.primary)
                        MonoLabel(text: "Loading private history...", color: MonoColor.secondary)
                    }
                } else if let statusNote {
                    Text(statusNote)
                        .font(MonoFont.body(MonoTypeSize.label1))
                        .foregroundStyle(MonoColor.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(MonoSpacing.s16)
                        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                } else if entries.isEmpty {
                    Text("No body-composition scans or photo check-ins synced yet.")
                        .font(MonoFont.body(MonoTypeSize.label1))
                        .foregroundStyle(MonoColor.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(MonoSpacing.s16)
                        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                } else {
                    ForEach(entries) { entry in
                        entryCard(entry)
                    }
                }
            }
            .padding(MonoSpacing.s16)
        }
        .monoScreen()
        .toolbarBackground(MonoColor.bgBase, for: .navigationBar)
        .task { await loadHistory() }
    }

    private func entryCard(_ entry: PrivateMediaClient.BodyCompRecord) -> some View {
        let photos = mediaByEntry[entry.id] ?? []
        return VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            HStack {
                MonoLabel(text: modalityLabel(entry.modality), color: MonoColor.primary)
                Spacer()
                Text(formatDate(entry.measured_at))
                    .font(MonoFont.mono(MonoTypeSize.label3))
                    .foregroundStyle(MonoColor.secondary)
            }

            HStack(spacing: MonoSpacing.s16) {
                if let bf = entry.bf_pct_smoothed ?? entry.bf_pct_raw {
                    metricCell("BODY FAT", String(format: "%.1f%%", bf), accent: true)
                }
                if let wt = entry.weight_kg {
                    metricCell("WEIGHT", "\(Format.kg(wt)) KG", accent: false)
                }
                if let lm = entry.lean_mass_kg {
                    metricCell("LEAN MASS", "\(Format.kg(lm)) KG", accent: false)
                }
            }

            if let notes = entry.notes, !notes.isEmpty {
                Text(notes).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
            }

            if !photos.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: MonoSpacing.s8) {
                        ForEach(photos) { media in
                            PrivateSignedPhotoTile(media: media)
                        }
                    }
                }
            }
        }
        .padding(MonoSpacing.s16)
        .monoGlassTile()
    }

    private func metricCell(_ title: String, _ value: String, accent: Bool) -> some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s4) {
            Text(title).font(MonoFont.mono(MonoTypeSize.label3)).foregroundStyle(MonoColor.secondary)
            Text(value).font(MonoFont.number(MonoTypeSize.title))
                .foregroundStyle(accent ? MonoColor.primary : MonoColor.textPrimary)
        }
    }

    private func modalityLabel(_ raw: String) -> String {
        switch raw {
        case "scan": "INBODY / DEXA SCAN"
        case "ai_photo": "3-ANGLE PHOTO CHECK-IN"
        default: "MANUAL ENTRY"
        }
    }

    private func formatDate(_ iso: String) -> String {
        let parser = ISO8601DateFormatter()
        guard let date = parser.date(from: iso) else { return String(iso.prefix(10)) }
        let out = DateFormatter()
        out.dateFormat = "dd MMM yyyy"
        out.locale = Locale(identifier: "en_US_POSIX")
        return out.string(from: date).uppercased()
    }

    private func loadHistory() async {
        loading = true
        statusNote = nil
        defer { loading = false }
        do {
            let result = try await PrivateMediaClient().fetchHistory()
            entries = result.entries
            var grouped: [String: [PrivateMediaClient.MediaRecord]] = [:]
            for item in result.media {
                if let bcId = item.body_comp_id { grouped[bcId, default: []].append(item) }
            }
            mediaByEntry = grouped
        } catch AiAuthError.signedOut {
            statusNote = "Sign in to sync and view your private body-composition history and scan photos."
        } catch {
            statusNote = "Couldn't load private history right now. Pull to retry when back online."
        }
    }
}

/// Loads one private `user_media` image strictly via a 120s signed URL.
private struct PrivateSignedPhotoTile: View {
    let media: PrivateMediaClient.MediaRecord
    @State private var signedURL: URL?

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s4) {
            Group {
                if let url = signedURL {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let image):
                            image.resizable().scaledToFill().allowsHitTesting(false)
                        default:
                            Rectangle().fill(MonoColor.surfaceLow)
                        }
                    }
                } else {
                    Rectangle().fill(MonoColor.surfaceLow)
                }
            }
            .frame(width: 96, height: 120)
            .clipShape(RoundedRectangle(cornerRadius: MonoRadius.control, style: .continuous))

            Text(media.kind.replacingOccurrences(of: "_", with: " ").uppercased())
                .font(MonoFont.mono(MonoTypeSize.label3))
                .foregroundStyle(MonoColor.secondary)
        }
        .task {
            signedURL = try? await PrivateMediaClient().signedPhotoURL(for: media.storage_path, expiresIn: 120)
        }
    }
}
