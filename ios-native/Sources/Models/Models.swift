import Foundation

enum Deadline: String, Codable, Sendable, CaseIterable, Identifiable {
    case none
    case today
    case thisWeek

    var id: String { rawValue }

    var label: String {
        switch self {
        case .none: "No date"
        case .today: "Due today"
        case .thisWeek: "This week"
        }
    }

    var shortLabel: String? {
        switch self {
        case .none: nil
        case .today: "Today"
        case .thisWeek: "This week"
        }
    }

    var urgencyWeight: Int {
        switch self {
        case .today: 3
        case .thisWeek: 2
        case .none: 0
        }
    }
}

enum BudgetCategory: String, Codable, Sendable, CaseIterable, Identifiable {
    case essential
    case flexible

    var id: String { rawValue }

    var label: String {
        switch self {
        case .essential: "Essential"
        case .flexible: "Flexible"
        }
    }
}

enum TaskFilter: String, Sendable, CaseIterable, Identifiable {
    case all
    case essential
    case dueSoon
    case done

    var id: String { rawValue }

    var label: String {
        switch self {
        case .all: "All"
        case .essential: "Essential"
        case .dueSoon: "Due Soon"
        case .done: "Done"
        }
    }
}

enum TaskSortMode: String, Codable, Sendable, CaseIterable, Identifiable {
    case importance
    case dueDate
    case manual

    var id: String { rawValue }

    var label: String {
        switch self {
        case .importance: "By importance"
        case .dueDate: "By due date"
        case .manual: "Custom order"
        }
    }
}

enum ArenaMode: String, Codable, Sendable, CaseIterable, Identifiable {
    case tasks
    case projects
    case budget

    var id: String { rawValue }

    var label: String {
        switch self {
        case .tasks: "Tasks"
        case .projects: "Projects"
        case .budget: "Budget"
        }
    }

    var systemImage: String {
        switch self {
        case .tasks: "checklist"
        case .projects: "folder.fill"
        case .budget: "dollarsign.circle.fill"
        }
    }
}

enum MainTab: String, Sendable, CaseIterable, Identifiable {
    case tasks
    case arena
    case forYou
    case budget
    case settings

    var id: String { rawValue }
}

struct TaskSubtask: Identifiable, Codable, Sendable, Equatable {
    var id: String
    var emoji: String
    var title: String
    var why: String
    var isDone: Bool
    var order: Int

    init(
        id: String = UUID().uuidString,
        emoji: String = "📌",
        title: String,
        why: String = "",
        isDone: Bool = false,
        order: Int = 0
    ) {
        self.id = id
        self.emoji = emoji
        self.title = title
        self.why = why
        self.isDone = isDone
        self.order = order
    }
}

struct PriorityTask: Identifiable, Codable, Sendable, Equatable {
    var id: String
    var emoji: String
    var title: String
    var detail: String
    var timeEstimateMinutes: Int
    var elo: Int
    var isEssential: Bool
    var deadline: Deadline
    var isDone: Bool
    var projectId: String
    var subtasks: [TaskSubtask]
    var comparisonsCount: Int
    var createdAt: Date
    var order: Int

    init(
        id: String = UUID().uuidString,
        emoji: String = "⚡",
        title: String,
        detail: String = "",
        timeEstimateMinutes: Int = 25,
        elo: Int = 1200,
        isEssential: Bool = false,
        deadline: Deadline = .none,
        isDone: Bool = false,
        projectId: String = "personal",
        subtasks: [TaskSubtask] = [],
        comparisonsCount: Int = 0,
        createdAt: Date = .now,
        order: Int = 0
    ) {
        self.id = id
        self.emoji = emoji
        self.title = title
        self.detail = detail
        self.timeEstimateMinutes = max(5, timeEstimateMinutes)
        self.elo = elo
        self.isEssential = isEssential
        self.deadline = deadline
        self.isDone = isDone
        self.projectId = projectId
        self.subtasks = subtasks
        self.comparisonsCount = comparisonsCount
        self.createdAt = createdAt
        self.order = order
    }

    var completedSubtasksCount: Int {
        subtasks.filter(\.isDone).count
    }

    var completionRatio: Double {
        if isDone { return 1.0 }
        guard !subtasks.isEmpty else { return 0.0 }
        return Double(completedSubtasksCount) / Double(subtasks.count)
    }

    var formattedDuration: String {
        if timeEstimateMinutes >= 60 {
            let hours = timeEstimateMinutes / 60
            let mins = timeEstimateMinutes % 60
            return mins == 0 ? "\(hours) hr" : "\(hours)h \(mins)m"
        }
        return "\(timeEstimateMinutes) min"
    }
}

struct TaskProject: Identifiable, Codable, Sendable, Equatable {
    var id: String
    var code: String
    var name: String
    var colorHex: String
    var elo: Int
    var comparisonsCount: Int
    var order: Int
    var createdAt: Date

    init(
        id: String = UUID().uuidString,
        code: String,
        name: String,
        colorHex: String = "#F59E0B",
        elo: Int = 1200,
        comparisonsCount: Int = 0,
        order: Int = 0,
        createdAt: Date = .now
    ) {
        self.id = id
        self.code = code
        self.name = name
        self.colorHex = colorHex
        self.elo = elo
        self.comparisonsCount = comparisonsCount
        self.order = order
        self.createdAt = createdAt
    }
}

struct BudgetItem: Identifiable, Codable, Sendable, Equatable {
    var id: String
    var emoji: String
    var name: String
    var monthlyAmount: Double
    var category: BudgetCategory
    var isEssential: Bool
    var elo: Int
    var comparisonsCount: Int
    var createdAt: Date

    init(
        id: String = UUID().uuidString,
        emoji: String = "💳",
        name: String,
        monthlyAmount: Double,
        category: BudgetCategory = .flexible,
        isEssential: Bool = false,
        elo: Int = 1200,
        comparisonsCount: Int = 0,
        createdAt: Date = .now
    ) {
        self.id = id
        self.emoji = emoji
        self.name = name
        self.monthlyAmount = max(0, monthlyAmount)
        self.category = category
        self.isEssential = isEssential
        self.elo = elo
        self.comparisonsCount = comparisonsCount
        self.createdAt = createdAt
    }
}

struct UserProfile: Codable, Sendable, Equatable {
    var name: String
    var xp: Int
    var streak: Int
    var comparisonsTotal: Int
    var tasksCompleted: Int
    var lastCalibrationDay: String?
    var monthlyIncome: Double

    init(
        name: String = "Friend",
        xp: Int = 0,
        streak: Int = 0,
        comparisonsTotal: Int = 0,
        tasksCompleted: Int = 0,
        lastCalibrationDay: String? = nil,
        monthlyIncome: Double = 4500
    ) {
        self.name = name
        self.xp = max(0, xp)
        self.streak = max(0, streak)
        self.comparisonsTotal = max(0, comparisonsTotal)
        self.tasksCompleted = max(0, tasksCompleted)
        self.lastCalibrationDay = lastCalibrationDay
        self.monthlyIncome = max(0, monthlyIncome)
    }
}

struct OnboardingOption: Identifiable, Sendable, Equatable {
    let id: String
    let emoji: String
    let title: String
    let minutes: Int
}

struct AppSnapshot: Codable, Sendable, Equatable {
    var schemaVersion: Int
    var onboardingCompleted: Bool
    var user: UserProfile
    var tasks: [PriorityTask]
    var projects: [TaskProject]
    var budgetItems: [BudgetItem]
    var sortMode: TaskSortMode
    var hapticsEnabled: Bool

    static let currentSchemaVersion = 1

    init(
        schemaVersion: Int = AppSnapshot.currentSchemaVersion,
        onboardingCompleted: Bool = false,
        user: UserProfile = UserProfile(),
        tasks: [PriorityTask] = [],
        projects: [TaskProject] = SampleData.defaultProjects,
        budgetItems: [BudgetItem] = [],
        sortMode: TaskSortMode = .importance,
        hapticsEnabled: Bool = true
    ) {
        self.schemaVersion = schemaVersion
        self.onboardingCompleted = onboardingCompleted
        self.user = user
        self.tasks = tasks
        self.projects = projects
        self.budgetItems = budgetItems
        self.sortMode = sortMode
        self.hapticsEnabled = hapticsEnabled
    }
}

enum PriorityInsightAction: Sendable, Equatable {
    case addDeadline(taskId: String)
    case markEssential(taskId: String)
    case none
}

struct PriorityInsight: Identifiable, Sendable, Equatable {
    let id: String
    let emoji: String
    let badge: String
    let title: String
    let subtitle: String
    let detail: String
    let ctaLabel: String
    let action: PriorityInsightAction
}

enum BudgetInsightAction: Sendable, Equatable {
    case trimSpending(itemId: String)
    case boostSavings
    case none
}

struct BudgetInsight: Identifiable, Sendable, Equatable {
    let id: String
    let emoji: String
    let badge: String
    let title: String
    let subtitle: String
    let detail: String
    let ctaLabel: String
    let action: BudgetInsightAction
}

struct ArenaCardItem: Identifiable, Sendable, Equatable {
    let id: String
    let emoji: String
    let title: String
    let subtitle: String
    let elo: Int
    let badgeColorHex: String?
}

struct ArenaPair: Sendable, Equatable {
    let challenger: ArenaCardItem
    let defender: ArenaCardItem
}

enum ArenaDecision: Sendable {
    case challengerWins
    case defenderWins
    case skip
    case markEssential
}
