import AppIntents
import UserNotifications

/// Posts the local notification that an iOS 27 "When I get a notification"
/// Shortcuts automation matches on (app: Watch Relay, message: relay-N).
enum Relay {
    static let slots = 1...4

    static func post(slot: Int) async throws {
        let center = UNUserNotificationCenter.current()
        // Keep Notification Center tidy: earlier relays already fired their automations.
        center.removeAllDeliveredNotifications()

        let content = UNMutableNotificationContent()
        content.title = "Watch Relay"
        content.body = "relay-\(slot)"
        // Delivered right away, even during a Focus or with a scheduled summary. Only the app has the
        // entitlement (Apple doesn't offer it to widget extensions), so the iPhone Relay controls may
        // post at the normal level.
        content.interruptionLevel = .timeSensitive
        // A unique id per press, so repeated presses aren't merged into one notification.
        let request = UNNotificationRequest(identifier: "relay-\(slot)-\(UUID().uuidString)", content: content, trigger: nil)
        try await center.add(request)
    }
}

struct RelayIntent: AppIntent {
    static let title: LocalizedStringResource = "Send Relay Notification"

    @Parameter(title: "Slot", inclusiveRange: (1, 4))
    var slot: Int

    init() {}

    init(slot: Int) {
        self.slot = slot
    }

    func perform() async throws -> some IntentResult {
        try await Relay.post(slot: slot)
        return .result()
    }
}
