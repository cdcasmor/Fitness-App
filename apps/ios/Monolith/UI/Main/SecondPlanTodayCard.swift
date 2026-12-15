import DesignSystem
import SwiftData
import SwiftUI

/// R4-2b: "Also on your plan" card on Today for the active second plan.
struct SecondPlanTodayCard: View {
    let profile: Profile
    @Query(sort: \QuickSessionLog.startedAt) private var quickLogs: [QuickSessionLog]
    @State private var playing: LibraryCatalog.ProtocolItem?

    private var plan: SecondPlan? { SecondPlan(rawValue: profile.secondPlanRaw) }
    private var planLogs: [QuickSessionLog] {
        guard let plan, let start = profile.secondPlanStartedAt else { return [] }
        return quickLogs.filter { $0.startedAt >= start && plan.rotation.contains($0.protocolId) }
    }

    var body: some View {
        if let plan, let next = plan.nextSession(completedIds: planLogs.map(\.protocolId)) {
            let week = SecondPlan.weekProgress(logDates: planLogs.map(\.startedAt), target: profile.secondPlanDaysPerWeek)
            VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                HStack {
                    MonoLabel(text: "\(plan.title) plan", color: MonoColor.secondary)
                    Spacer()
                    MonoLabel(text: "\(week.done)/\(week.target) this week", color: week.done >= week.target ? MonoColor.primary : MonoColor.secondary)
                }
                Button { playing = next } label: { AlternativeCard(item: next, width: nil, height: 130) }
                    .buttonStyle(.plain)
            }
            .fullScreenCover(item: $playing) { QuickSessionPlayer(item: $0) }
        }
    }
}
