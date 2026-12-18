import Foundation

enum InsightsEngine {
    static func buildTaskInsights(tasks: [PriorityTask]) -> [PriorityInsight] {
        let ranked = EloEngine.forYouQueue(tasks: tasks)
        var insights: [PriorityInsight] = []

        if let highNoDeadline = ranked.first(where: { !$0.isEssential && $0.deadline == .none }) {
            insights.append(
                PriorityInsight(
                    id: "neglected-\(highNoDeadline.id)",
                    emoji: highNoDeadline.emoji,
                    badge: "NEGLECTED PRIORITY",
                    title: highNoDeadline.title,
                    subtitle: "Top-ranked task with no due date",
                    detail: "You ranked this highly (\(highNoDeadline.elo) ELO) without locking in when it gets done.",
                    ctaLabel: "Set Due Today",
                    action: .addDeadline(taskId: highNoDeadline.id)
                )
            )
        }

        if let urgentNotEssential = ranked.first(where: { $0.deadline == .today && !$0.isEssential }) {
            insights.append(
                PriorityInsight(
                    id: "essential-\(urgentNotEssential.id)",
                    emoji: urgentNotEssential.emoji,
                    badge: "ESSENTIAL CANDIDATE",
                    title: urgentNotEssential.title,
                    subtitle: "Due today and still in the debate pool",
                    detail: "Pinning it as Essential locks it at #1 so you can act instead of re-ranking.",
                    ctaLabel: "Pin Essential",
                    action: .markEssential(taskId: urgentNotEssential.id)
                )
            )
        }

        if let drift = ranked.last, ranked.count >= 4, !drift.isEssential {
            insights.append(
                PriorityInsight(
                    id: "drift-\(drift.id)",
                    emoji: drift.emoji,
                    badge: "FOCUS DRIFT",
                    title: drift.title,
                    subtitle: "Sitting at the bottom (\(drift.elo) ELO)",
                    detail: "Consider committing a deadline or clearing low-priority clutter from your active list.",
                    ctaLabel: "Set Due Today",
                    action: .addDeadline(taskId: drift.id)
                )
            )
        }

        if let top = ranked.first {
            insights.append(
                PriorityInsight(
                    id: "top-signal-\(top.id)",
                    emoji: top.emoji,
                    badge: "TOP SIGNAL",
                    title: "\(top.title) leads your focus",
                    subtitle: "ELO \(top.elo) · \(top.formattedDuration)",
                    detail: "Your choices consistently favor this block. Start it first in the For You tab.",
                    ctaLabel: "Got It",
                    action: .none
                )
            )
        }

        return Array(insights.prefix(4))
    }

    static func buildBudgetInsights(income: Double, items: [BudgetItem]) -> [BudgetInsight] {
        var insights: [BudgetInsight] = []
        let flagged = EloEngine.flaggedFlexibleItems(income: income, items: items)
        let totals = EloEngine.budgetTotals(income: income, items: items)

        if let firstFlag = flagged.first, income > 0 {
            let pct = Int(((firstFlag.monthlyAmount / income) * 100.0).rounded())
            insights.append(
                BudgetInsight(
                    id: "overspend-\(firstFlag.id)",
                    emoji: firstFlag.emoji,
                    badge: "OVERSPEND",
                    title: firstFlag.name,
                    subtitle: "\(pct)% of monthly income",
                    detail: "This flexible expense takes more than 5% of your income without being marked Essential.",
                    ctaLabel: "Trim 15%",
                    action: .trimSpending(itemId: firstFlag.id)
                )
            )
        }

        let flexible = items.filter { !$0.isEssential && $0.category == .flexible }
        if let lowestValue = flexible.min(by: { $0.elo < $1.elo }), lowestValue.id != flagged.first?.id {
            insights.append(
                BudgetInsight(
                    id: "low-value-\(lowestValue.id)",
                    emoji: lowestValue.emoji,
                    badge: "LOW-VALUE SPEND",
                    title: lowestValue.name,
                    subtitle: "ELO \(lowestValue.elo) · $\(Int(lowestValue.monthlyAmount.rounded()))/mo",
                    detail: "You rank this lower than other flexible items. Trim it or mark it Essential if it truly matters.",
                    ctaLabel: "Trim 15%",
                    action: .trimSpending(itemId: lowestValue.id)
                )
            )
        }

        if totals.leftover < 150 {
            insights.append(
                BudgetInsight(
                    id: "savings-gap",
                    emoji: "💚",
                    badge: "SAVINGS CUSHION",
                    title: "Thin monthly surplus",
                    subtitle: "$\(Int(totals.leftover.rounded())) remaining",
                    detail: "Trimming one low-ELO flexible expense creates breathing room for higher priorities.",
                    ctaLabel: "Review Flexible",
                    action: .boostSavings
                )
            )
        }

        return Array(insights.prefix(3))
    }
}
