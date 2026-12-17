import CoreText
import Foundation
import SwiftUI

/// Registers the bundled fonts (Space Grotesk, Inter, JetBrains Mono) once at launch.
public enum MonoFonts {
    public static func register() {
        let names = ["SpaceGrotesk_700Bold", "Inter_400Regular", "Inter_600SemiBold", "JetBrainsMono_500Medium"]
        for name in names {
            // Widgets and Live Activities ship their own copies (UIAppFonts); the package bundle may be absent there.
            guard let url = Bundle.module.url(forResource: name, withExtension: "ttf")
                ?? Bundle.main.url(forResource: name, withExtension: "ttf") else { continue }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }

    /// Space Grotesk has no italic face; the mockups use a synthetic slant, so we skew the bold.
    public static func displayFont(size: CGFloat, slant: CGFloat = 0.2) -> Font {
        var matrix = CGAffineTransform(a: 1, b: 0, c: slant, d: 1, tx: 0, ty: 0)
        let ct = CTFontCreateWithName(MonoFontFamily.display as CFString, size, &matrix)
        return Font(ct)
    }
}
