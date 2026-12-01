import Observation
import WatchConnectivity
import WatchKit

/// Sends a slot number to the iPhone app, which posts the relay notification.
@MainActor
@Observable
final class PhoneLink: NSObject, WCSessionDelegate {
    static let shared = PhoneLink()

    private(set) var status = "Ready"

    override init() {
        super.init()
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    func send(_ slot: Int) {
        status = "Sending relay-\(slot)…"
        deliver(slot, deadline: .now + .seconds(5))
    }

    // Right after launch (e.g. from the Action button) the session is briefly not activated
    // or not reachable yet, so "not reachable" is retried until the deadline instead of failing.
    // ponytail: fixed 250 ms polling; switch to sessionReachabilityDidChange if the delay ever matters.
    private func deliver(_ slot: Int, deadline: ContinuousClock.Instant) {
        let session = WCSession.default
        guard session.activationState == .activated, session.isReachable else {
            return retry(slot, deadline: deadline, error: "iPhone not reachable")
        }
        session.sendMessage(
            ["slot": slot],
            replyHandler: { @Sendable reply in
                let ok = reply["ok"] as? Bool ?? false
                Task { @MainActor in PhoneLink.shared.finish(slot: slot, error: ok ? nil : "iPhone couldn't post it") }
            },
            errorHandler: { @Sendable error in
                let nsError = error as NSError
                let notReachable = nsError.domain == WCErrorDomain && nsError.code == WCError.Code.notReachable.rawValue
                let message = error.localizedDescription
                Task { @MainActor in
                    if notReachable {
                        PhoneLink.shared.retry(slot, deadline: deadline, error: message)
                    } else {
                        PhoneLink.shared.finish(slot: slot, error: message)
                    }
                }
            }
        )
    }

    private func retry(_ slot: Int, deadline: ContinuousClock.Instant, error: String) {
        guard ContinuousClock.now < deadline else { return finish(slot: slot, error: error) }
        Task {
            try? await Task.sleep(for: .milliseconds(250))
            deliver(slot, deadline: deadline)
        }
    }

    private func finish(slot: Int, error: String?) {
        status = error ?? "Sent relay-\(slot)"
        WKInterfaceDevice.current().play(error == nil ? .success : .failure)
    }

    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {}
}
