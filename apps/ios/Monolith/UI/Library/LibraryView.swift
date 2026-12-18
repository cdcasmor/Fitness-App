import DesignSystem
import SwiftData
import SwiftUI

/// Library (F-06, F4): in-place category filtering (`ALL` / `STRENGTH` / `ENDURANCE`),
/// search, today's workout hero, and on-device protocol/exercise catalog.
struct LibraryView: View {
    @Bindable var profile: Profile
    @State private var mode: LibraryCatalog.Mode
    @State private var filter: LibraryCatalog.Filter = .all
    @State private var query = ""
    @State private var showQuickSheet = false
    @State private var showImportSheet = false
    @State private var showMenu = false
    @State private var playing: LibraryCatalog.ProtocolItem?
    @State private var pendingAlt: LibraryCatalog.ProtocolItem?
    @State private var showChangeProgram = false
    @State private var showSecondPlan = false
    @Query(sort: \WorkoutLog.startedAt, order: .reverse) private var logs: [WorkoutLog]
    @Query(sort: [SortDescriptor(\PlannedExercise.order)]) private var planned: [PlannedExercise]

    init(profile: Profile, initialMode: LibraryCatalog.Mode = .program) {
        self.profile = profile
        _mode = State(initialValue: initialMode)
    }

    private var todayIndex: Int { ExerciseEncyclopedia.todaySessionIndex(for: profile) }
    private var todayLabel: String { ProgramSchedule.label(todayIndex) }
    private var todayCount: Int {
        let count = planned.filter { $0.weekNumber == profile.week && $0.sessionIndex == todayIndex }.count
        return count > 0 ? count : ProgramSchedule.session(todayIndex).exerciseIds.count
    }
    private var isFiltering: Bool { filter != .all || !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    private var filteredProtocols: [LibraryCatalog.ProtocolItem] {
        let all = LibraryCatalog.allProtocols(goal: profile.goal, daysPerWeek: profile.daysPerWeek, bodyGoal: profile.bodyGoal, experience: profile.experience)
        return LibraryCatalog.filterProtocols(all, category: filter, query: query).filter { $0.sessionIndex == nil }
    }

    private var initials: String {
        let trimmed = profile.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.first.map { String($0).uppercased() } ?? "M"
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            ScrollView {
                VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                    HStack(alignment: .bottom) {
                        VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                            MonoLabel(text: profile.goal.label, color: MonoColor.primary)
                            MonoHeading(text: "Library", size: MonoTypeSize.display2)
                        }
                        Spacer()
                        HStack(spacing: MonoSpacing.s8) {
                            Button { showQuickSheet = true } label: {
                                Label("Refine", systemImage: "sparkle")
                                    .font(MonoFont.mono(MonoTypeSize.label1)).lineLimit(1).fixedSize()
                                    .foregroundStyle(MonoColor.onPrimary)
                                    .padding(.horizontal, MonoSpacing.s16).frame(minHeight: 44)
                                    .background(MonoColor.primary, in: Capsule())
                            }.buttonStyle(.plain)
                            Menu {
                                Button { showChangeProgram = true } label: { Label("Change my program", systemImage: "arrow.triangle.2.circlepath") }
                                Button { showImportSheet = true } label: { Label("Import a program", systemImage: "square.and.arrow.down") }
                            } label: {
                                Image(systemName: "ellipsis").font(.system(size: MonoTypeSize.title, weight: .semibold))
                                    .foregroundStyle(MonoColor.textPrimary)
                                    .frame(width: 44, height: 44).background(MonoColor.surfaceContainer, in: Circle())
                            }
                            .accessibilityLabel("More library actions")
                        }
                    }
                    LibraryFilterHeader(
                        query: $query,
                        filter: $filter,
                        showCategoryChips: mode == .program,
                        searchPrompt: mode == .program ? "FILTER BY PROTOCOL OR MUSCLE" : "SEARCH EXERCISES, PATTERN OR EQUIPMENT"
                    )
                    modeChips
                    if !isFiltering && mode == .program {
                        YourProgramCard(profile: profile)
                        todayHeroSection
                        UpNextRow(profile: profile, trainedThisWeek: GreetingHeader.trainedDays(logs.map(\.startedAt)).count)
                    }
                    if mode == .program { protocolsSection } else { exercisesSection }
                }
                .padding(MonoSpacing.s16)
                .padding(.bottom, MonoSpacing.s48)
                .animation(.easeOut(duration: 0.16), value: filter)
                .animation(.easeOut(duration: 0.16), value: mode)
            }
            if mode == .program {
                LibraryFab(onChange: { showChangeProgram = true }, onSecondPlan: { showSecondPlan = true })
            }
        }
        .monoScreen()
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showQuickSheet) {
            RefineProgramSheet(profile: profile).presentationDetents([.large])
        }
        .sheet(isPresented: $showChangeProgram) { ChangeProgramSheet(profile: profile) }
        .sheet(isPresented: $showSecondPlan) { SecondPlanSheet(profile: profile) }
        .sheet(isPresented: $showImportSheet) {
            ProgramImportSheet(profile: profile).presentationDetents([.large])
        }
        .fullScreenCover(item: $playing) { QuickSessionPlayer(item: $0) }
        .modifier(SubstitutionDialog(pending: $pendingAlt, plannedLabel: todayLabel, trainedToday: false) { item, choice in
            profile.completedSessions = ScheduleShift.completedSessions(after: choice, current: profile.completedSessions)
            pendingAlt = nil
            playing = item
        })
        .sheet(isPresented: $showMenu) {
            AppMenuSheet(profile: profile).presentationDetents([.medium, .large])
        }
    }

    private var todayHeroSection: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s8) {
            MonoLabel(text: "Today's workout", color: MonoColor.secondary)
            NavigationLink { WorkoutDetailView(profile: profile, sessionIndex: todayIndex) } label: {
                LibraryTodayHeroCard(sessionLabel: todayLabel, week: profile.week, exerciseCount: todayCount)
            }
            .buttonStyle(.plain)
        }
    }

    private var modeChips: some View {
        HStack(spacing: MonoSpacing.s8) {
            ForEach(LibraryCatalog.Mode.allCases) { item in
                let active = mode == item
                Button { mode = item } label: {
                    Text(item.rawValue)
                        .font(MonoFont.mono(MonoTypeSize.label1)).tracking(1)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle()) // whole tab is tappable, not just the letters
                        .foregroundStyle(active ? MonoColor.textPrimary : MonoColor.secondary)
                        .overlay(alignment: .bottom) {
                            Capsule().fill(active ? MonoColor.primary : Color.clear).frame(height: 2)
                        }
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var protocolsSection: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            HStack {
                MonoLabel(text: filter == .all ? "Alternatives to today" : "\(filter.rawValue.capitalized) alternatives", color: MonoColor.secondary)
                Spacer()
                MonoLabel(text: "\(filteredProtocols.count) shown", color: MonoColor.primary)
            }
            if filteredProtocols.isEmpty {
                emptyBox("No protocols match your current filter.")
            } else {
                ForEach(AlternativeGroups.sections(filteredProtocols)) { section in
                    AlternativeCarousel(section: section) { startAlternative($0) }
                }
            }
        }
    }

    private func startAlternative(_ item: LibraryCatalog.ProtocolItem) {
        if logs.first.map({ Calendar.current.isDateInToday($0.startedAt) }) == true { playing = item } else { pendingAlt = item }
    }

    private var exercisesSection: some View { ExerciseEncyclopediaSection(query: query) }

    private func emptyBox(_ message: String) -> some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s8) {
            Text(message).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
            if isFiltering {
                Button("Clear filters") { filter = .all; query = "" }
                    .font(MonoFont.mono(MonoTypeSize.label2)).foregroundStyle(MonoColor.primary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(MonoSpacing.s12).background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
    }
}
