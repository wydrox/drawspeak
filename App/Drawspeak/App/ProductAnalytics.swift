import DrawspeakCore
import Foundation

@MainActor
final class ProductAnalytics {
    static let shared = ProductAnalytics()
    static let consentKey = "drawspeak.analyticsConsent"
    private static let identifierKey = "drawspeak.analyticsRandomID"
    private static let firstKey = "drawspeak.analyticsFirstMilestone"
    // Remains false until privacy policy / App Store disclosures and native build are reviewed.
    private static let privacyReviewed = false
    private let defaults = UserDefaults.standard
    private let session: URLSession
    private var tasks: [UUID: URLSessionDataTask] = [:]
    private var token: String { Bundle.main.object(forInfoDictionaryKey: "DSPostHogProjectToken") as? String ?? "" }
    private var environment: String { Bundle.main.object(forInfoDictionaryKey: "DSPostHogEnvironment") as? String ?? "" }

    var configured: Bool {
        Self.privacyReviewed && ProductAnalyticsPayload.request(
            event: .feedbackPackageSent, identifier: UUID(),
            token: token, environment: environment
        ) != nil
    }

    private init() {
        let config = URLSessionConfiguration.ephemeral
        config.httpShouldSetCookies = false
        config.httpCookieStorage = nil
        config.urlCache = nil
        config.urlCredentialStorage = nil
        session = URLSession(configuration: config)
    }

    func consentChanged(_ enabled: Bool) {
        guard !enabled else { return }
        tasks.values.forEach { $0.cancel() }
        tasks.removeAll()
        defaults.removeObject(forKey: Self.identifierKey)
        defaults.removeObject(forKey: Self.firstKey)
    }

    func acknowledged(firstReview: Bool) {
        #if DEBUG
        // Demo and simulator hooks must never write product metrics.
        return
        #else
        guard configured, defaults.bool(forKey: Self.consentKey) else { return }
        let identifier = defaults.string(forKey: Self.identifierKey).flatMap(UUID.init(uuidString:)) ?? UUID()
        defaults.set(identifier.uuidString, forKey: Self.identifierKey)
        if firstReview, !defaults.bool(forKey: Self.firstKey) {
            defaults.set(true, forKey: Self.firstKey)
            capture(.firstReviewCompleted, identifier: identifier)
        }
        capture(.feedbackPackageSent, identifier: identifier)
        #endif
    }

    private func capture(_ event: ProductAnalyticsEvent, identifier: UUID) {
        guard configured, defaults.bool(forKey: Self.consentKey),
              let request = ProductAnalyticsPayload.request(event: event, identifier: identifier,
                                                            token: token, environment: environment) else { return }
        let taskID = UUID()
        let task = session.dataTask(with: request) { [weak self] _, _, _ in
            Task { @MainActor in self?.tasks[taskID] = nil }
        }
        tasks[taskID] = task
        task.resume()
    }
}
