import Observation
import UIKit
import UserNotifications
import WatchConnectivity

/// What the setup guide shows: live notification and watch state, the steps the user
/// ticked off by hand, and the recent relays.
@MainActor
@Observable
final class AppModel {
    static let shared = AppModel()

    /// An Apple Watch pairs with an iPhone only, so the iPad app has no watch step.
    static let usesWatch = WCSession.isSupported()
    /// "iPhone" or "iPad".
    static let device = UIDevice.current.model

    private(set) var notifications = NotificationState()
    private(set) var watch = WatchState()
    private(set) var activity = AppModel.loadActivity()

    // The app can't read Shortcuts automations or where the watch's relay controls are, so the user ticks them off.
    var automationsDone = UserDefaults.standard.bool(forKey: "automationsDone") {
        didSet { UserDefaults.standard.set(automationsDone, forKey: "automationsDone") }
    }
    var watchDone = UserDefaults.standard.bool(forKey: "watchDone") {
        didSet { UserDefaults.standard.set(watchDone, forKey: "watchDone") }
    }
    /// Seconds in which another watch press of the same relay is ignored, so a double press
    /// (easy with gloves) doesn't run the automation twice. 0 turns it off.
    var repeatWindow = UserDefaults.standard.object(forKey: "repeatWindow") as? Int ?? 5 {
        didSet { UserDefaults.standard.set(repeatWindow, forKey: "repeatWindow") }
    }
    static let repeatWindows = [0, 3, 5, 10, 30]
    // ponytail: in memory only, so a repeat runs if iOS ends this app between two presses;
    // store it in UserDefaults if that ever happens in practice.
    @ObservationIgnored private var lastWatchRun: [Int: Date] = [:]

    var notificationsReady: Bool { notifications.matchesRecommendation }
    var watchReady: Bool { watch.appInstalled && watchDone }
    var stepsDone: Int { [notificationsReady, automationsDone, watchReady].filter { $0 }.count }
    static let stepCount = usesWatch ? 3 : 2

    func refresh() async {
        let session = WCSession.default
        if Self.usesWatch, session.activationState == .activated {
            watch = WatchState(known: true, paired: session.isPaired, appInstalled: session.isWatchAppInstalled)
        }
        notifications = NotificationState(await UNUserNotificationCenter.current().notificationSettings())
    }

    func requestNotifications() async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert])
        await refresh()
    }

    /// Posts relay-N from this device, exactly as a watch press would.
    func run(_ slot: Int) async throws {
        try await Relay.post(slot: slot)
        record(slot, from: .app)
    }

    /// Posts a watch press, unless the same relay ran from the watch within `repeatWindow`.
    /// Returns false for an ignored repeat.
    func runFromWatch(_ slot: Int) async throws -> Bool {
        if let last = lastWatchRun[slot], Date.now.timeIntervalSince(last) < Double(repeatWindow) { return false }
        lastWatchRun[slot] = .now // before the await, so a press arriving meanwhile sees it
        do {
            try await Relay.post(slot: slot)
        } catch {
            lastWatchRun[slot] = nil // nothing ran, so the next press shouldn't count as a repeat
            throw error
        }
        record(slot, from: .watch)
        return true
    }

    func record(_ slot: Int, from source: RelayEvent.Source) {
        activity.insert(RelayEvent(slot: slot, source: source, date: .now), at: 0)
        activity = Array(activity.prefix(10))
        UserDefaults.standard.set(try? JSONEncoder().encode(activity), forKey: "activity")
    }

    private static func loadActivity() -> [RelayEvent] {
        guard let data = UserDefaults.standard.data(forKey: "activity") else { return [] }
        return (try? JSONDecoder().decode([RelayEvent].self, from: data)) ?? []
    }
}

/// The parts of Settings → Notifications → Watch Relay that the app can read. With the recommended
/// values the relay notification stays out of sight but still runs the Shortcuts automation.
struct NotificationState: Equatable {
    var loaded = false
    var authorization = UNAuthorizationStatus.notDetermined
    var timeSensitive = false
    var lockScreen = false
    var notificationCenter = false
    var banners = false
    var temporaryBanners = false
    var previewsNever = false

    init() {}

    init(_ settings: UNNotificationSettings) {
        loaded = true
        authorization = settings.authorizationStatus
        timeSensitive = settings.timeSensitiveSetting == .enabled
        lockScreen = settings.lockScreenSetting == .enabled
        notificationCenter = settings.notificationCenterSetting == .enabled
        banners = settings.alertSetting == .enabled
        temporaryBanners = settings.alertStyle == .banner
        previewsNever = settings.showPreviewsSetting == .never
    }

    var allowed: Bool { authorization == .authorized }

    var matchesRecommendation: Bool {
        allowed && !recommendations.contains { $0.ok == false }
    }

    /// The settings that keep the relay notification hidden while it still runs the automation,
    /// in the order Settings lists them. Without permission the other settings mean nothing.
    var recommendations: [NotificationRecommendation] {
        let readable = loaded && allowed
        return [
            .init(title: "Allow Notifications", value: "On", ok: loaded ? allowed : nil),
            .init(title: "Time Sensitive Notifications", value: "On", ok: readable ? timeSensitive : nil),
            .init(title: "Lock Screen", value: "Off", ok: readable ? !lockScreen : nil),
            .init(title: "Notification Center", value: "Off", ok: readable ? !notificationCenter : nil),
            .init(title: "Banners", value: "On", ok: readable ? banners : nil),
            .init(title: "Banner Style", value: "Temporary", ok: readable && banners ? temporaryBanners : nil),
            .init(title: "Show on Mac", value: "Off", ok: nil),
            .init(title: "Show Previews", value: "Never", ok: readable ? previewsNever : nil),
            .init(title: "Notification Grouping", value: "Off", ok: nil),
            .init(title: "Prioritize Notifications", value: "Off", ok: nil),
            .init(title: "Summarize Notifications", value: "Off", ok: nil),
        ]
    }
}

/// One row of Settings › Notifications › Watch Relay. `ok` is nil when the app can't read that setting.
struct NotificationRecommendation: Identifiable {
    let title: String
    let value: String
    let ok: Bool?

    var id: String { title }
}

struct WatchState: Equatable {
    var known = false
    var paired = false
    var appInstalled = false
}

struct RelayEvent: Codable, Equatable, Identifiable {
    enum Source: String, Codable {
        case watch, app
    }

    var id = UUID()
    let slot: Int
    let source: Source
    let date: Date
}
