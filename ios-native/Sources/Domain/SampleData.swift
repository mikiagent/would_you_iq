import Foundation

enum SampleData {
    static let emojiPalette: [String] = [
        "🏋️", "📚", "💡", "📖", "🧘", "✉️", "💰", "🎸",
        "🌿", "🍳", "💤", "🚀", "🎯", "🧠", "⚡", "🏠",
        "🚗", "☕", "🎬", "🛒"
    ]

    static let onboardingOptions: [OnboardingOption] = [
        OnboardingOption(id: "exercise", emoji: "🏋️", title: "Workout", minutes: 30),
        OnboardingOption(id: "study", emoji: "📚", title: "Study for Exam", minutes: 45),
        OnboardingOption(id: "startup", emoji: "💡", title: "Work on Startup", minutes: 60),
        OnboardingOption(id: "read", emoji: "📖", title: "Read", minutes: 20),
        OnboardingOption(id: "meditate", emoji: "🧘", title: "Meditate", minutes: 10),
        OnboardingOption(id: "inbox", emoji: "✉️", title: "Clear Inbox", minutes: 15),
        OnboardingOption(id: "finance", emoji: "💰", title: "Review Finances", minutes: 20),
        OnboardingOption(id: "creative", emoji: "🎸", title: "Creative Practice", minutes: 25),
        OnboardingOption(id: "outside", emoji: "🌿", title: "Walk Outside", minutes: 20),
        OnboardingOption(id: "people", emoji: "👨‍👩‍👧", title: "Family / Friends", minutes: 30),
        OnboardingOption(id: "cook", emoji: "🍳", title: "Cook at Home", minutes: 35),
        OnboardingOption(id: "sleep", emoji: "💤", title: "Sleep Early", minutes: 15),
    ]

    static let defaultProjects: [TaskProject] = [
        TaskProject(id: "personal", code: "PERSONAL", name: "Personal", colorHex: "#F59E0B", elo: 1240, comparisonsCount: 3, order: 0),
        TaskProject(id: "study", code: "STUDY", name: "Learning", colorHex: "#8B7BFF", elo: 1215, comparisonsCount: 2, order: 1),
        TaskProject(id: "startup", code: "BUILD", name: "Side Project", colorHex: "#34D399", elo: 1190, comparisonsCount: 2, order: 2),
    ]

    static func defaultSubtasks(forOptionId id: String) -> [TaskSubtask] {
        switch id {
        case "exercise":
            return [
                TaskSubtask(emoji: "👕", title: "Change into gym gear", why: "Reduce friction before starting.", order: 0),
                TaskSubtask(emoji: "🔥", title: "10 min warm-up", why: "Ease into full effort safely.", order: 1),
                TaskSubtask(emoji: "🏋️", title: "Main strength block", why: "Highest-impact part of the session.", order: 2),
                TaskSubtask(emoji: "🧘", title: "Cool down & stretch", why: "Support recovery and consistency.", order: 3),
            ]
        case "study":
            return [
                TaskSubtask(emoji: "📝", title: "Review key notes", why: "Rebuild the big picture first.", order: 0),
                TaskSubtask(emoji: "✍️", title: "Work practice problems", why: "Test active recall under pressure.", order: 1),
                TaskSubtask(emoji: "🧠", title: "Self-quiz weak spots", why: "Lock in retention before stopping.", order: 2),
            ]
        case "inbox":
            return [
                TaskSubtask(emoji: "🗂️", title: "Archive stale threads", why: "Clear noise before replying.", order: 0),
                TaskSubtask(emoji: "📬", title: "Reply to urgent messages", why: "Handle what unblocks others.", order: 1),
                TaskSubtask(emoji: "✂️", title: "Unsubscribe from 3 lists", why: "Prevent tomorrow's clutter.", order: 2),
            ]
        case "startup":
            return [
                TaskSubtask(emoji: "🎯", title: "Pick single shippable outcome", why: "Avoid busywork.", order: 0),
                TaskSubtask(emoji: "🛠️", title: "Build & test core slice", why: "Ship real progress.", order: 1),
            ]
        default:
            return []
        }
    }

    static func buildTasks(from options: [OnboardingOption]) -> [PriorityTask] {
        options.enumerated().map { index, option in
            let projectId: String = switch option.id {
            case "study", "read": "study"
            case "startup", "creative": "startup"
            default: "personal"
            }

            let deadline: Deadline = switch index {
            case 1: .today
            case 2: .thisWeek
            default: .none
            }

            return PriorityTask(
                emoji: option.emoji,
                title: option.title,
                detail: "A focused block for \(option.title.lowercased()) that keeps your highest priorities moving forward.",
                timeEstimateMinutes: option.minutes,
                elo: 1200 - index * 5,
                isEssential: false,
                deadline: deadline,
                isDone: false,
                projectId: projectId,
                subtasks: defaultSubtasks(forOptionId: option.id),
                comparisonsCount: 0,
                order: index
            )
        }
    }

    static func buildTournamentPairs(for tasks: [PriorityTask]) -> [(String, String)] {
        guard tasks.count >= 2 else { return [] }
        var pairs: [(String, String)] = []
        for idx in 0..<tasks.count where pairs.count < 3 {
            let a = tasks[idx].id
            let b = tasks[(idx + 1) % tasks.count].id
            if a != b {
                pairs.append((a, b))
            }
        }
        while pairs.count < 3 {
            pairs.append((tasks[0].id, tasks[tasks.count - 1].id))
        }
        return Array(pairs.prefix(3))
    }

    static func populatedSnapshot() -> AppSnapshot {
        let baseTasks = buildTasks(from: Array(onboardingOptions.prefix(8)))
        let elos = [1395, 1360, 1320, 1275, 1240, 1210, 1185, 1145]
        let tasks = baseTasks.enumerated().map { index, task in
            var copy = task
            copy.elo = elos[index]
            copy.isEssential = (index == 4) // Meditate pinned as essential example
            copy.deadline = (index == 1) ? .today : (index == 2 ? .thisWeek : .none)
            copy.comparisonsCount = max(1, 5 - index / 2)
            return copy
        }

        let budgetItems: [BudgetItem] = [
            BudgetItem(emoji: "🏠", name: "Rent", monthlyAmount: 1500, category: .essential, isEssential: true, elo: 1200, comparisonsCount: 0),
            BudgetItem(emoji: "💡", name: "Utilities", monthlyAmount: 180, category: .essential, isEssential: true, elo: 1200, comparisonsCount: 0),
            BudgetItem(emoji: "🛒", name: "Groceries", monthlyAmount: 450, category: .essential, isEssential: true, elo: 1200, comparisonsCount: 0),
            BudgetItem(emoji: "🚗", name: "Transportation", monthlyAmount: 220, category: .essential, isEssential: false, elo: 1216, comparisonsCount: 2),
            BudgetItem(emoji: "💪", name: "Gym", monthlyAmount: 65, category: .flexible, isEssential: false, elo: 1298, comparisonsCount: 3),
            BudgetItem(emoji: "☕", name: "Coffee & Takeout", monthlyAmount: 260, category: .flexible, isEssential: false, elo: 1135, comparisonsCount: 3),
            BudgetItem(emoji: "🎬", name: "Streaming", monthlyAmount: 32, category: .flexible, isEssential: false, elo: 1154, comparisonsCount: 2),
        ]

        return AppSnapshot(
            onboardingCompleted: true,
            user: UserProfile(
                name: "Alex",
                xp: 420,
                streak: 5,
                comparisonsTotal: 18,
                tasksCompleted: 9,
                lastCalibrationDay: nil,
                monthlyIncome: 4500
            ),
            tasks: tasks,
            projects: defaultProjects,
            budgetItems: budgetItems,
            sortMode: .importance,
            hapticsEnabled: true
        )
    }
}
