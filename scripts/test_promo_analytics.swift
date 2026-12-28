import Foundation

// Run with scripts/test_promo_analytics.sh. URLProtocol intercepts every request, including failures.
private final class Recorder: URLProtocol {
    static var requests: [Data] = []
    static var fail = false
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}
    override func startLoading() {
        precondition(request.url?.absoluteString == "https://api2.amplitude.com/2/httpapi")
        var data = request.httpBody ?? Data()
        if let stream = request.httpBodyStream {
            stream.open()
            defer { stream.close() }
            var bytes = [UInt8](repeating: 0, count: 8192)
            while true {
                let n = stream.read(&bytes, maxLength: bytes.count)
                guard n > 0 else { break }
                data.append(bytes, count: n)
            }
        }
        let payload = try! JSONDecoder().decode(ExperimentAnalytics.Payload.self, from: data)
        precondition(payload.api_key == "local-fixture")
        Self.requests.append(data)
        let reply = HTTPURLResponse(url: request.url!, statusCode: Self.fail ? 429 : 200, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: reply, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data("{\"events_ingested\":\(payload.events.count)}".utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
}

@main
struct Check {
    @MainActor
    static func main() async throws {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [Recorder.self]
        let session = URLSession(configuration: config)
        let suite = "AnalyticsTests." + UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        func make() -> ExperimentAnalytics {
            ExperimentAnalytics(key: "local-fixture", channel: "test", defaults: defaults, session: session)
        }
        let queueKey = StringKey.ANALYTICS_QUEUE + ".test"
        func drain() async throws {
            for _ in 0..<300 {
                if defaults.data(forKey: queueKey) == nil { return }
                try await Task.sleep(nanoseconds: 10_000_000)
            }
            fatalError("collector did not drain")
        }

        let a = make()
        a.paywall(.view, from: .settings)
        precondition(!a.enabled && a.prepare(eligible: true) == nil && Recorder.requests.isEmpty)
        a.setEnabled(true)
        precondition(!ExperimentAnalytics(key: "local-fixture", channel: "store", defaults: defaults, session: session).enabled)
        precondition(!ExperimentAnalytics(key: nil, channel: "test", defaults: defaults, session: session).enabled)
        let unseen = a.prepare(eligible: true)
        _ = unseen
        for choice in [ExperimentAnalytics.Choice.later, .ad, .explore] {
            let impression = a.prepare(eligible: choice != .ad)
            if choice != .later { a.shown(impression) }
            a.selected(choice, in: impression)
            a.shown(impression)
            a.selected(.ad, in: impression)
        }
        a.paywall(.view, from: .settings)
        a.paywall(.prices, from: .settings, count: 2)
        a.paywall(.select, from: .settings, iosOnly: true)
        a.paywall(.attempt, from: .settings, iosOnly: true)
        try await drain()
        func events() -> [ExperimentAnalytics.Event] {
            Recorder.requests.flatMap { try! JSONDecoder().decode(ExperimentAnalytics.Payload.self, from: $0).events }
        }
        let sent = events()
        precondition(sent.count == 10 && Set(sent.map(\.insert_id)).count == 10)
        let allowedFields: Set<String> = ["event_type", "time", "device_id", "insert_id", "event_properties"]
        let allowedProperties: Set<String> = ["build_channel", "variant", "source", "schema", "version",
                                               "lockscreen_eligible", "plan_scope", "plans"]
        for data in Recorder.requests {
            let payload = try JSONSerialization.jsonObject(with: data) as! [String: Any]
            precondition(Set(payload.keys) == ["api_key", "events"])
            for event in payload["events"] as! [[String: Any]] {
                precondition(Set(event.keys) == allowedFields)
                let properties = event["event_properties"] as! [String: String]
                precondition(Set(properties.keys).isSubset(of: allowedProperties))
            }
        }
        precondition(Set(sent.map(\.device_id)).count == 1)
        precondition(sent.filter { $0.event_type == "pro_promo_view" }.count == 3)
        precondition(sent.filter { $0.event_properties["lockscreen_eligible"] == "yes" }.count == 4)
        precondition(sent.allSatisfy { $0.event_properties["build_channel"] == "test" })
        for i in stride(from: 0, through: 4, by: 2) {
            precondition(sent[i].time == sent[i + 1].time && sent[i].event_properties == sent[i + 1].event_properties)
        }
        precondition(sent[1].event_type == "pro_promo_later" && sent[3].event_type == "pro_promo_ad" && sent[5].event_type == "pro_promo_explore")
        precondition(sent.last?.event_properties["plan_scope"] == "ios")
        if let output = ProcessInfo.processInfo.environment["PROMO_FIXTURE_PATH"] {
            try JSONEncoder().encode(sent).write(to: URL(fileURLWithPath: output))
        }
        let pending = a.prepare(eligible: true)
        Recorder.fail = true
        a.shown(pending)
        try await Task.sleep(nanoseconds: 200_000_000)
        precondition(defaults.data(forKey: queueKey) != nil && events().count == 11)
        Recorder.fail = false
        let relaunched = make()
        relaunched.flush()
        try await drain()
        precondition(events()[10].insert_id == events()[11].insert_id)
        a.setEnabled(false)
        a.setEnabled(true)
        a.selected(.explore, in: pending)
        precondition(defaults.data(forKey: queueKey) == nil && events().count == 12)
        a.setEnabled(false)
        precondition(!make().enabled)
        // 철회 전에 대기한 이벤트는 앱을 다시 켜거나 재동의해도 보내지 않는다.
        let revoked = make()
        revoked.setEnabled(true)
        Recorder.fail = true
        let shownBeforeRevocation = revoked.prepare(eligible: false)
        revoked.shown(shownBeforeRevocation)
        try await Task.sleep(nanoseconds: 200_000_000)
        precondition(defaults.data(forKey: queueKey) != nil && events().count == 13)
        revoked.setEnabled(false)
        precondition(defaults.data(forKey: queueKey) == nil && !make().enabled)
        Recorder.fail = false
        revoked.setEnabled(true)
        revoked.selected(.explore, in: shownBeforeRevocation)
        revoked.flush()
        revoked.paywall(.view, from: .settings)
        try await drain()
        let final = events()
        precondition(final.count == 14 && final[13].event_type == "paywall_view")
        precondition(final[12].device_id != final[13].device_id && final[12].device_id != sent[0].device_id)
        revoked.setEnabled(false)
        print("PASS · consent, 3 impressions, 1 per choice, 4 paywall signals, attribution, retry, revoke, field allowlist, ID rotation")
    }
}
