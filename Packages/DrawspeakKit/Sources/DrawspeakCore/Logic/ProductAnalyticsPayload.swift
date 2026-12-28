import Foundation

/// Deliberately closed payload schema: a caller cannot attach any review properties.
public enum ProductAnalyticsEvent: String, Sendable {
    case firstReviewCompleted = "first_review_completed"
    case feedbackPackageSent = "feedback_package_sent"
}

public struct ProductAnalyticsPayload {
    public static let endpoint = URL(string: "https://eu.i.posthog.com/capture/")!

    public static func request(event: ProductAnalyticsEvent, identifier: UUID,
                               token: String, environment: String) -> URLRequest? {
        guard token.hasPrefix("phc_"), token.count > 4,
              !token.contains("$"), ["preview", "production"].contains(environment) else { return nil }
        let body: [String: Any] = [
            "api_key": token,
            "event": event.rawValue,
            "properties": [
                "distinct_id": identifier.uuidString,
                "$process_person_profile": false,
                "$geoip_disable": true,
                "environment": environment,
            ],
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: body) else { return nil }
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = data
        request.timeoutInterval = 10
        return request
    }
}
