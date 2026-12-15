import DesignSystem
import SwiftData
import SwiftUI

/// Library (F-06, F4): in-place category filtering (`ALL` / `STRENGTH` / `ENDURANCE`),
/// search, today's workout hero, and on-device protocol/exercise catalog.
struct LibraryView: View {
    @Bindable var profile: Profile
    @State private var mode: LibraryCatalog.Mode = .program
    @State private var filter: LibraryCatalog.Filter = .all
    @State private var query = ""
    @State private var expandedProtocolId: String?
    @State private var showQuickSheet = false
    @State private var showImportSheet = false
    @State private var showMenu = false
    @State private var playing: LibraryCatalog.ProtocolItem?
    @State private var pendingAlt: LibraryCatalog.ProtocolItem?
    @State private var showChangeProgram = false
    @State private var showSecondPlan = false
    @Query(sort: \WorkoutLog.startedAt, order: .reverse) private var logs: [WorkoutLog]

    private var todayIndex: Int { profile.completedSessions % ProgramTemplate.sessions.count }
    private var todayLabel: String { ProgramTemplate.label(sessionIndex: todayIndex) }
    private var todayCount: Int { ProgramTemplate.sessions[todayIndex].slots.count }
    private var isFiltering: Bool { filter != .all || !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    private var filteredProtocols: [LibraryCatalog.ProtocolItem] {
        let all = LibraryCatalog.allProtocols(goal: profile.goal, daysPerWeek: profile.daysPerWeek, bodyGoal: profile.bodyGoal, experience: profile.experience)
        return LibraryCatalog.filterProtocols(all, category: filter, query: query).filter { $0.sessionIndex == nil }
    }

    private var filteredExercises: [Exercise] {
        LibraryCatalog.filterExercises(category: filter, query: query)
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
                    LibraryFilterHeader(query: $query, filter: $filter)
                    modeChips
                    if !isFiltering && mode == .program {
                        todayHeroSection
                    }
                    if mode == .program { protocolsSection } else { exercisesSection }
                }
                .padding(MonoSpacing.s16)
                .padding(.bottom, MonoSpacing.s48)
                .animation(.easeOut(duration: 0.16), value: filter)
                .animation(.easeOut(duration: 0.16), value: mode)
            }
            LibraryFab(onChange: { showChangeProgram = true }, onSecondPlan: { showSecondPlan = true })
        }
        .monoScreen()
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showQuickSheet) {
            RefineProgramSheet(profile: profile).presentationDetents([.large])
        }
        .sheet(isPresented: $showChangeProgram) { ChangeProgramSheet(profile: profile) }
        .alert("Second plans are coming next", isPresented: $showSecondPlan) { Button("OK") {} } message: {
            Text("Running a conditioning or running plan alongside your main program is being built as a Premium feature.")
        }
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
                        .foregroundStyle(active ? MonoColor.textPrimary : MonoColor.secondary)
                        .overlay(alignment: .bottom) {
                            Rectangle().fill(active ? MonoColor.primary : MonoColor.outlineGhost).frame(height: active ? 2 : 1)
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
                ForEach(filteredProtocols) { item in
                    if let idx = item.sessionIndex {
                        NavigationLink { WorkoutDetailView(profile: profile, sessionIndex: idx) } label: {
                            ProtocolRowCard(item: item, isActiveToday: idx == todayIndex)
                        }.buttonStyle(.plain)
                    } else {
                        StandaloneProtocolRow(item: item, expandedId: $expandedProtocolId) {
                            if logs.first.map({ Calendar.current.isDateInToday($0.startedAt) }) == true { playing = item } else { pendingAlt = item }
                        }
                    }
                }
            }
        }
    }

    private var exercisesSection: some View {
        let groups = Dictionary(grouping: filteredExercises, by: \.pattern)
        return VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            HStack {
                MonoLabel(text: filter == .all ? "Exercises" : "\(filter.rawValue.capitalized) exercises", color: MonoColor.secondary)
                Spacer()
                MonoLabel(text: "\(filteredExercises.count) movements", color: MonoColor.primary)
            }
            if filteredExercises.isEmpty {
                emptyBox("No exercises match your current filter.")
            } else {
                ForEach(groups.keys.sorted { $0.label < $1.label }, id: \.self) { pattern in
                    MonoLabel(text: pattern.label, color: MonoColor.primary)
                    ForEach(groups[pattern] ?? []) { ex in
                        NavigationLink { ExerciseDetailView(exercise: ex) } label: { ExerciseRowCard(exercise: ex) }
                            .buttonStyle(.plain)
                    }
                }
            }
        }
    }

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
