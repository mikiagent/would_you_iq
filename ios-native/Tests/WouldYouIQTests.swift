import Foundation
import Testing
@testable import WouldYouIQ

@Suite("WouldYouIQ Domain & Store Tests")
struct WouldYouIQTests {
    @Test("Elo update awards +16/-16 for equal ratings and clamps loser at 800")
    func eloUpdateBehavior() {
        let equal = EloEngine.updateElo(winner: 1200, loser: 1200)
        #expect(equal.winner == 1216)
        #expect(equal.loser == 1184)

        let floored = EloEngine.updateElo(winner: 1600, loser: 805)
        #expect(floored.loser >= 800)
    }

    @Test("For You queue prioritizes Essential > Today > This Week > Elo and excludes done")
    func forYouQueueOrdering() {
        let doneTask = PriorityTask(title: "Done", elo: 1900, isEssential: true, deadline: .today, isDone: true)
        let normalHigh = PriorityTask(title: "High Elo", elo: 1500, isEssential: false, deadline: .none)
        let dueToday = PriorityTask(title: "Today", elo: 1150, isEssential: false, deadline: .today)
        let dueWeek = PriorityTask(title: "Week", elo: 1180, isEssential: false, deadline: .thisWeek)
        let essentialLow = PriorityTask(title: "Essential", elo: 1100, isEssential: true, deadline: .none)

        let queue = EloEngine.forYouQueue(tasks: [doneTask, normalHigh, dueToday, dueWeek, essentialLow])
        #expect(queue.map(\.title) == ["Essential", "Today", "Week", "High Elo"])
    }

    @Test("Arena pool excludes done and essential items and never pairs identical IDs")
    func arenaPoolAndPairing() {
        let essential = PriorityTask(id: "t1", title: "Ess", isEssential: true)
        let done = PriorityTask(id: "t2", title: "Done", isDone: true)
        let a = PriorityTask(id: "t3", title: "A", elo: 1250)
        let b = PriorityTask(id: "t4", title: "B", elo: 1200)

        let pool = EloEngine.arenaPool(mode: .tasks, tasks: [essential, done, a, b], projects: [], budgetItems: [])
        #expect(pool.count == 2)

        let pair = EloEngine.ensureArenaPair(pool: pool, preferredDefenderId: "t3", rotationIndex: 0)
        #expect(pair != nil)
        #expect(pair?.challenger.id != pair?.defender.id)

        let tooSmall = EloEngine.ensureArenaPair(pool: Array(pool.prefix(1)), preferredDefenderId: nil, rotationIndex: 0)
        #expect(tooSmall == nil)
    }

    @Test("Budget totals, 5% flexible flagging, and alignment score")
    func budgetCalculations() {
        let items = [
            BudgetItem(id: "1", name: "Rent", monthlyAmount: 1500, category: .essential, isEssential: true, elo: 1200),
            BudgetItem(id: "2", name: "Gym", monthlyAmount: 60, category: .flexible, isEssential: false, elo: 1350),
            BudgetItem(id: "3", name: "Takeout", monthlyAmount: 300, category: .flexible, isEssential: false, elo: 1100),
        ]

        let totals = EloEngine.budgetTotals(income: 4000, items: items)
        #expect(totals.essentials == 1500)
        #expect(totals.flexible == 360)
        #expect(totals.totalSpent == 1860)
        #expect(totals.leftover == 2140)
        #expect(totals.spentPercent == 47)

        let flagged = EloEngine.flaggedFlexibleItems(income: 4000, items: items)
        #expect(flagged.map(\.name) == ["Takeout"])

        let misaligned = EloEngine.alignmentScore(items: items)
        #expect(misaligned < 100)
    }

    @Test("Level info progresses cleanly across XP thresholds")
    func levelProgression() {
        let lv1 = EloEngine.levelInfo(xp: 450)
        #expect(lv1.level == 1)
        #expect(lv1.currentXP == 450)
        #expect(lv1.neededXP == 1000)

        let lv2 = EloEngine.levelInfo(xp: 1200)
        #expect(lv2.level == 2)
        #expect(lv2.currentXP == 200)
    }

    @MainActor
    @Test("Store commits 3-round calibration, triggers streak + completion, and round-trips JSON")
    func storeLifecycleAndPersistence() throws {
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("wouldyouiq-test-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tempURL) }

        let store = WouldYouIQStore(arguments: [], fileURL: tempURL)
        store.loadSampleData()

        let startXP = store.snapshot.user.xp
        let startStreak = store.snapshot.user.streak

        store.commitArenaDecision(.challengerWins)
        store.commitArenaDecision(.defenderWins)
        store.commitArenaDecision(.challengerWins)

        #expect(store.showDailyCompletion == true)
        #expect(store.snapshot.user.streak == startStreak + 1)
        #expect(store.snapshot.user.xp == startXP + (3 * EloEngine.comparisonXP) + EloEngine.dailyCompletionXP)

        let data = store.exportJSONData()
        let decoded = try JSONDecoder().decode(AppSnapshot.self, from: data)
        #expect(decoded.tasks.count == store.snapshot.tasks.count)
        #expect(decoded.user.xp == store.snapshot.user.xp)
    }

    @Test("Analytics stays off without a PostHog key")
    func analyticsKeyParsing() {
        #expect(Analytics.configuredKey(in: nil) == nil)
        #expect(Analytics.configuredKey(in: ["POSTHOG_API_KEY": "  "]) == nil)
        #expect(Analytics.configuredKey(in: ["POSTHOG_API_KEY": "$(POSTHOG_API_KEY)"]) == nil)
        #expect(Analytics.configuredKey(in: ["POSTHOG_API_KEY": " phc_test "]) == "phc_test")
    }
}
