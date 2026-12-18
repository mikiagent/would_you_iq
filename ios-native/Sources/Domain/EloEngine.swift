import Foundation

struct LevelInfo: Sendable, Equatable {
    let level: Int
    let currentXP: Int
    let neededXP: Int
    let progress: Double
}

struct BudgetTotals: Sendable, Equatable {
    let essentials: Double
    let flexible: Double
    let totalSpent: Double
    let leftover: Double
    let overspend: Double
    let spentPercent: Int
}

enum EloEngine {
    static let comparisonXP = 20
    static let essentialXP = 30
    static let dailyCompletionXP = 75
    static let taskDoneXP = 30
    static let dailyTargetRounds = 3

    static func updateElo(winner: Int, loser: Int, kFactor: Double = 32.0) -> (winner: Int, loser: Int) {
        let expectedWinner = 1.0 / (1.0 + pow(10.0, Double(loser - winner) / 400.0))
        let delta = Int((kFactor * (1.0 - expectedWinner)).rounded())
        let newWinner = winner + max(1, delta)
        let newLoser = max(800, loser - max(1, delta))
        return (newWinner, newLoser)
    }

    static func levelInfo(xp: Int) -> LevelInfo {
        let base = 1000.0
        let ratio = 1.2
        var level = 1
        var spent = 0
        var needed = Int(base.rounded())

        while xp >= spent + needed {
            spent += needed
            level += 1
            needed = Int((base * pow(ratio, Double(max(0, level - 1)))).rounded())
        }

        let current = max(0, xp - spent)
        let progress = needed > 0 ? min(1.0, Double(current) / Double(needed)) : 1.0
        return LevelInfo(level: level, currentXP: current, neededXP: needed, progress: progress)
    }

    static func dayKey(for date: Date = .now) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withFullDate]
        return formatter.string(from: date)
    }

    static func forYouQueue(tasks: [PriorityTask]) -> [PriorityTask] {
        tasks
            .filter { !$0.isDone }
            .sorted { lhs, rhs in
                if lhs.isEssential != rhs.isEssential {
                    return lhs.isEssential && !rhs.isEssential
                }
                if lhs.deadline.urgencyWeight != rhs.deadline.urgencyWeight {
                    return lhs.deadline.urgencyWeight > rhs.deadline.urgencyWeight
                }
                if lhs.elo != rhs.elo {
                    return lhs.elo > rhs.elo
                }
                return lhs.order < rhs.order
            }
    }

    static func sortedTasks(_ tasks: [PriorityTask], sortMode: TaskSortMode) -> [PriorityTask] {
        tasks.sorted { lhs, rhs in
            if lhs.isDone != rhs.isDone {
                return !lhs.isDone && rhs.isDone
            }
            switch sortMode {
            case .importance:
                if lhs.isEssential != rhs.isEssential {
                    return lhs.isEssential && !rhs.isEssential
                }
                if lhs.elo != rhs.elo {
                    return lhs.elo > rhs.elo
                }
                return lhs.order < rhs.order
            case .dueDate:
                if lhs.deadline.urgencyWeight != rhs.deadline.urgencyWeight {
                    return lhs.deadline.urgencyWeight > rhs.deadline.urgencyWeight
                }
                if lhs.isEssential != rhs.isEssential {
                    return lhs.isEssential && !rhs.isEssential
                }
                return lhs.elo > rhs.elo
            case .manual:
                return lhs.order < rhs.order
            }
        }
    }

    static func filteredTasks(
        _ tasks: [PriorityTask],
        filter: TaskFilter,
        sortMode: TaskSortMode
    ) -> [PriorityTask] {
        let filtered: [PriorityTask]
        switch filter {
        case .all:
            filtered = tasks.filter { !$0.isDone }
        case .essential:
            filtered = tasks.filter { $0.isEssential && !$0.isDone }
        case .dueSoon:
            filtered = tasks.filter { $0.deadline != .none && !$0.isDone }
        case .done:
            filtered = tasks.filter(\.isDone)
        }
        return sortedTasks(filtered, sortMode: sortMode)
    }

    static func arenaPool(
        mode: ArenaMode,
        tasks: [PriorityTask],
        projects: [TaskProject],
        budgetItems: [BudgetItem]
    ) -> [ArenaCardItem] {
        switch mode {
        case .tasks:
            return tasks
                .filter { !$0.isDone && !$0.isEssential }
                .sorted {
                    if $0.comparisonsCount != $1.comparisonsCount {
                        return $0.comparisonsCount < $1.comparisonsCount
                    }
                    return $0.elo > $1.elo
                }
                .map {
                    ArenaCardItem(
                        id: $0.id,
                        emoji: $0.emoji,
                        title: $0.title,
                        subtitle: $0.formattedDuration,
                        elo: $0.elo,
                        badgeColorHex: nil
                    )
                }
        case .projects:
            return projects
                .sorted {
                    if $0.comparisonsCount != $1.comparisonsCount {
                        return $0.comparisonsCount < $1.comparisonsCount
                    }
                    return $0.elo > $1.elo
                }
                .map {
                    ArenaCardItem(
                        id: $0.id,
                        emoji: "📁",
                        title: $0.name,
                        subtitle: $0.code,
                        elo: $0.elo,
                        badgeColorHex: $0.colorHex
                    )
                }
        case .budget:
            return budgetItems
                .filter { !$0.isEssential }
                .sorted {
                    if $0.comparisonsCount != $1.comparisonsCount {
                        return $0.comparisonsCount < $1.comparisonsCount
                    }
                    return $0.elo > $1.elo
                }
                .map {
                    ArenaCardItem(
                        id: $0.id,
                        emoji: $0.emoji,
                        title: $0.name,
                        subtitle: "$\(Int($0.monthlyAmount.rounded()))/mo",
                        elo: $0.elo,
                        badgeColorHex: nil
                    )
                }
        }
    }

    static func ensureArenaPair(
        pool: [ArenaCardItem],
        preferredDefenderId: String?,
        rotationIndex: Int
    ) -> ArenaPair? {
        guard pool.count >= 2 else { return nil }

        let byElo = pool.sorted { $0.elo > $1.elo }
        let defender = byElo.first(where: { $0.id == preferredDefenderId }) ?? byElo[0]
        let challengers = pool.filter { $0.id != defender.id }
        guard !challengers.isEmpty else { return nil }

        let idx = abs(rotationIndex) % challengers.count
        let challenger = challengers[idx]
        return ArenaPair(challenger: challenger, defender: defender)
    }

    static func budgetTotals(income: Double, items: [BudgetItem]) -> BudgetTotals {
        let essentials = items
            .filter { $0.category == .essential || $0.isEssential }
            .reduce(0.0) { $0 + $1.monthlyAmount }
        let flexible = items
            .filter { $0.category == .flexible && !$0.isEssential }
            .reduce(0.0) { $0 + $1.monthlyAmount }
        let totalSpent = essentials + flexible
        let leftover = max(0, income - totalSpent)
        let overspend = max(0, totalSpent - income)
        let spentPercent = income > 0 ? Int(((totalSpent / income) * 100.0).rounded()) : 0

        return BudgetTotals(
            essentials: essentials,
            flexible: flexible,
            totalSpent: totalSpent,
            leftover: leftover,
            overspend: overspend,
            spentPercent: spentPercent
        )
    }

    static func flaggedFlexibleItems(income: Double, items: [BudgetItem]) -> [BudgetItem] {
        guard income > 0 else { return [] }
        return items.filter { item in
            !item.isEssential && item.category == .flexible && (item.monthlyAmount / income) > 0.05
        }
    }

    static func alignmentScore(items: [BudgetItem]) -> Int {
        let flexible = items.filter { !$0.isEssential && $0.category == .flexible }
        guard flexible.count >= 2 else { return 100 }

        let spendRank = flexible.sorted {
            if $0.monthlyAmount != $1.monthlyAmount { return $0.monthlyAmount > $1.monthlyAmount }
            return $0.id < $1.id
        }
        let valueRank = flexible.sorted {
            if $0.elo != $1.elo { return $0.elo > $1.elo }
            return $0.id < $1.id
        }

        let maxDelta = max(1, flexible.count - 1)
        let totalDistance = flexible.reduce(0) { sum, item in
            let sIdx = spendRank.firstIndex(where: { $0.id == item.id }) ?? 0
            let vIdx = valueRank.firstIndex(where: { $0.id == item.id }) ?? 0
            return sum + abs(sIdx - vIdx)
        }

        let normalized = Double(totalDistance) / Double(flexible.count * maxDelta)
        return max(0, min(100, Int(((1.0 - normalized) * 100.0).rounded())))
    }
}
