import AppIntents
import DesignSystem

/// Registers the package's Live Activity intents with the app (required for package-defined intents).
struct MonolithAppIntents: AppIntentsPackage {
    static var includedPackages: [any AppIntentsPackage.Type] { [DesignSystemIntents.self] }
}
