import Foundation

/// Version text shown on the placeholder screen, e.g. "v0.1.0 (1)".
enum AppInfo {
    static func label(version: String?, build: String?) -> String {
        "v\(version ?? "0") (\(build ?? "0"))"
    }

    static var buildLabel: String {
        let info = Bundle.main.infoDictionary
        return label(
            version: info?["CFBundleShortVersionString"] as? String,
            build: info?["CFBundleVersion"] as? String
        )
    }
}
