import SwiftUI
import UIKit

/// Instagram "Share to Stories" (approved 18 Dec): opens Instagram's story editor with our card as the
/// background; the person posts from there. Needs the Meta app ID (`META_APP_ID` in Secrets.xcconfig) and
/// Instagram installed; otherwise the share sheet is the way to share. No Instagram login in our app.
@MainActor
enum InstagramStories {
    static var appId: String? {
        let id = (Bundle.main.object(forInfoDictionaryKey: "META_APP_ID") as? String)?.trimmingCharacters(in: .whitespaces)
        return (id?.isEmpty ?? true) || id?.hasPrefix("$(") == true ? nil : id
    }

    static func storyURL(appId: String) -> URL? {
        URL(string: "instagram-stories://share?source_application=\(appId)")
    }

    static var isAvailable: Bool {
        guard let id = appId, let url = storyURL(appId: id) else { return false }
        return UIApplication.shared.canOpenURL(url)
    }

    /// Puts the 1080×1920 image on the pasteboard for Instagram (expires in 5 minutes) and opens it.
    static func share(_ image: UIImage) {
        guard let id = appId, let url = storyURL(appId: id), let png = image.pngData() else { return }
        UIPasteboard.general.setItems(
            [["com.instagram.sharedSticker.backgroundImage": png]],
            options: [.expirationDate: Date().addingTimeInterval(300)]
        )
        UIApplication.shared.open(url)
    }
}
