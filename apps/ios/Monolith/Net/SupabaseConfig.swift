import Foundation

/// Runtime Supabase & Auth configuration loaded from Info.plist (populated via gitignored Secrets.xcconfig).
/// Never hard-codes real keys or tokens.
struct SupabaseConfig: Equatable, Sendable {
    static let oauthCallbackScheme = "monolith"
    static let oauthRedirectURL = URL(string: "monolith://auth-callback")!

    let url: URL?
    let anonKey: String?
    let appleSignInEnabled: Bool

    var isConfigured: Bool {
        guard let url, let anonKey, !anonKey.isEmpty else { return false }
        let host = url.host ?? ""
        return !host.isEmpty && !host.contains("your-project-ref") && !anonKey.contains("your-supabase")
    }

    static var current: SupabaseConfig {
        from(infoDictionary: Bundle.main.infoDictionary ?? [:])
    }

    static func from(infoDictionary: [String: Any]) -> SupabaseConfig {
        let rawURL = (infoDictionary["SUPABASE_URL"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let rawKey = (infoDictionary["SUPABASE_ANON_KEY"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let flagRaw = (infoDictionary["APPLE_SIGN_IN_ENABLED"] as? String)?.uppercased() ?? "NO"
        let appleFlag = (infoDictionary["APPLE_SIGN_IN_ENABLED"] as? Bool) ?? (flagRaw == "YES" || flagRaw == "TRUE" || flagRaw == "1")

        let parsedURL: URL? = rawURL.isEmpty ? nil : URL(string: rawURL)
        return SupabaseConfig(
            url: parsedURL,
            anonKey: rawKey.isEmpty ? nil : rawKey,
            appleSignInEnabled: appleFlag
        )
    }
}
