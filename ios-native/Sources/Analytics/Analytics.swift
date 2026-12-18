import Foundation
import PostHog

/// Anonymous product analytics through PostHog.
///
/// Does nothing unless a project key is configured (see Config/PostHog.xcconfig).
/// Never pass task titles, names, amounts or other user-entered text as properties:
/// only counts and fixed labels.
@MainActor
enum Analytics {
    enum Event: String {
        case onboardingStarted = "onboarding_started"
        case onboardingCompleted = "onboarding_completed"
        case taskCreated = "task_created"
        case comparisonMade = "comparison_made"
        case dailyCalibrationCompleted = "daily_calibration_completed"
        case forYouViewed = "for_you_viewed"
        case focusStarted = "focus_started"
        case taskCompleted = "task_completed"
    }

    private static let optOutKey = "analyticsOptOut"
    private static var isActive = false

    /// The project key from Info.plist, or nil when none was set at build time.
    nonisolated static func configuredKey(in info: [String: Any]?) -> String? {
        let key = (info?["POSTHOG_API_KEY"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return key.isEmpty || key.hasPrefix("$(") ? nil : key
    }

    static func start(
        info: [String: Any]? = Bundle.main.infoDictionary,
        arguments: [String] = ProcessInfo.processInfo.arguments,
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) {
        // Stay silent with no key and under unit or UI tests.
        guard !isActive,
              let key = configuredKey(in: info),
              environment["XCTestConfigurationFilePath"] == nil,
              !arguments.contains(where: { $0.hasPrefix("-UITEST") }) else { return }

        let config = PostHogConfig(projectToken: key, host: info?["POSTHOG_HOST"] as? String ?? "")
        config.captureApplicationLifecycleEvents = true
        // UIKit screen capture only reports hosting controllers in SwiftUI; screen(_:) is sent by hand.
        config.captureScreenViews = false
        config.captureElementInteractions = true
        // Buttons and rows often show the user's own task titles, so never read element text.
        // captureSwiftUIElementInteractions stays off for the same reason: it resolves taps by label.
        config.captureAutocaptureElementText = false
        config.sessionReplay = false
        // No accounts exist, so events stay anonymous and no person profile is created.
        config.personProfiles = .never
        config.disableGeoIp = true
        config.optOut = isOptedOut
        PostHogSDK.shared.setup(config)
        isActive = true
    }

    static func capture(_ event: Event, _ properties: [String: Any]? = nil) {
        guard isActive else { return }
        PostHogSDK.shared.capture(event.rawValue, properties: properties)
    }

    static func screen(_ name: String) {
        guard isActive else { return }
        PostHogSDK.shared.screen(name)
    }

    /// Drops the anonymous ID, used when the user deletes all local data.
    static func reset() {
        guard isActive else { return }
        PostHogSDK.shared.reset()
    }

    static var isOptedOut: Bool {
        get { UserDefaults.standard.bool(forKey: optOutKey) }
        set {
            UserDefaults.standard.set(newValue, forKey: optOutKey)
            guard isActive else { return }
            if newValue { PostHogSDK.shared.optOut() } else { PostHogSDK.shared.optIn() }
        }
    }
}
