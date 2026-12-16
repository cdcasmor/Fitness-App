import AppIntents
import DesignSystem

/// Registers the package's Live Activity intents with the widget extension.
struct MonolithWidgetIntents: AppIntentsPackage {
    static var includedPackages: [any AppIntentsPackage.Type] { [DesignSystemIntents.self] }
}
