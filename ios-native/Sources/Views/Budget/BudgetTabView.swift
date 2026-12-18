import SwiftUI

struct BudgetTabView: View {
    @Environment(WouldYouIQStore.self) private var store

    enum SubTab: String, CaseIterable, Identifiable {
        case overview = "Overview"
        case insights = "Insights"
        var id: String { rawValue }
    }

    @State private var subTab: SubTab = .overview
    @State private var showingNewExpense: Bool = false
    @State private var editingExpense: BudgetItem?
    @State private var showingIncomeAlert: Bool = false
    @State private var incomeInput: String = ""

    var body: some View {
        ZStack {
            AppTheme.bg.ignoresSafeArea()

            VStack(spacing: 12) {
                topHeader
                subTabBar

                if subTab == .overview {
                    overviewContent
                } else {
                    insightsContent
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
        }
        .sheet(isPresented: $showingNewExpense) {
            ExpenseEditorSheet(existingItem: nil)
        }
        .sheet(item: $editingExpense) { item in
            ExpenseEditorSheet(existingItem: item)
        }
        .alert("Monthly Income", isPresented: $showingIncomeAlert) {
            TextField("Amount", text: $incomeInput)
                .keyboardType(.numberPad)
            Button("Save") {
                if let val = Double(incomeInput.replacingOccurrences(of: ",", with: "")) {
                    store.updateMonthlyIncome(val)
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Enter your monthly after-tax income.")
        }
    }

    private var topHeader: some View {
        HStack {
            Text("Budget")
                .font(.largeTitle.weight(.heavy))
                .foregroundStyle(AppTheme.textPrimary)

            Spacer()

            Button {
                showingNewExpense = true
            } label: {
                Image(systemName: "plus")
                    .font(.subheadline.weight(.bold))
                    .frame(width: 34, height: 34)
                    .background(AppTheme.violet, in: Circle())
                    .foregroundStyle(.white)
            }
            .accessibilityLabel("Add expense")
            .accessibilityIdentifier("budget_add_expense")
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
            }
        }
        .padding(4)
        .cardSurface(background: AppTheme.s1, cornerRadius: 14)
    }

    private var overviewContent: some View {
        let income = store.snapshot.user.monthlyIncome
        let items = store.snapshot.budgetItems
        let totals = EloEngine.budgetTotals(income: income, items: items)
        let alignment = EloEngine.alignmentScore(items: items)
        let flaggedIds = Set(EloEngine.flaggedFlexibleItems(income: income, items: items).map(\.id))

        let essentialItems = items.filter { $0.category == .essential || $0.isEssential }
        let flexibleItems = items.filter { $0.category == .flexible && !$0.isEssential }

        return ScrollView {
            VStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("MONTHLY BUDGET")
                                .font(.caption2.weight(.bold))
                                .tracking(0.8)
                                .foregroundStyle(AppTheme.textMuted)
                            Text("Spending breakdown")
                                .font(.title2.weight(.heavy))
                                .foregroundStyle(AppTheme.textPrimary)
                        }
                        Spacer()
                        Text("\(totals.spentPercent)% SPENT")
                            .font(.caption2.weight(.heavy))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(AppTheme.s2, in: Capsule())
                            .foregroundStyle(totals.overspend > 0 ? AppTheme.coral : AppTheme.violetSoft)
                    }

                    donutChart(totals: totals)
                        .frame(height: 184)
                        .frame(maxWidth: .infinity)

                    HStack(spacing: 12) {
                        legendItem(title: "Essentials", amount: totals.essentials, color: AppTheme.violetSoft)
                        legendItem(title: "Flexible", amount: totals.flexible, color: AppTheme.amber)
                        legendItem(title: "Saved", amount: totals.leftover, color: AppTheme.emerald)
                    }
                }
                .padding(18)
                .cardSurface(background: AppTheme.s1, cornerRadius: 20)

                HStack(spacing: 10) {
                    Button {
                        incomeInput = "\(Int(income.rounded()))"
                        showingIncomeAlert = true
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text("MONTHLY INCOME")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(AppTheme.textMuted)
                                Spacer()
                                Image(systemName: "pencil")
                                    .font(.caption2)
                                    .foregroundStyle(AppTheme.violetSoft)
                            }
                            Text(currency(income))
                                .font(.title3.weight(.heavy))
                                .foregroundStyle(AppTheme.textPrimary)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .cardSurface(background: AppTheme.s1, cornerRadius: 16)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text(totals.overspend > 0 ? "OVER BUDGET" : "LEFTOVER / SAVE")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(AppTheme.textMuted)
                        Text(currency(totals.overspend > 0 ? totals.overspend : totals.leftover))
                            .font(.title3.weight(.heavy))
                            .foregroundStyle(totals.overspend > 0 ? AppTheme.coral : AppTheme.emerald)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .cardSurface(
                        background: totals.overspend > 0 ? Color(hex: "#211218") : Color(hex: "#0D1E19"),
                        borderColor: (totals.overspend > 0 ? AppTheme.coral : AppTheme.emerald).opacity(0.4),
                        cornerRadius: 16
                    )
                }

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Priority Alignment")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text("\(alignment)% aligned with your ranked values")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    Spacer()
                    Button {
                        store.openArena(mode: .budget)
                    } label: {
                        Text("Rank Budget")
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(AppTheme.violet, in: Capsule())
                            .foregroundStyle(.white)
                    }
                    .accessibilityIdentifier("budget_rank_btn")
                }
                .padding(14)
                .cardSurface(background: AppTheme.s1, cornerRadius: 16)

                expenseSection(title: "🏠 Essentials", items: essentialItems, flaggedIds: flaggedIds, income: income)
                expenseSection(title: "🎯 Flexible", items: flexibleItems, flaggedIds: flaggedIds, income: income)
            }
            .padding(.bottom, 16)
        }
    }

    private func donutChart(totals: BudgetTotals) -> some View {
        let total = max(1.0, totals.essentials + totals.flexible + totals.leftover)
        let essAngle = (totals.essentials / total) * 360.0
        let flexAngle = (totals.flexible / total) * 360.0
        let savedAngle = (totals.leftover / total) * 360.0

        return ZStack {
            Canvas { context, size in
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                let radius = min(size.width, size.height) / 2 - 14
                let lineWidth: CGFloat = 20

                var startDeg = -90.0
                let slices: [(Double, Color)] = [
                    (essAngle, AppTheme.violetSoft),
                    (flexAngle, AppTheme.amber),
                    (savedAngle, AppTheme.emerald),
                ]

                for (angle, color) in slices where angle > 0.5 {
                    var path = Path()
                    path.addArc(
                        center: center,
                        radius: radius,
                        startAngle: .degrees(startDeg),
                        endAngle: .degrees(startDeg + angle),
                        clockwise: false
                    )
                    context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: lineWidth, lineCap: .butt))
                    startDeg += angle
                }
            }

            VStack(spacing: 2) {
                Text("\(totals.spentPercent)%")
                    .font(.title2.weight(.heavy))
                    .foregroundStyle(AppTheme.textPrimary)
                Text("SPENT")
                    .font(.caption2.weight(.bold))
                    .tracking(0.8)
                    .foregroundStyle(AppTheme.textMuted)
            }
        }
    }

    private func legendItem(title: String, amount: Double, color: Color) -> some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 8, height: 8)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textMuted)
                Text(currency(amount))
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func expenseSection(
        title: String,
        items: [BudgetItem],
        flaggedIds: Set<String>,
        income: Double
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(AppTheme.textPrimary)
                .padding(.top, 4)

            if items.isEmpty {
                Text("No items yet.")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textMuted)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .cardSurface(background: AppTheme.s1, cornerRadius: 14)
            } else {
                ForEach(items) { item in
                    let isFlagged = flaggedIds.contains(item.id)
                    let pct = income > 0 ? Int(((item.monthlyAmount / income) * 100.0).rounded()) : 0
                    HStack(spacing: 12) {
                        Text(item.emoji)
                            .font(.title3)
                            .frame(width: 36, height: 36)
                            .background(AppTheme.s2, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.name)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(AppTheme.textPrimary)
                            if item.isEssential {
                                Text("⭐ Essential · excluded from ranking")
                                    .font(.caption2)
                                    .foregroundStyle(AppTheme.gold)
                            } else if isFlagged {
                                Text("⚠️ \(pct)% of income · ELO \(item.elo)")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(AppTheme.coral)
                            } else {
                                Text("ELO \(item.elo)")
                                    .font(.caption2)
                                    .foregroundStyle(AppTheme.textMuted)
                            }
                        }

                        Spacer()

                        Text(currency(item.monthlyAmount))
                            .font(.subheadline.weight(.heavy))
                            .foregroundStyle(AppTheme.textPrimary)

                        Button {
                            HapticEngine.selection(enabled: store.snapshot.hapticsEnabled)
                            store.toggleBudgetItemEssential(id: item.id)
                        } label: {
                            Image(systemName: item.isEssential ? "star.fill" : "star")
                                .font(.subheadline)
                                .foregroundStyle(item.isEssential ? AppTheme.gold : AppTheme.textMuted)
                        }
                    }
                    .padding(12)
                    .cardSurface(
                        background: AppTheme.s1,
                        borderColor: isFlagged ? AppTheme.coral.opacity(0.6) : AppTheme.border,
                        cornerRadius: 14
                    )
                    .contentShape(Rectangle())
                    .onTapGesture {
                        editingExpense = item
                    }
                    .contextMenu {
                        Button {
                            editingExpense = item
                        } label: {
                            Label("Edit", systemImage: "pencil")
                        }
                        Button(role: .destructive) {
                            store.deleteBudgetItem(id: item.id)
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                }
            }
        }
    }

    private var insightsContent: some View {
        let insights = InsightsEngine.buildBudgetInsights(
            income: store.snapshot.user.monthlyIncome,
            items: store.snapshot.budgetItems
        )
        return ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if insights.isEmpty {
                    Text("Your flexible spending is well-aligned with your priorities.")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textSecondary)
                        .padding(18)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .cardSurface(background: AppTheme.s1, cornerRadius: 16)
                } else {
                    ForEach(insights) { insight in
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text(insight.badge)
                                    .font(.caption2.weight(.heavy))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(AppTheme.amber.opacity(0.2), in: Capsule())
                                    .foregroundStyle(AppTheme.amber)
                                Spacer()
                                Text(insight.emoji)
                                    .font(.title3)
                            }
                            Text(insight.title)
                                .font(.headline)
                                .foregroundStyle(AppTheme.textPrimary)
                            Text(insight.subtitle)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(AppTheme.coral)
                            Text(insight.detail)
                                .font(.caption)
                                .foregroundStyle(AppTheme.textSecondary)
                            Button {
                                HapticEngine.impact(.light, enabled: store.snapshot.hapticsEnabled)
                                if insight.action == .boostSavings {
                                    subTab = .overview
                                } else {
                                    store.applyBudgetInsight(insight)
                                }
                            } label: {
                                Text(insight.ctaLabel)
                                    .font(.caption.weight(.bold))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(AppTheme.violet, in: Capsule())
                                    .foregroundStyle(.white)
                            }
                        }
                        .padding(14)
                        .cardSurface(background: AppTheme.s1, cornerRadius: 16)
                    }
                }
            }
            .padding(.bottom, 16)
        }
    }

    private func currency(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: value)) ?? "$\(Int(value))"
    }
}
