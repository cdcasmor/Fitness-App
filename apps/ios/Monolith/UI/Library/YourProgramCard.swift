import DesignSystem
import SwiftData
import SwiftUI

/// Library › My program: the split you're on and where you are in the block; opens the program overview.
struct YourProgramCard: View {
    @Bindable var profile: Profile
    @Query(sort: [SortDescriptor(\PlannedExercise.order)]) private var planned: [PlannedExercise]
    @Query(sort: [SortDescriptor(\TrainingProgram.createdAt, order: .reverse)]) private var programs: [TrainingProgram]

    var body: some View {
        let summary = ProgramRationale.summary(planned: planned, profile: profile, program: programs.first)
        let progress = BlockProgress(completedSessions: profile.completedSessions, daysPerWeek: profile.daysPerWeek)
        NavigationLink { ProgramOverviewView(profile: profile) } label: {
            HStack(alignment: .center, spacing: MonoSpacing.s12) {
                VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                    MonoLabel(text: "Your program", color: MonoColor.secondary)
                    Text(summary.kind.label).font(MonoFont.display(MonoTypeSize.headline2)).foregroundStyle(MonoColor.textPrimary)
                    Text("\(profile.daysPerWeek) days · \(profile.sessionLengthMin) min · week \(progress.week) of \(BlockProgress.weeks)")
                        .font(MonoFont.mono(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: MonoTypeSize.label1, weight: .semibold)).foregroundStyle(MonoColor.primary)
            }
            .padding(MonoSpacing.s16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .monoGlassTile()
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Opens your program overview")
    }
}
