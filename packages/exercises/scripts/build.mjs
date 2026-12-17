// D-61: generates the app's and the server's exercise catalogue from packages/exercises/src/library.json.
//   apps/ios/Monolith/Domain/ExerciseLibrary.generated.swift
//   services/api/src/catalog.generated.ts
// `node scripts/build.mjs --check` fails if either file is out of date (run in tests).
import { readFileSync, writeFileSync } from "node:fs";

const root = new URL("../../../", import.meta.url);
const lib = JSON.parse(readFileSync(new URL("packages/exercises/src/library.json", root), "utf8"));
const q = (s) => JSON.stringify(s);
const arr = (a) => `[${a.map(q).join(", ")}]`;

export function swiftSource(l = lib) {
  const cases = l.patterns.map((p) => `    case ${p.id}`).join("\n");
  const labels = l.patterns.map((p) => `        case .${p.id}: ${q(p.label)}`).join("\n");
  const all = l.exercises
    .map(
      (e) =>
        `        .init(id: ${q(e.id)}, name: ${q(e.name)}, pattern: .${e.pattern}, equipment: .${e.equipment}),`,
    )
    .join("\n");
  const info = l.exercises
    .map(
      (e) =>
        `        ${q(e.id)}: .init(since: ${e.since}, mechanics: ${q(e.mechanics)}, level: ${q(e.level)}, unilateral: ${e.unilateral}, fatigue: ${e.fatigue}, primary: ${arr(e.primary)}, secondary: ${arr(e.secondary)}, avoidWith: ${arr(e.avoidWith)}),`,
    )
    .join("\n");
  const cues = l.exercises
    .map(
      (e) =>
        `        ${q(e.id)}: .init(setup: ${q(e.cue.setup)}, cues: ${arr(e.cue.cues)}, mistake: ${q(e.cue.mistake)}),`,
    )
    .join("\n");
  return `// GENERATED from packages/exercises/src/library.json by packages/exercises/scripts/build.mjs.
// Do not edit by hand: edit the JSON and run \`pnpm --filter @monolith/exercises build\`. (D-61)
// Generated data files are exempt from the 200-line rule (CONVENTIONS.md).
// swiftlint:disable line_length file_length
import Foundation

enum Pattern: String, Codable, CaseIterable, Sendable {
${cases}

    var label: String {
        switch self {
${labels}
        }
    }
}

/// Coaching metadata per exercise (muscles, difficulty, limitation tags). See docs/23_EXERCISE_LIBRARY.md.
struct ExerciseInfo: Sendable {
    let since: Int
    let mechanics: String
    let level: String
    let unilateral: Bool
    let fatigue: Int
    let primary: [String]
    let secondary: [String]
    let avoidWith: [String]
}

extension ExerciseCatalog {
    /// Catalogue version this app knows; sent to the API so it only proposes exercises the app has.
    static let version = ${l.version}

    static let all: [Exercise] = [
${all}
    ]

    static let info: [String: ExerciseInfo] = [
${info}
    ]
}

extension ExerciseCues {
    static let all: [String: ExerciseCue] = [
${cues}
    ]
}
`;
}

export function tsSource(l = lib) {
  const rows = l.exercises
    .map(
      (e) =>
        `  { id: ${q(e.id)}, name: ${q(e.name)}, pattern: ${q(e.pattern)}, equipment: ${q(e.equipment)}, since: ${e.since}, mechanics: ${q(e.mechanics)}, level: ${q(e.level)}, unilateral: ${e.unilateral}, fatigue: ${e.fatigue}, primary: ${arr(e.primary)}, secondary: ${arr(e.secondary)}, avoidWith: ${arr(e.avoidWith)} },`,
    )
    .join("\n");
  return `// GENERATED from packages/exercises/src/library.json by packages/exercises/scripts/build.mjs (D-61).
// Do not edit by hand: edit the JSON and run \`pnpm --filter @monolith/exercises build\`.
import type { Equipment } from "@monolith/schemas";

export interface LibraryExercise {
  id: string;
  name: string;
  pattern: string;
  equipment: Equipment;
  /** Catalogue version that added it; apps that know an older version never get it. */
  since: number;
  mechanics: "compound" | "isolation";
  level: "beginner" | "intermediate" | "advanced";
  unilateral: boolean;
  fatigue: number;
  primary: readonly string[];
  secondary: readonly string[];
  avoidWith: readonly string[];
}

export const LIBRARY_VERSION = ${l.version};

export const LIBRARY: readonly LibraryExercise[] = [
${rows}
];
`;
}

const targets = [
  [new URL("apps/ios/Monolith/Domain/ExerciseLibrary.generated.swift", root), swiftSource()],
  [new URL("services/api/src/catalog.generated.ts", root), tsSource()],
];

if (process.argv[1] && import.meta.url === new URL(`file://${process.argv[1]}`).href) {
  const check = process.argv.includes("--check");
  let stale = 0;
  for (const [url, text] of targets) {
    if (check) {
      let current = "";
      try {
        current = readFileSync(url, "utf8");
      } catch {}
      if (current !== text) {
        console.error(`out of date: ${url.pathname}`);
        stale++;
      }
    } else {
      writeFileSync(url, text);
      console.log(`wrote ${url.pathname}`);
    }
  }
  if (stale) process.exit(1);
}
