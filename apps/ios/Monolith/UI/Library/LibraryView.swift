import DesignSystem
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

    private var todayIndex: Int { profile.completedSessions % ProgramTemplate.sessions.count }
    private var todayLabel: String { ProgramTemplate.label(sessionIndex: todayIndex) }
    private var todayCount: Int { ProgramTemplate.sessions[todayIndex].slots.count }
    private var isFiltering: Bool { filter != .all || !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    private var filteredProtocols: [LibraryCatalog.ProtocolItem] {
        let all = LibraryCatalog.allProtocols(goal: profile.goal, daysPerWeek: profile.daysPerWeek, bodyGoal: profile.bodyGoal, experience: profile.experience)
        return LibraryCatalog.filterProtocols(all, category: filter, query: query)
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
                            Button { showImportSheet = true } label: {
                                HStack(spacing: MonoSpacing.s4) { AISparkle(); MonoLabel(text: "IMPORT", color: MonoColor.textPrimary) }
                                    .padding(.horizontal, MonoSpacing.s12).padding(.vertical, MonoSpacing.s8)
                                    .background(MonoColor.surfaceContainer)
                            }.buttonStyle(.plain)
                            Button { showQuickSheet = true } label: {
                                HStack(spacing: MonoSpacing.s4) { AISparkle(color: MonoColor.onPrimary); MonoLabel(text: "REFINE →", color: MonoColor.onPrimary) }
                                    .padding(.horizontal, MonoSpacing.s12).padding(.vertical, MonoSpacing.s8)
                                    .background(MonoColor.primary)
                            }.buttonStyle(.plain)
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
            fabButton
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            LibraryTopBar(initials: initials) { showMenu = true }
        }
        .monoScreen()
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showQuickSheet) {
            RefineProgramSheet(profile: profile).presentationDetents([.large])
        }
        .sheet(isPresented: $showImportSheet) {
            ProgramImportSheet(profile: profile).presentationDetents([.large])
        }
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
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .foregroundStyle(active ? MonoColor.primary : MonoColor.secondary)
                        .background(active ? MonoColor.surfaceContainer : MonoColor.surfaceLow)
                        .overlay(alignment: .leading) { if active { Rectangle().fill(MonoColor.primary).frame(width: 2) } }
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var protocolsSection: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            HStack {
                MonoLabel(text: filter == .all ? "All protocols" : "\(filter.rawValue.capitalized) protocols", color: MonoColor.secondary)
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
                        inlineStandaloneRow(item)
                    }
                }
            }
        }
    }

    private func inlineStandaloneRow(_ item: LibraryCatalog.ProtocolItem) -> some View {
        let expanded = expandedProtocolId == item.id
        return VStack(alignment: .leading, spacing: 0) {
            Button { expandedProtocolId = expanded ? nil : item.id } label: {
                ProtocolRowCard(item: item, isActiveToday: expanded)
            }
            .buttonStyle(.plain)
            if expanded {
                VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                    Text(item.overview).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
                    ForEach(item.blocks, id: \.self) { block in
                        Text("▸ \(block)").font(MonoFont.mono(MonoTypeSize.label2)).foregroundStyle(MonoColor.textPrimary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding(MonoSpacing.s12).background(MonoColor.surfaceLow)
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

    private var fabButton: some View {
        Button { showQuickSheet = true } label: {
            Image(systemName: "plus")
                .font(.system(size: MonoTypeSize.headline1, weight: .bold))
                .foregroundStyle(MonoColor.onPrimary)
                .frame(width: 52, height: 52).background(MonoColor.primary)
        }
        .buttonStyle(.plain).padding(MonoSpacing.s16)
        .accessibilityLabel("Add or refine protocol")
    }

    private func emptyBox(_ message: String) -> some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s8) {
            Text(message).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
            if isFiltering {
                Button("Clear filters") { filter = .all; query = "" }
                    .font(MonoFont.mono(MonoTypeSize.label2)).foregroundStyle(MonoColor.primary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(MonoSpacing.s12).background(MonoColor.surfaceLow)
    }
}
