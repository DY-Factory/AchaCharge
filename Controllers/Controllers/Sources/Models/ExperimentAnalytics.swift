import Foundation

/// 아차 충전 iOS 전용. 사용자가 허용한 화면 행동만 보내고, 실행마다 임시 ID를 새로 만든다.
@MainActor
final class ExperimentAnalytics {
    enum Source: String { case promo, settings, liveActivity, other }
    enum Choice: String { case later = "pro_promo_later", ad = "pro_promo_ad", explore = "pro_promo_explore" }
    enum Paywall: String {
        case view = "paywall_view", prices = "paywall_prices_ready"
        case select = "paywall_product_selected", attempt = "paywall_purchase_attempt"
    }
    struct Event: Codable {
        let event_type: String
        let time: Int64
        let device_id: String
        let insert_id: String
        let event_properties: [String: String]
    }
    struct Payload: Codable {
        let api_key: String
        let events: [Event]
    }
    private struct Receipt: Decodable { let events_ingested: Int }
    private struct Pending: Codable {
        let channel: String
        let events: [Event]
    }

    static let shared = ExperimentAnalytics(key: configuredKey, channel: channelName)
    private static var channelName: String {
        #if DEBUG
        return "test"
        #else
        return "store"
        #endif
    }
    /// 키가 없는 빌드, 스크린샷, Sandbox, TestFlight에서는 운영 전송을 허용하지 않는다.
    private static var configuredKey: String? {
        #if DEBUG
        guard UserDefaults.standard.bool(forKey: StringKey.ANALYTICS_TEST),
              !UserDefaults.standard.bool(forKey: "ACScreenshot") else { return nil }
        let field = "ACAmplitudeTestKey"
        #elseif targetEnvironment(simulator)
        return nil
        #else
        guard Bundle.main.appStoreReceiptURL?.lastPathComponent == "receipt",
              Bundle.main.object(forInfoDictionaryKey: "ACAnalyticsEnabled") as? String == "YES" else { return nil }
        let field = "ACAmplitudeKey"
        #endif
        #if DEBUG || !targetEnvironment(simulator)
        guard let value = Bundle.main.object(forInfoDictionaryKey: field) as? String,
              value.range(of: "^[A-Za-z0-9_-]{16,128}$", options: .regularExpression) != nil else { return nil }
        return value
        #endif
    }

    private let key: String?
    private let channel: String
    private let defaults: UserDefaults
    private let session: URLSession
    private var launchID = UUID().uuidString
    private var queue: [Event] = []
    private var upload: URLSessionDataTask?
    private var retry: Task<Void, Never>?
    private var delay = 30
    private var generation = 0
    private var consentName: String { StringKey.ANALYTICS_CONSENT + "." + channel }
    private var queueName: String { StringKey.ANALYTICS_QUEUE + "." + channel }
    var available: Bool { key != nil }
    var enabled: Bool { available && defaults.bool(forKey: consentName) }

    init(key: String?, channel: String, defaults: UserDefaults = .standard, session: URLSession? = nil) {
        self.key = key
        self.channel = channel
        self.defaults = defaults
        let config = URLSessionConfiguration.ephemeral
        config.httpShouldSetCookies = false
        config.urlCache = nil
        config.timeoutIntervalForRequest = 15
        self.session = session ?? URLSession(configuration: config, delegate: NoRedirect(), delegateQueue: nil)
        if enabled, let data = defaults.data(forKey: queueName),
           let saved = try? JSONDecoder().decode(Pending.self, from: data), saved.channel == channel {
            queue = saved.events
        } else {
            defaults.removeObject(forKey: queueName)
        }
    }

    func setEnabled(_ allow: Bool) {
        guard available else { return }
        defaults.set(allow, forKey: consentName)
        if !allow {
            generation += 1
            launchID = UUID().uuidString
            upload?.cancel()
            upload = nil
            retry?.cancel()
            retry = nil
            delay = 30
            queue.removeAll()
            persist()
        }
    }

    /// 표시 완료 콜백과 빠른 버튼 입력의 순서가 바뀌어도 한 표시당 한 선택까지만 센다.
    final class Impression {
        fileprivate var time: Int64?
        fileprivate var chosen = false
        fileprivate let eligible: Bool
        fileprivate let generation: Int
        fileprivate init(eligible: Bool, generation: Int) {
            self.eligible = eligible
            self.generation = generation
        }
    }

    func prepare(eligible: Bool) -> Impression? {
        enabled ? Impression(eligible: eligible, generation: generation) : nil
    }

    func shown(_ impression: Impression?) {
        guard let impression, enabled, impression.generation == generation, impression.time == nil else { return }
        let time = Self.now
        impression.time = time
        record("pro_promo_view", at: time, source: .promo, eligible: impression.eligible)
    }

    func selected(_ choice: Choice, in impression: Impression?) {
        guard let impression, enabled, impression.generation == generation, !impression.chosen else { return }
        shown(impression)
        guard let time = impression.time else { return }
        impression.chosen = true
        // UTC 자정을 넘겨 선택해도 표시한 날의 분자와 분모로 집계한다.
        record(choice.rawValue, at: time, source: .promo, eligible: impression.eligible)
    }

    func paywall(_ action: Paywall, from source: Source, iosOnly: Bool? = nil, count: Int? = nil) {
        guard enabled else { return }
        record(action.rawValue, at: Self.now, source: source, iosOnly: iosOnly, count: count)
    }

    private static var now: Int64 { Int64(Date().timeIntervalSince1970 * 1000) }

    private func record(_ name: String, at time: Int64, source: Source, eligible: Bool? = nil,
                        iosOnly: Bool? = nil, count: Int? = nil) {
        var props = ["build_channel": channel, "variant": "baseline", "source": source.rawValue,
                     "schema": "promo_v1", "version": Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "unknown"]
        if let eligible { props["lockscreen_eligible"] = eligible ? "yes" : "no" }
        if let iosOnly { props["plan_scope"] = iosOnly ? "ios" : "all" }
        if let count { props["plans"] = String(count) }
        queue.append(Event(event_type: name, time: time, device_id: launchID,
                           insert_id: UUID().uuidString, event_properties: props))
        if queue.count > 100 { queue.removeFirst(queue.count - 100) }
        persist()
        flush()
    }

    private func persist() {
        if queue.isEmpty { defaults.removeObject(forKey: queueName) }
        else if let data = try? JSONEncoder().encode(Pending(channel: channel, events: queue)) {
            defaults.set(data, forKey: queueName)
        }
    }

    func flush() {
        guard enabled, let key, upload == nil, retry == nil else { return }
        // 같은 insert_id로만 재시도한다. 서버의 중복 제거 기간보다 일찍 만료한다.
        let cutoff = Self.now - 72 * 60 * 60 * 1000
        queue.removeAll { $0.time < cutoff }
        persist()
        let batch = Array(queue.prefix(10))
        guard !batch.isEmpty else { return }
        var request = URLRequest(url: URL(string: "https://api2.amplitude.com/2/httpapi")!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONEncoder().encode(Payload(api_key: key, events: batch))
        let token = generation
        upload = session.dataTask(with: request) { [weak self] data, response, _ in
            let status = (response as? HTTPURLResponse)?.statusCode
            let receipt = data.flatMap { try? JSONDecoder().decode(Receipt.self, from: $0) }
            let ok = status == 200 && receipt?.events_ingested == batch.count
            Task { @MainActor in
                guard let self, self.enabled, token == self.generation else { return }
                self.upload = nil
                if ok {
                    let ids = Set(batch.map(\.insert_id))
                    self.queue.removeAll { ids.contains($0.insert_id) }
                    self.persist()
                    self.delay = 30
                    self.flush()
                } else {
                    let seconds = self.delay
                    self.delay = min(seconds * 2, 1800)
                    self.retry = Task { [weak self] in
                        do { try await Task.sleep(nanoseconds: UInt64(seconds) * 1_000_000_000) }
                        catch { return }
                        self?.retry = nil
                        self?.flush()
                    }
                }
            }
        }
        upload?.resume()
    }
}

private final class NoRedirect: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

