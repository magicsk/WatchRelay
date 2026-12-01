import SwiftUI
import UserNotifications

@main
struct WatchRelayApp: App {
    @UIApplicationDelegateAdaptor private var delegate: AppDelegate

    var body: some Scene {
        WindowGroup { ContentView() }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        PhoneLink.shared.activate()
        return true
    }

    // Show relay notifications while the app is open too, so the automation still sees them.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .list])
    }
}

struct ContentView: View {
    @State private var status = "Checking notification permission…"

    var body: some View {
        NavigationStack {
            List {
                Section { Text(status) }
                Section("Test") {
                    ForEach(Array(Relay.slots), id: \.self) { slot in
                        Button("Send relay-\(slot)") {
                            Task { try? await Relay.post(slot: slot) }
                        }
                    }
                }
                Section("Setup") {
                    Text("Shortcuts → Automation → + → When I get a notification → App: Watch Relay, message contains relay-1 → Run Immediately.")
                    Text("Watch → Settings → Action Button → pick a Fast Relay control (from the watch app).")
                }
            }
            .navigationTitle("Watch Relay")
        }
        .task {
            let granted = (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert])) ?? false
            status = granted
                ? "Notifications allowed."
                : "Notifications are off. Turn them on in Settings → Notifications → Watch Relay."
        }
    }
}
