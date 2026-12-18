import SwiftUI

@main
struct WouldYouIQApp: App {
    @State private var store = WouldYouIQStore()

    init() {
        Analytics.start()
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if store.snapshot.onboardingCompleted {
                    MainTabView()
                } else {
                    OnboardingFlowView()
                }
            }
            .environment(store)
            .preferredColorScheme(.dark)
        }
    }
}
