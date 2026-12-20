import DesignSystem
import SwiftUI

/// Log weight, body fat and measurements; every field is optional.
struct BodyLogSheet: View {
    @State var entry: BodyLogEntry
    let onSave: (BodyLogEntry) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                    MonoHeading(text: "Log body", size: MonoTypeSize.display3)
                    DatePicker("Date", selection: $entry.date, in: ...Date.now, displayedComponents: .date)
                        .font(MonoFont.body()).tint(MonoColor.primary)
                    BodyNumberField(label: "Weight", unit: "KG", value: $entry.weightKg, range: 25...350)
                    BodyNumberField(label: "Body fat", unit: "%", value: $entry.bfPct, range: 2...70)
                    MonoLabel(text: "MEASUREMENTS", color: MonoColor.primary)
                    ForEach(BodyLogEntry.measurementFields) { field in
                        BodyNumberField(label: field.label, unit: "CM", value: $entry[dynamicMember: field.path], range: 10...250)
                    }
                    PrimaryButton(title: "Save", enabled: !entry.isEmpty) {
                        onSave(entry)
                        dismiss()
                    }
                }
                .padding(MonoSpacing.s24)
            }
            .monoScreen()
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
        }
        .presentationDetents([.large])
    }
}

/// Weight and body-fat targets for the pace card.
struct BodyTargetsSheet: View {
    @State var targets: BodyTargets
    let onSave: (BodyTargets) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                MonoHeading(text: "Body goal", size: MonoTypeSize.display3)
                Text("Pace uses the weekly rate from your nutrition goal. Change that in Profile.")
                    .font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
                BodyNumberField(label: "Target weight", unit: "KG", value: $targets.weightKg, range: 25...350)
                BodyNumberField(label: "Target body fat", unit: "%", value: $targets.bfPct, range: 3...60)
                PrimaryButton(title: "Save") {
                    onSave(targets)
                    dismiss()
                }
                Spacer()
            }
            .padding(MonoSpacing.s24)
            .monoScreen()
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
        }
        .presentationDetents([.medium])
    }
}

/// Optional decimal field; validates only when filled in (M6).
struct BodyNumberField: View {
    let label: String
    let unit: String
    @Binding var value: Double?
    let range: ClosedRange<Double>
    @State private var text = ""

    private var isInvalid: Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        guard let parsed = Double(trimmed.replacingOccurrences(of: ",", with: ".")) else { return true }
        return !range.contains(parsed)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s4) {
            HStack {
                Text(label).font(MonoFont.body()).foregroundStyle(MonoColor.textPrimary)
                Spacer()
                TextField("Optional", text: $text)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .font(MonoFont.mono(MonoTypeSize.body))
                    .frame(width: 90)
                    .onChange(of: text) { _, new in
                        let parsed = Double(new.replacingOccurrences(of: ",", with: "."))
                        value = parsed.flatMap { range.contains($0) ? $0 : nil }
                    }
                Text(unit).font(MonoFont.mono(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
            }
            if isInvalid {
                Text("Enter \(Int(range.lowerBound))–\(Int(range.upperBound)) \(unit) or leave blank.")
                    .font(MonoFont.mono(MonoTypeSize.label3))
                    .foregroundStyle(MonoColor.statusOver)
            }
        }
        .padding(MonoSpacing.s12)
        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
        .onAppear { if let value { text = Format.kg(value) } }
    }
}

/// Recent body logs with swipe-free delete via context menu.
struct BodyLogList: View {
    let entries: [BodyLogEntry]
    let onEdit: (BodyLogEntry) -> Void
    let onDelete: (BodyLogEntry) -> Void

    var body: some View {
        if !entries.isEmpty {
            VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                MonoLabel(text: "RECENT LOGS")
                ForEach(entries.prefix(20)) { e in
                    Button { onEdit(e) } label: {
                        HStack {
                            Text(e.date.formatted(.dateTime.month(.abbreviated).day()))
                                .font(MonoFont.mono(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
                            Spacer()
                            Text(summary(e)).font(MonoFont.mono(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
                        }
                        .padding(MonoSpacing.s12)
                        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .contextMenu { Button("Delete", systemImage: "trash", role: .destructive) { onDelete(e) } }
                }
            }
        }
    }

    private func summary(_ e: BodyLogEntry) -> String {
        var parts: [String] = []
        if let w = e.weightKg { parts.append("\(Format.kg(w)) KG") }
        if let bf = e.bfPct { parts.append(String(format: "%.1f%%", bf)) }
        if let waist = e.waistCm { parts.append(String(format: "W %.0f", waist)) }
        return parts.joined(separator: " · ")
    }
}
