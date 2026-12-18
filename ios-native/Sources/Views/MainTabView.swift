import SwiftUI

struct MainTabView: View {
    @Environment(WouldYouIQStore.self) private var store

    var body: some View {
        @Bindable var bindableStore = store

        ZStack(alignment: .top) {
            TabView(selection: $bindableStore.selectedTab) {
                TasksTabView()
                    .tag(MainTab.tasks)
                    .tabItem {
                        Label("Tasks", systemImage: "checklist")
                    }

                WouldYouArenaView()
                    .tag(MainTab.arena)
                    .tabItem {
                        Label("Would You?", systemImage: "bolt.fill")
                    }

                ForYouTabView()
                    .tag(MainTab.forYou)
                    .tabItem {
                        Label("For You", systemImage: "sparkles")
                    }

                BudgetTabView()
                    .tag(MainTab.budget)
                    .tabItem {
                        Label("Budget", systemImage: "chart.pie.fill")
                    }

                SettingsTabView()
                    .tag(MainTab.settings)
                    .tabItem {
                        Label("Settings", systemImage: "gearshape.fill")
                    }
            }
            .tint(AppTheme.violetSoft)
            .preferredColorScheme(.dark)

            if let toast = store.toastMessage {
                Text(toast)
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(AppTheme.s2, in: Capsule())
                    .overlay(Capsule().stroke(AppTheme.violet.opacity(0.6), lineWidth: 1))
                    .foregroundStyle(AppTheme.textPrimary)
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .allowsHitTesting(false)
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.9), value: store.toastMessage)
        .onAppear { trackTab(store.selectedTab) }
        .onChange(of: store.selectedTab) { _, tab in trackTab(tab) }
    }

    private func trackTab(_ tab: MainTab) {
        Analytics.screen(tab.rawValue)
        if tab == .forYou { Analytics.capture(.forYouViewed) }
    }
}
