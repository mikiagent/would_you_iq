import Foundation
import Observation
import os

@MainActor
@Observable
final class WouldYouIQStore {
    private static let logger = Logger(subsystem: "com.milankinzy.wouldyouiq", category: "Store")

    private(set) var snapshot: AppSnapshot
    var selectedTab: MainTab = .arena
    var arenaMode: ArenaMode = .tasks
    var arenaProgress: Int = 0
    var arenaDefenderId: String?
    var arenaRotationIndex: Int = 0
    var showDailyCompletion: Bool = false
    var toastMessage: String?

    private let persistenceDisabled: Bool
    private let fileURL: URL

    init(
        arguments: [String] = ProcessInfo.processInfo.arguments,
        fileURL: URL? = nil
    ) {
        let resolvedURL = fileURL ?? Self.defaultFileURL()
        self.fileURL = resolvedURL

        if arguments.contains("-UITEST_SAMPLE_DATA") {
            self.persistenceDisabled = true
            self.snapshot = SampleData.populatedSnapshot()
        } else if arguments.contains("-UITEST_ONBOARDING") {
            self.persistenceDisabled = true
            self.snapshot = AppSnapshot()
        } else {
            self.persistenceDisabled = false
            self.snapshot = Self.loadFromDisk(url: resolvedURL) ?? AppSnapshot()
        }

        ensureValidArenaState()
    }

    private static func defaultFileURL() -> URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL.temporaryDirectory
        return appSupport
            .appendingPathComponent("WouldYouIQ", isDirectory: true)
            .appendingPathComponent("state.json", isDirectory: false)
    }

    private static func loadFromDisk(url: URL) -> AppSnapshot? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        do {
            let data = try Data(contentsOf: url)
            return try JSONDecoder().decode(AppSnapshot.self, from: data)
        } catch {
            logger.error("Failed to decode state.json: \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }

    private func save() {
        guard !persistenceDisabled else { return }
        do {
            let dir = fileURL.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(snapshot)
            try data.write(to: fileURL, options: [.atomic])
        } catch {
            Self.logger.error("Failed to persist state.json: \(error.localizedDescription, privacy: .public)")
        }
    }

    // MARK: - Computed Helpers

    var levelInfo: LevelInfo {
        EloEngine.levelInfo(xp: snapshot.user.xp)
    }

    var currentArenaPair: ArenaPair? {
        let pool = EloEngine.arenaPool(
            mode: arenaMode,
            tasks: snapshot.tasks,
            projects: snapshot.projects,
            budgetItems: snapshot.budgetItems
        )
        return EloEngine.ensureArenaPair(
            pool: pool,
            preferredDefenderId: arenaDefenderId,
            rotationIndex: arenaRotationIndex
        )
    }

    var forYouQueue: [PriorityTask] {
        EloEngine.forYouQueue(tasks: snapshot.tasks)
    }

    func project(for id: String) -> TaskProject? {
        snapshot.projects.first(where: { $0.id == id })
    }

    // MARK: - Onboarding & Sample Data

    func completeOnboarding(name: String, tasks: [PriorityTask]) {
        let cleanedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        snapshot.user.name = cleanedName.isEmpty ? "Friend" : cleanedName
        snapshot.tasks = tasks
        snapshot.projects = SampleData.defaultProjects
        snapshot.onboardingCompleted = true
        arenaMode = .tasks
        arenaProgress = 0
        arenaRotationIndex = 0
        arenaDefenderId = nil
        selectedTab = .arena
        ensureValidArenaState()
        save()
        Analytics.capture(.onboardingCompleted, ["mode": "custom", "task_count": tasks.count])
    }

    func loadSampleData() {
        if !snapshot.onboardingCompleted {
            Analytics.capture(.onboardingCompleted, ["mode": "sample"])
        }
        let existingHaptics = snapshot.hapticsEnabled
        snapshot = SampleData.populatedSnapshot()
        snapshot.hapticsEnabled = existingHaptics
        arenaMode = .tasks
        arenaProgress = 0
        arenaRotationIndex = 0
        arenaDefenderId = nil
        showDailyCompletion = false
        selectedTab = .arena
        ensureValidArenaState()
        save()
    }

    func replayOnboarding() {
        snapshot.onboardingCompleted = false
        save()
    }

    func resetAllData() {
        snapshot = AppSnapshot()
        arenaMode = .tasks
        arenaProgress = 0
        arenaRotationIndex = 0
        arenaDefenderId = nil
        showDailyCompletion = false
        if !persistenceDisabled {
            try? FileManager.default.removeItem(at: fileURL)
        }
        Analytics.reset()
    }

    // MARK: - Arena Actions

    func setArenaMode(_ mode: ArenaMode) {
        arenaMode = mode
        arenaDefenderId = nil
        arenaRotationIndex = 0
        ensureValidArenaState()
    }

    func openArena(mode: ArenaMode) {
        setArenaMode(mode)
        selectedTab = .arena
    }

    func commitArenaDecision(_ decision: ArenaDecision) {
        guard let pair = currentArenaPair else { return }

        switch decision {
        case .skip:
            arenaRotationIndex += 1
            ensureValidArenaState()
            return

        case .markEssential:
            markArenaItemEssential(id: pair.challenger.id)
            snapshot.user.xp += EloEngine.essentialXP
            showToast("Pinned Essential · +\(EloEngine.essentialXP) XP")
            arenaRotationIndex += 1
            ensureValidArenaState()
            save()
            return

        case .challengerWins, .defenderWins:
            let winnerId = decision == .challengerWins ? pair.challenger.id : pair.defender.id
            let loserId = decision == .challengerWins ? pair.defender.id : pair.challenger.id
            applyEloMatch(winnerId: winnerId, loserId: loserId)

            snapshot.user.xp += EloEngine.comparisonXP
            snapshot.user.comparisonsTotal += 1
            arenaDefenderId = winnerId
            arenaRotationIndex += 1
            arenaProgress += 1
            Analytics.capture(.comparisonMade, ["mode": arenaMode.rawValue, "round": arenaProgress])

            if arenaProgress == EloEngine.dailyTargetRounds {
                let today = EloEngine.dayKey()
                if snapshot.user.lastCalibrationDay != today {
                    snapshot.user.streak += 1
                    snapshot.user.lastCalibrationDay = today
                }
                snapshot.user.xp += EloEngine.dailyCompletionXP
                showDailyCompletion = true
                Analytics.capture(.dailyCalibrationCompleted, ["streak": snapshot.user.streak])
            } else {
                showToast("+\(EloEngine.comparisonXP) XP")
            }

            ensureValidArenaState()
            save()
        }
    }

    private func applyEloMatch(winnerId: String, loserId: String) {
        switch arenaMode {
        case .tasks:
            guard let wIdx = snapshot.tasks.firstIndex(where: { $0.id == winnerId }),
                  let lIdx = snapshot.tasks.firstIndex(where: { $0.id == loserId }) else { return }
            let updated = EloEngine.updateElo(winner: snapshot.tasks[wIdx].elo, loser: snapshot.tasks[lIdx].elo)
            snapshot.tasks[wIdx].elo = updated.winner
            snapshot.tasks[wIdx].comparisonsCount += 1
            snapshot.tasks[lIdx].elo = updated.loser
            snapshot.tasks[lIdx].comparisonsCount += 1

        case .projects:
            guard let wIdx = snapshot.projects.firstIndex(where: { $0.id == winnerId }),
                  let lIdx = snapshot.projects.firstIndex(where: { $0.id == loserId }) else { return }
            let updated = EloEngine.updateElo(winner: snapshot.projects[wIdx].elo, loser: snapshot.projects[lIdx].elo)
            snapshot.projects[wIdx].elo = updated.winner
            snapshot.projects[wIdx].comparisonsCount += 1
            snapshot.projects[lIdx].elo = updated.loser
            snapshot.projects[lIdx].comparisonsCount += 1

        case .budget:
            guard let wIdx = snapshot.budgetItems.firstIndex(where: { $0.id == winnerId }),
                  let lIdx = snapshot.budgetItems.firstIndex(where: { $0.id == loserId }) else { return }
            let updated = EloEngine.updateElo(winner: snapshot.budgetItems[wIdx].elo, loser: snapshot.budgetItems[lIdx].elo)
            snapshot.budgetItems[wIdx].elo = updated.winner
            snapshot.budgetItems[wIdx].comparisonsCount += 1
            snapshot.budgetItems[lIdx].elo = updated.loser
            snapshot.budgetItems[lIdx].comparisonsCount += 1
        }
    }

    private func markArenaItemEssential(id: String) {
        switch arenaMode {
        case .tasks:
            if let idx = snapshot.tasks.firstIndex(where: { $0.id == id }) {
                snapshot.tasks[idx].isEssential = true
            }
        case .projects:
            break
        case .budget:
            if let idx = snapshot.budgetItems.firstIndex(where: { $0.id == id }) {
                snapshot.budgetItems[idx].isEssential = true
            }
        }
    }

    private func ensureValidArenaState() {
        let pool = EloEngine.arenaPool(
            mode: arenaMode,
            tasks: snapshot.tasks,
            projects: snapshot.projects,
            budgetItems: snapshot.budgetItems
        )
        if let pair = EloEngine.ensureArenaPair(pool: pool, preferredDefenderId: arenaDefenderId, rotationIndex: arenaRotationIndex) {
            arenaDefenderId = pair.defender.id
        } else {
            arenaDefenderId = nil
        }
    }

    // MARK: - Task & Project CRUD

    func setSortMode(_ mode: TaskSortMode) {
        snapshot.sortMode = mode
        save()
    }

    func toggleTaskDone(id: String) {
        guard let idx = snapshot.tasks.firstIndex(where: { $0.id == id }) else { return }
        let wasDone = snapshot.tasks[idx].isDone
        snapshot.tasks[idx].isDone.toggle()
        if !wasDone {
            snapshot.user.xp += EloEngine.taskDoneXP
            snapshot.user.tasksCompleted += 1
            showToast("Task Complete · +\(EloEngine.taskDoneXP) XP")
            Analytics.capture(.taskCompleted)
        }
        ensureValidArenaState()
        save()
    }

    func toggleTaskEssential(id: String) {
        guard let idx = snapshot.tasks.firstIndex(where: { $0.id == id }) else { return }
        snapshot.tasks[idx].isEssential.toggle()
        ensureValidArenaState()
        save()
    }

    func toggleSubtask(taskId: String, subtaskId: String) {
        guard let tIdx = snapshot.tasks.firstIndex(where: { $0.id == taskId }),
              let sIdx = snapshot.tasks[tIdx].subtasks.firstIndex(where: { $0.id == subtaskId }) else { return }
        snapshot.tasks[tIdx].subtasks[sIdx].isDone.toggle()
        save()
    }

    func upsertTask(_ task: PriorityTask) {
        if let idx = snapshot.tasks.firstIndex(where: { $0.id == task.id }) {
            snapshot.tasks[idx] = task
        } else {
            var newTask = task
            newTask.order = (snapshot.tasks.map(\.order).max() ?? -1) + 1
            snapshot.tasks.append(newTask)
            Analytics.capture(.taskCreated, ["source": "editor"])
        }
        ensureValidArenaState()
        save()
    }

    func quickAddTask(title: String, projectId: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let task = PriorityTask(
            emoji: "⚡",
            title: trimmed,
            detail: "Focused priority block.",
            timeEstimateMinutes: 25,
            elo: 1200,
            isEssential: false,
            deadline: .none,
            isDone: false,
            projectId: projectId,
            order: (snapshot.tasks.map(\.order).max() ?? -1) + 1
        )
        snapshot.tasks.append(task)
        Analytics.capture(.taskCreated, ["source": "quick_add"])
        ensureValidArenaState()
        save()
    }

    func deleteTask(id: String) {
        snapshot.tasks.removeAll { $0.id == id }
        ensureValidArenaState()
        save()
    }

    func upsertProject(_ project: TaskProject) {
        if let idx = snapshot.projects.firstIndex(where: { $0.id == project.id }) {
            snapshot.projects[idx] = project
        } else {
            var copy = project
            copy.order = (snapshot.projects.map(\.order).max() ?? -1) + 1
            snapshot.projects.append(copy)
        }
        save()
    }

    func deleteProject(id: String) {
        guard snapshot.projects.count > 1 else { return }
        snapshot.projects.removeAll { $0.id == id }
        let fallbackId = snapshot.projects[0].id
        for idx in snapshot.tasks.indices where snapshot.tasks[idx].projectId == id {
            snapshot.tasks[idx].projectId = fallbackId
        }
        save()
    }

    func applyTaskInsight(_ insight: PriorityInsight) {
        switch insight.action {
        case .addDeadline(let taskId):
            if let idx = snapshot.tasks.firstIndex(where: { $0.id == taskId }) {
                snapshot.tasks[idx].deadline = .today
            }
        case .markEssential(let taskId):
            if let idx = snapshot.tasks.firstIndex(where: { $0.id == taskId }) {
                snapshot.tasks[idx].isEssential = true
            }
        case .none:
            break
        }
        ensureValidArenaState()
        save()
    }

    // MARK: - Budget CRUD

    func updateMonthlyIncome(_ income: Double) {
        snapshot.user.monthlyIncome = max(0, income)
        save()
    }

    func upsertBudgetItem(_ item: BudgetItem) {
        if let idx = snapshot.budgetItems.firstIndex(where: { $0.id == item.id }) {
            snapshot.budgetItems[idx] = item
        } else {
            snapshot.budgetItems.append(item)
        }
        ensureValidArenaState()
        save()
    }

    func toggleBudgetItemEssential(id: String) {
        guard let idx = snapshot.budgetItems.firstIndex(where: { $0.id == id }) else { return }
        snapshot.budgetItems[idx].isEssential.toggle()
        ensureValidArenaState()
        save()
    }

    func deleteBudgetItem(id: String) {
        snapshot.budgetItems.removeAll { $0.id == id }
        ensureValidArenaState()
        save()
    }

    func applyBudgetInsight(_ insight: BudgetInsight) {
        switch insight.action {
        case .trimSpending(let itemId):
            if let idx = snapshot.budgetItems.firstIndex(where: { $0.id == itemId }) {
                snapshot.budgetItems[idx].monthlyAmount = max(0, (snapshot.budgetItems[idx].monthlyAmount * 0.85).rounded())
                showToast("Trimmed 15%")
            }
        case .boostSavings, .none:
            break
        }
        save()
    }

    // MARK: - Settings & Export

    func updateUserName(_ name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        snapshot.user.name = trimmed.isEmpty ? "Friend" : trimmed
        save()
    }

    func setHapticsEnabled(_ enabled: Bool) {
        snapshot.hapticsEnabled = enabled
        save()
    }

    func exportJSONData() -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return (try? encoder.encode(snapshot)) ?? Data()
    }

    // MARK: - Toast

    func showToast(_ message: String) {
        toastMessage = message
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.8))
            if self.toastMessage == message {
                self.toastMessage = nil
            }
        }
    }
}
