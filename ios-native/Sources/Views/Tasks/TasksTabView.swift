import SwiftUI

struct TasksTabView: View {
    @Environment(WouldYouIQStore.self) private var store

    enum SubTab: String, CaseIterable, Identifiable {
        case tasks = "Tasks"
        case elo = "ELO"
        case insights = "Insights"
        var id: String { rawValue }
    }

    enum LayoutMode: String, CaseIterable, Identifiable {
        case list = "List"
        case board = "Board"
        var id: String { rawValue }
    }

    enum EloScope: String, CaseIterable, Identifiable {
        case tasks = "Task ELO"
        case projects = "Project ELO"
        var id: String { rawValue }
    }

    @State private var subTab: SubTab = .tasks
    @State private var layoutMode: LayoutMode = .list
    @State private var filter: TaskFilter = .all
    @State private var eloScope: EloScope = .tasks
    @State private var quickAddText: String = ""
    @State private var quickAddProjectId: String = "personal"
    @State private var expandedTaskIds: Set<String> = []
    @State private var editingTask: PriorityTask?
    @State private var showingNewTaskSheet: Bool = false
    @State private var showingNewProjectSheet: Bool = false

    var body: some View {
        ZStack {
            AppTheme.bg.ignoresSafeArea()

            VStack(spacing: 12) {
                topHeader
                subTabBar

                switch subTab {
                case .tasks:
                    tasksContent
                case .elo:
                    eloContent
                case .insights:
                    insightsContent
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
        }
        .sheet(isPresented: $showingNewTaskSheet) {
            TaskEditorSheet(existingTask: nil)
        }
        .sheet(item: $editingTask) { task in
            TaskEditorSheet(existingTask: task)
        }
        .sheet(isPresented: $showingNewProjectSheet) {
            ProjectEditorSheet()
        }
    }

    private var topHeader: some View {
        HStack {
            Text("Tasks")
                .font(.largeTitle.weight(.heavy))
                .foregroundStyle(AppTheme.textPrimary)

            Spacer()

            if subTab == .tasks {
                HStack(spacing: 4) {
                    ForEach(LayoutMode.allCases) { mode in
                        Button {
                            layoutMode = mode
                        } label: {
                            Text(mode.rawValue)
                                .font(.caption.weight(.bold))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(layoutMode == mode ? AppTheme.s3 : Color.clear, in: Capsule())
                                .foregroundStyle(layoutMode == mode ? AppTheme.textPrimary : AppTheme.textMuted)
                        }
                    }
                }
                .padding(3)
                .background(AppTheme.s1, in: Capsule())
                .overlay(Capsule().stroke(AppTheme.border, lineWidth: 1))

                Button {
                    showingNewTaskSheet = true
                } label: {
                    Image(systemName: "plus")
                        .font(.subheadline.weight(.bold))
                        .frame(width: 34, height: 34)
                        .background(AppTheme.violet, in: Circle())
                        .foregroundStyle(.white)
                }
                .accessibilityLabel("Add task")
                .accessibilityIdentifier("tasks_add_button")
            }
        }
    }

    private var subTabBar: some View {
        HStack(spacing: 4) {
            ForEach(SubTab.allCases) { tab in
                Button {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.9)) {
                        subTab = tab
                    }
                } label: {
                    Text(tab.rawValue)
                        .font(.subheadline.weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(subTab == tab ? AppTheme.s2 : Color.clear, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                        .foregroundStyle(subTab == tab ? AppTheme.textPrimary : AppTheme.textMuted)
                }
                .accessibilityIdentifier("tasks_subtab_\(tab.rawValue.lowercased())")
            }
        }
        .padding(4)
        .cardSurface(background: AppTheme.s1, cornerRadius: 14)
    }

    private var tasksContent: some View {
        let visibleTasks = EloEngine.filteredTasks(store.snapshot.tasks, filter: filter, sortMode: store.snapshot.sortMode)

        return VStack(spacing: 10) {
            HStack(spacing: 8) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(TaskFilter.allCases) { item in
                            Button {
                                filter = item
                            } label: {
                                Text(item.label)
                                    .font(.caption.weight(.bold))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(filter == item ? AppTheme.violet : AppTheme.s1, in: Capsule())
                                    .overlay(Capsule().stroke(filter == item ? AppTheme.violet : AppTheme.border, lineWidth: 1))
                                    .foregroundStyle(filter == item ? .white : AppTheme.textSecondary)
                            }
                        }
                    }
                }

                Menu {
                    ForEach(TaskSortMode.allCases) { mode in
                        Button {
                            store.setSortMode(mode)
                        } label: {
                            if store.snapshot.sortMode == mode {
                                Label(mode.label, systemImage: "checkmark")
                            } else {
                                Text(mode.label)
                            }
                        }
                    }
                    Divider()
                    Button {
                        showingNewProjectSheet = true
                    } label: {
                        Label("New Project", systemImage: "folder.badge.plus")
                    }
                } label: {
                    Image(systemName: "arrow.up.arrow.down.circle")
                        .font(.title3)
                        .foregroundStyle(AppTheme.violetSoft)
                }
                .accessibilityLabel("Sort and project options")
            }

            if visibleTasks.isEmpty {
                Spacer()
                VStack(spacing: 10) {
                    Image(systemName: "tray")
                        .font(.system(size: 36))
                        .foregroundStyle(AppTheme.textMuted)
                    Text("No tasks in \(filter.label)")
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("Add a task below or switch filters.")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                Spacer()
            } else if layoutMode == .list {
                ScrollView {
                    LazyVStack(spacing: 14) {
                        ForEach(store.snapshot.projects.sorted(by: { $0.order < $1.order })) { project in
                            let groupTasks = visibleTasks.filter { $0.projectId == project.id }
                            if !groupTasks.isEmpty {
                                projectSection(project: project, tasks: groupTasks)
                            }
                        }

                        let orphanTasks = visibleTasks.filter { task in
                            !store.snapshot.projects.contains(where: { $0.id == task.projectId })
                        }
                        if !orphanTasks.isEmpty {
                            ForEach(orphanTasks) { task in
                                taskRow(task: task, rankIndex: visibleTasks.firstIndex(where: { $0.id == task.id }) ?? 0)
                            }
                        }
                    }
                    .padding(.bottom, 8)
                }
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 12) {
                        ForEach(store.snapshot.projects.sorted(by: { $0.order < $1.order })) { project in
                            let groupTasks = visibleTasks.filter { $0.projectId == project.id }
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Text(project.name)
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(Color(hex: project.colorHex))
                                    Spacer()
                                    Text("\(groupTasks.count)")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(AppTheme.textMuted)
                                }
                                ScrollView {
                                    LazyVStack(spacing: 8) {
                                        ForEach(groupTasks) { task in
                                            taskRow(task: task, rankIndex: visibleTasks.firstIndex(where: { $0.id == task.id }) ?? 0)
                                        }
                                    }
                                }
                            }
                            .padding(12)
                            .frame(width: 280)
                            .cardSurface(background: AppTheme.s1, cornerRadius: 16)
                        }
                    }
                    .padding(.bottom, 8)
                }
            }

            quickAddBar
        }
    }

    private func projectSection(project: TaskProject, tasks: [PriorityTask]) -> some View {
        let projectColor = Color(hex: project.colorHex)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text("\(project.code) · \(project.name)")
                    .font(.caption.weight(.heavy))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(projectColor.opacity(0.18), in: Capsule())
                    .overlay(Capsule().stroke(projectColor.opacity(0.5), lineWidth: 1))
                    .foregroundStyle(projectColor)

                Spacer()

                Text("\(tasks.count) items")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.textMuted)
            }

            ForEach(tasks) { task in
                let globalIndex = EloEngine.forYouQueue(tasks: store.snapshot.tasks)
                    .firstIndex(where: { $0.id == task.id }) ?? 0
                taskRow(task: task, rankIndex: globalIndex)
            }
        }
    }

    private func taskRow(task: PriorityTask, rankIndex: Int) -> some View {
        let isExpanded = expandedTaskIds.contains(task.id)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                Button {
                    HapticEngine.notify(.success, enabled: store.snapshot.hapticsEnabled)
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                        store.toggleTaskDone(id: task.id)
                    }
                } label: {
                    Image(systemName: task.isDone ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(task.isDone ? AppTheme.emerald : AppTheme.violetSoft)
                }
                .accessibilityLabel(task.isDone ? "Mark \(task.title) incomplete" : "Mark \(task.title) complete")

                Text(task.emoji)
                    .font(.title3)
                    .frame(width: 36, height: 36)
                    .background(AppTheme.s2, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(task.title)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(task.isDone ? AppTheme.textMuted : AppTheme.textPrimary)
                            .strikethrough(task.isDone)
                            .lineLimit(2)

                        if task.isEssential {
                            Image(systemName: "star.fill")
                                .font(.caption2)
                                .foregroundStyle(AppTheme.gold)
                        } else if rankIndex == 0 && !task.isDone {
                            Text("🥇")
                                .font(.caption)
                        } else if rankIndex == 1 && !task.isDone {
                            Text("🥈")
                                .font(.caption)
                        } else if rankIndex == 2 && !task.isDone {
                            Text("🥉")
                                .font(.caption)
                        }
                    }

                    HStack(spacing: 6) {
                        if let shortDeadline = task.deadline.shortLabel {
                            Text(shortDeadline)
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(task.deadline == .today ? AppTheme.coral : AppTheme.amber)
                        }
                        if !task.subtasks.isEmpty {
                            Text("\(task.completedSubtasksCount)/\(task.subtasks.count) steps")
                                .font(.caption2)
                                .foregroundStyle(AppTheme.textMuted)
                        } else {
                            Text(task.formattedDuration)
                                .font(.caption2)
                                .foregroundStyle(AppTheme.textMuted)
                        }
                        Text("ELO \(task.elo)")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(AppTheme.violetSoft)
                    }
                }

                Spacer(minLength: 4)

                Button {
                    HapticEngine.selection(enabled: store.snapshot.hapticsEnabled)
                    store.toggleTaskEssential(id: task.id)
                } label: {
                    Image(systemName: task.isEssential ? "star.fill" : "star")
                        .font(.subheadline)
                        .foregroundStyle(task.isEssential ? AppTheme.gold : AppTheme.textMuted)
                        .padding(6)
                }
                .accessibilityLabel("Toggle essential for \(task.title)")

                if !task.subtasks.isEmpty {
                    Button {
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.9)) {
                            if isExpanded {
                                expandedTaskIds.remove(task.id)
                            } else {
                                expandedTaskIds.insert(task.id)
                            }
                        }
                    } label: {
                        Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(AppTheme.textMuted)
                            .padding(6)
                    }
                    .accessibilityLabel("Toggle subtasks")
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                editingTask = task
            }
            .contextMenu {
                Button {
                    editingTask = task
                } label: {
                    Label("Edit", systemImage: "pencil")
                }
                Button {
                    store.toggleTaskEssential(id: task.id)
                } label: {
                    Label(task.isEssential ? "Remove Essential" : "Pin Essential", systemImage: "star")
                }
                Button(role: .destructive) {
                    store.deleteTask(id: task.id)
                } label: {
                    Label("Delete", systemImage: "trash")
                }
            }

            if isExpanded && !task.subtasks.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(task.subtasks) { sub in
                        Button {
                            HapticEngine.selection(enabled: store.snapshot.hapticsEnabled)
                            store.toggleSubtask(taskId: task.id, subtaskId: sub.id)
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: sub.isDone ? "checkmark.square.fill" : "square")
                                    .font(.caption)
                                    .foregroundStyle(sub.isDone ? AppTheme.emerald : AppTheme.textMuted)
                                Text(sub.emoji)
                                    .font(.caption)
                                Text(sub.title)
                                    .font(.caption)
                                    .foregroundStyle(sub.isDone ? AppTheme.textMuted : AppTheme.textSecondary)
                                    .strikethrough(sub.isDone)
                                Spacer()
                            }
                        }
                    }
                }
                .padding(.leading, 44)
                .padding(.top, 2)
            }
        }
        .padding(12)
        .cardSurface(
            background: AppTheme.s1,
            borderColor: task.isEssential ? AppTheme.gold.opacity(0.45) : AppTheme.border,
            cornerRadius: 16
        )
    }

    private var quickAddBar: some View {
        HStack(spacing: 8) {
            TextField("Add a task...", text: $quickAddText)
                .textFieldStyle(.plain)
                .font(.subheadline)
                .foregroundStyle(AppTheme.textPrimary)
                .submitLabel(.done)
                .onSubmit {
                    submitQuickAdd()
                }
                .accessibilityIdentifier("tasks_quick_add_field")

            Menu {
                ForEach(store.snapshot.projects) { project in
                    Button(project.name) {
                        quickAddProjectId = project.id
                    }
                }
            } label: {
                let active = store.project(for: quickAddProjectId) ?? store.snapshot.projects.first
                Circle()
                    .fill(Color(hex: active?.colorHex ?? "#F59E0B"))
                    .frame(width: 10, height: 10)
                    .padding(8)
                    .background(AppTheme.s2, in: Circle())
            }

            Button {
                submitQuickAdd()
            } label: {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.title3)
                    .foregroundStyle(quickAddText.trimmingCharacters(in: .whitespaces).isEmpty ? AppTheme.textMuted : AppTheme.violet)
            }
            .disabled(quickAddText.trimmingCharacters(in: .whitespaces).isEmpty)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .cardSurface(background: AppTheme.s1, cornerRadius: 16)
        .padding(.bottom, 8)
    }

    private func submitQuickAdd() {
        let targetProjectId = store.project(for: quickAddProjectId)?.id ?? store.snapshot.projects.first?.id ?? "personal"
        store.quickAddTask(title: quickAddText, projectId: targetProjectId)
        quickAddText = ""
    }

    // MARK: - ELO Leaderboard

    private var eloContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Importance rankings")
                            .font(.title3.weight(.heavy))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text("Updated live by your pairwise choices")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }

                    Spacer()

                    Button {
                        store.openArena(mode: eloScope == .tasks ? .tasks : .projects)
                    } label: {
                        Text(eloScope == .tasks ? "Rank Tasks" : "Rank Projects")
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(AppTheme.violet, in: Capsule())
                            .foregroundStyle(.white)
                    }
                    .accessibilityIdentifier("elo_rank_now_btn")
                }

                HStack(spacing: 4) {
                    ForEach(EloScope.allCases) { scope in
                        Button {
                            eloScope = scope
                        } label: {
                            Text(scope.rawValue)
                                .font(.caption.weight(.bold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(eloScope == scope ? AppTheme.s2 : Color.clear, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                .foregroundStyle(eloScope == scope ? AppTheme.textPrimary : AppTheme.textMuted)
                        }
                    }
                }
                .padding(3)
                .cardSurface(background: AppTheme.s1, cornerRadius: 12)

                if eloScope == .tasks {
                    let ranked = EloEngine.sortedTasks(store.snapshot.tasks.filter { !$0.isDone }, sortMode: .importance)
                    let maxElo = max(1250, ranked.map(\.elo).max() ?? 1250)
                    let minElo = min(1100, ranked.map(\.elo).min() ?? 1100)

                    ForEach(Array(ranked.enumerated()), id: \.element.id) { index, task in
                        let norm = Double(task.elo - minElo) / Double(max(1, maxElo - minElo))
                        eloLeaderboardRow(
                            index: index,
                            emoji: task.emoji,
                            title: task.title,
                            subtitle: task.isEssential ? "Essential · Pinned #1" : task.formattedDuration,
                            elo: task.elo,
                            progress: task.isEssential ? 1.0 : max(0.12, norm),
                            isHighlighted: task.isEssential || index == 0
                        )
                    }
                } else {
                    let rankedProjects = store.snapshot.projects.sorted { $0.elo > $1.elo }
                    let maxElo = max(1250, rankedProjects.map(\.elo).max() ?? 1250)
                    let minElo = min(1100, rankedProjects.map(\.elo).min() ?? 1100)

                    ForEach(Array(rankedProjects.enumerated()), id: \.element.id) { index, project in
                        let norm = Double(project.elo - minElo) / Double(max(1, maxElo - minElo))
                        eloLeaderboardRow(
                            index: index,
                            emoji: "📁",
                            title: project.name,
                            subtitle: "\(project.code) · \(project.comparisonsCount) comparisons",
                            elo: project.elo,
                            progress: max(0.15, norm),
                            isHighlighted: index == 0
                        )
                    }
                }
            }
            .padding(.bottom, 16)
        }
    }

    private func eloLeaderboardRow(
        index: Int,
        emoji: String,
        title: String,
        subtitle: String,
        elo: Int,
        progress: Double,
        isHighlighted: Bool
    ) -> some View {
        VStack(spacing: 8) {
            HStack(spacing: 12) {
                Text(index == 0 ? "🥇" : (index == 1 ? "🥈" : (index == 2 ? "🥉" : "\(index + 1)")))
                    .font(.subheadline.weight(.bold))
                    .frame(width: 24)
                    .foregroundStyle(AppTheme.textMuted)

                Text(emoji)
                    .font(.title3)
                    .frame(width: 36, height: 36)
                    .background(AppTheme.s2, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(subtitle)
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textMuted)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 1) {
                    Text("\(elo)")
                        .font(.subheadline.weight(.heavy))
                        .monospacedDigit()
                        .foregroundStyle(AppTheme.violetSoft)
                    Text("ELO")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(AppTheme.textMuted)
                }
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(AppTheme.s3)
                    Capsule()
                        .fill(isHighlighted ? AppTheme.gold : AppTheme.violet)
                        .frame(width: max(12, geo.size.width * progress))
                }
            }
            .frame(height: 5)
        }
        .padding(14)
        .cardSurface(
            background: AppTheme.s1,
            borderColor: isHighlighted ? AppTheme.gold.opacity(0.45) : AppTheme.border,
            cornerRadius: 16
        )
    }

    // MARK: - Insights

    private var insightsContent: some View {
        let insights = InsightsEngine.buildTaskInsights(tasks: store.snapshot.tasks)
        return ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Hey \(store.snapshot.user.name)!")
                    .font(.title2.weight(.heavy))
                    .foregroundStyle(AppTheme.textPrimary)

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    statTile(title: "Total XP", value: "\(store.snapshot.user.xp)", accent: AppTheme.violetSoft)
                    statTile(title: "Day Streak", value: "\(store.snapshot.user.streak)", accent: AppTheme.amber)
                    statTile(title: "Comparisons", value: "\(store.snapshot.user.comparisonsTotal)", accent: AppTheme.cyan)
                    statTile(title: "Tasks Done", value: "\(store.snapshot.user.tasksCompleted)", accent: AppTheme.emerald)
                }

                Text("PRIORITY SIGNALS")
                    .font(.caption.weight(.bold))
                    .tracking(0.8)
                    .foregroundStyle(AppTheme.textMuted)
                    .padding(.top, 4)

                ForEach(insights) { insight in
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text(insight.badge)
                                .font(.caption2.weight(.heavy))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(AppTheme.violet.opacity(0.2), in: Capsule())
                                .foregroundStyle(AppTheme.violetSoft)
                            Spacer()
                            Text(insight.emoji)
                                .font(.title3)
                        }

                        Text(insight.title)
                            .font(.headline)
                            .foregroundStyle(AppTheme.textPrimary)
                        Text(insight.subtitle)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.gold)
                        Text(insight.detail)
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)

                        if insight.action != .none {
                            Button {
                                HapticEngine.impact(.light, enabled: store.snapshot.hapticsEnabled)
                                store.applyTaskInsight(insight)
                            } label: {
                                Text(insight.ctaLabel)
                                    .font(.caption.weight(.bold))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(AppTheme.violet, in: Capsule())
                                    .foregroundStyle(.white)
                            }
                        }
                    }
                    .padding(14)
                    .cardSurface(background: AppTheme.s1, cornerRadius: 16)
                }
            }
            .padding(.bottom, 16)
        }
    }

    private func statTile(title: String, value: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(.title2.weight(.heavy))
                .monospacedDigit()
                .foregroundStyle(accent)
            Text(title)
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .cardSurface(background: AppTheme.s1, cornerRadius: 14)
    }
}
