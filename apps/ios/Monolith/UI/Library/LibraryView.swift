import DesignSystem
import SwiftUI

/// Library (F-06): search/filter protocols and exercises, today's workout hero, and on-device catalog.
struct LibraryView: View {
    @Bindable var profile: Profile
    @State private var mode: LibraryCatalog.Mode = .program
    @State private var filter: LibraryCatalog.Filter = .all
    @State private var query = ""
    @State private var selectedStandalone: LibraryCatalog.ProtocolItem?
    @State private var showQuickSheet = false
    @State private var showMenu = false

    private var todayIndex: Int { profile.completedSessions % ProgramTemplate.sessions.count }
    private var todayLabel: String { ProgramTemplate.label(sessionIndex: todayIndex) }
    private var todayCount: Int { ProgramTemplate.sessions[todayIndex].slots.count }

    private var filteredProtocols: [LibraryCatalog.ProtocolItem] {
        let all = LibraryCatalog.allProtocols(goal: profile.goal, daysPerWeek: profile.daysPerWeek)
        return LibraryCatalog.filterProtocols(all, category: filter, query: query)
    }

    private var filteredExercises: [Exercise] {
        LibraryCatalog.filterExercises(query: query)
    }

    private var initials: String {
        let trimmed = profile.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.first.map { String($0).uppercased() } ?? "M"
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            ScrollView {
                VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                    VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                        MonoLabel(text: "PROTOCOL INDEX // \(profile.goal.label)", color: MonoColor.primary)
                        MonoHeading(text: "Library", size: MonoTypeSize.display2)
                    }
                    LibraryFilterHeader(query: $query, filter: $filter)
                    todayHeroSection
                    modeChips
                    if mode == .program { protocolsSection } else { exercisesSection }
                }
                .padding(MonoSpacing.s16)
                .padding(.bottom, MonoSpacing.s48)
            }
            fabButton
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            LibraryTopBar(initials: initials) { showMenu = true }
        }
        .monoScreen()
        .toolbar(.hidden, for: .navigationBar)
        .sheet(item: $selectedStandalone) { ProtocolPreviewSheet(item: $0) }
        .sheet(isPresented: $showQuickSheet) { LibraryQuickSheet().presentationDetents([.medium]) }
        .sheet(isPresented: $showMenu) {
            AppMenuSheet(profile: profile)
                .presentationDetents([.medium, .large])
        }
    }

    private var todayHeroSection: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s8) {
            MonoLabel(text: "01. TODAY'S WORKOUT", color: MonoColor.secondary)
            NavigationLink {
                WorkoutDetailView(profile: profile, sessionIndex: todayIndex)
            } label: {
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
                        .font(MonoFont.mono(MonoTypeSize.label1))
                        .tracking(1)
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .foregroundStyle(active ? MonoColor.primary : MonoColor.secondary)
                        .background(active ? MonoColor.surfaceContainer : MonoColor.surfaceLow)
                        .overlay(alignment: .leading) {
                            if active { Rectangle().fill(MonoColor.primary).frame(width: 2) }
                        }
                        .overlay(Rectangle().stroke(active ? MonoColor.primary : MonoColor.outlineGhost, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var protocolsSection: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            HStack {
                MonoLabel(text: "02. ALL PROTOCOLS", color: MonoColor.secondary)
                Spacer()
                MonoLabel(text: "\(filteredProtocols.count) FOUND", color: MonoColor.primary)
            }
            if filteredProtocols.isEmpty {
                emptyBox("No protocols match \"\(query)\". Clear the filter to view all protocols.")
            } else {
                ForEach(filteredProtocols) { item in
                    if let idx = item.sessionIndex {
                        NavigationLink {
                            WorkoutDetailView(profile: profile, sessionIndex: idx)
                        } label: {
                            ProtocolRowCard(item: item, isActiveToday: idx == todayIndex)
                        }
                        .buttonStyle(.plain)
                    } else {
                        Button { selectedStandalone = item } label: {
                            ProtocolRowCard(item: item, isActiveToday: false)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var exercisesSection: some View {
        let groups = Dictionary(grouping: filteredExercises, by: \.pattern)
        return VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            HStack {
                MonoLabel(text: "02. EXERCISES // CATALOG", color: MonoColor.secondary)
                Spacer()
                MonoLabel(text: "\(filteredExercises.count) MOVEMENTS", color: MonoColor.primary)
            }
            if filteredExercises.isEmpty {
                emptyBox("No exercises match \"\(query)\".")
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
                .frame(width: 52, height: 52)
                .background(MonoColor.primary)
                .overlay(Rectangle().stroke(MonoColor.bgBase, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .padding(MonoSpacing.s16)
        .accessibilityLabel("Add or refine protocol")
    }

    private func emptyBox(_ message: String) -> some View {
        Text(message)
            .font(MonoFont.body(MonoTypeSize.label1))
            .foregroundStyle(MonoColor.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(MonoSpacing.s12)
            .background(MonoColor.surfaceLow)
            .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
    }
}
