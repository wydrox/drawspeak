import Foundation
import Testing
@testable import DrawspeakCore

struct ProductAnalyticsTests {
    @Test func fixedSchemaAndNoContent() throws {
        let identifier = UUID()
        let request = try #require(ProductAnalyticsPayload.request(
            event: .feedbackPackageSent, identifier: identifier,
            token: "phc_synthetic", environment: "preview"))
        #expect(request.url?.absoluteString == "https://eu.i.posthog.com/capture/")
        #expect(request.httpMethod == "POST")
        let data = try #require(request.httpBody)
        let json = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(Set(json.keys) == Set(["api_key", "event", "properties"]))
        #expect(json["event"] as? String == "feedback_package_sent")
        let properties = try #require(json["properties"] as? [String: Any])
        #expect(Set(properties.keys) == Set(["distinct_id", "$process_person_profile", "$geoip_disable", "environment"]))
        #expect(properties["distinct_id"] as? String == identifier.uuidString)
        #expect(properties["$geoip_disable"] as? Bool == true)
        #expect(properties["$process_person_profile"] as? Bool == false)
    }

    @Test func rejectsUnconfiguredBuild() {
        let id = UUID()
        #expect(ProductAnalyticsPayload.request(event: .firstReviewCompleted, identifier: id,
                                               token: "", environment: "preview") == nil)
        #expect(ProductAnalyticsPayload.request(event: .firstReviewCompleted, identifier: id,
                                               token: "phc_synthetic", environment: "") == nil)
        #expect(ProductAnalyticsPayload.request(event: .firstReviewCompleted, identifier: id,
                                               token: "$(DRAWSPEAK_POSTHOG_PROJECT_TOKEN)", environment: "production") == nil)
    }
}
