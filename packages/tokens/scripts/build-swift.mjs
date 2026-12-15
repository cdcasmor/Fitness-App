// Generates apps/ios/Packages/DesignSystem/Sources/DesignSystem/DesignTokens.swift from tokens.json.
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";

const t = JSON.parse(readFileSync(new URL("../src/tokens.json", import.meta.url), "utf8"));
const hex = (h) => {
  const n = Number.parseInt(h.slice(1), 16);
  return [(n >> 16) & 255, (n >> 8) & 255, n & 255].map((v) => (v / 255).toFixed(4));
};
const colors = Object.entries(t.color)
  .map(([k, v]) => {
    const [r, g, b] = hex(v);
    return `    public static let ${k} = Color(red: ${r}, green: ${g}, blue: ${b}) // ${v}`;
  })
  .join("\n");
const spacing = Object.entries(t.spacing)
  .map(([k, v]) => `    public static let ${k}: CGFloat = ${v}`)
  .join("\n");
const sizes = Object.entries(t.typeScale)
  .map(([k, v]) => `    public static let ${k}: CGFloat = ${v}`)
  .join("\n");
const swift = `// GENERATED from packages/tokens/src/tokens.json. Do not edit by hand.
import SwiftUI

public enum MonoColor {
${colors}
}

public enum MonoSpacing {
${spacing}
}

public enum MonoRadius {
    public static let all: CGFloat = ${t.radius.all}
    /// D-39: cards and tiles.
    public static let card: CGFloat = ${t.radius.card}
    /// D-39: inputs, chips and small controls.
    public static let control: CGFloat = ${t.radius.control}
}

public enum MonoTypeSize {
${sizes}
}

public enum MonoFontFamily {
    public static let display = "${t.font.display.family}"
    public static let body = "${t.font.body.family}"
    public static let mono = "${t.font.mono.family}"
}
`;
const out = new URL(
  "../../../apps/ios/Packages/DesignSystem/Sources/DesignSystem/",
  import.meta.url,
);
mkdirSync(out, { recursive: true });
writeFileSync(new URL("DesignTokens.swift", out), swift);
console.log("wrote DesignTokens.swift");
