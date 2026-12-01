import WatchConnectivity

/// Receives presses from the watch app and posts the relay notification.
/// A watch message wakes this app in the background, so this is much faster
/// than the iPhone-control relay (that one took 5–10 s).
final class PhoneLink: NSObject, WCSessionDelegate, Sendable {
    static let shared = PhoneLink()

    func activate() {
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    func session(_ session: WCSession, didReceiveMessage message: [String: Any], replyHandler: @escaping ([String: Any]) -> Void) {
        guard let slot = message["slot"] as? Int else { return replyHandler(["ok": false]) }
        nonisolated(unsafe) let reply = replyHandler
        Task {
            do {
                try await Relay.post(slot: slot)
                reply(["ok": true])
                await AppModel.shared.record(slot, from: .watch)
            } catch {
                reply(["ok": false, "error": error.localizedDescription])
            }
        }
    }

    // Keep the setup guide's "watch app installed" state current.
    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        Task { await AppModel.shared.refresh() }
    }

    func sessionWatchStateDidChange(_ session: WCSession) {
        Task { await AppModel.shared.refresh() }
    }

    func sessionDidBecomeInactive(_ session: WCSession) {}
    func sessionDidDeactivate(_ session: WCSession) { session.activate() }
}
