import DesignSystem
import SwiftUI

/// R4-2b: pick a second plan type and frequency; it runs alongside the main program.
struct SecondPlanSheet: View {
    @Bindable var profile: Profile
    @Environment(\.dismiss) private var dismiss
    @State private var choice: SecondPlan = .conditioning
    @State private var days = 2

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                    Text("Runs alongside your main program. Today shows both, and your week counts both.")
                        .font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
                    ForEach(SecondPlan.allCases) { plan in
                        Button { choice = plan } label: {
                            HStack(alignment: .top, spacing: MonoSpacing.s12) {
                                Image(systemName: choice == plan ? "largecircle.fill.circle" : "circle")
                                    .foregroundStyle(choice == plan ? MonoColor.primary : MonoColor.secondary)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(plan.title).font(MonoFont.body()).foregroundStyle(MonoColor.textPrimary)
                                    Text(plan.blurb).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(MonoSpacing.s12)
                            .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                        }.buttonStyle(.plain)
                    }
                    Stepper("\(days) sessions a week", value: $days, in: 1...4)
                        .font(MonoFont.body()).foregroundStyle(MonoColor.textPrimary)
                    PrimaryButton(title: profile.secondPlanRaw.isEmpty ? "Start second plan" : "Switch second plan") {
                        profile.secondPlanRaw = choice.rawValue
                        profile.secondPlanDaysPerWeek = days
                        profile.secondPlanStartedAt = .now
                        dismiss()
                    }
                    if !profile.secondPlanRaw.isEmpty {
                        SecondaryButton(title: "End second plan") {
                            profile.secondPlanRaw = ""
                            profile.secondPlanStartedAt = nil
                            dismiss()
                        }
                    }
                }
                .padding(MonoSpacing.s16)
            }
            .monoScreen()
            .navigationTitle("Second plan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
            .onAppear {
                choice = SecondPlan(rawValue: profile.secondPlanRaw) ?? .conditioning
                days = profile.secondPlanDaysPerWeek
            }
        }
    }
}
