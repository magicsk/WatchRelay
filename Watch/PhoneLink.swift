import Observation
import WatchConnectivity
import WatchKit

/// Sends a slot number to the iPhone app, which posts the relay notification.
@MainActor
@Observable
final class PhoneLink: NSObject, WCSessionDelegate {
    static let shared = PhoneLink()

    enum State: Equatable {
        case idle
        case sending(Int)
        case sent(Int)
        case failed(Int, String)
    }

    private(set) var state = State.idle
    /// Numbers each press, so only the latest one updates `state`.
    private var latestPress = 0

    override init() {
        super.init()
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    func send(_ slot: Int) {
        latestPress += 1
        state = .sending(slot)
        deliver(slot, press: latestPress, deadline: .now + .seconds(5))
    }

    // Right after launch (e.g. from the Action button) the session is briefly not activated
    // or not reachable yet, so "not reachable" is retried until the deadline instead of failing.
    // ponytail: fixed 250 ms polling; switch to sessionReachabilityDidChange if the delay ever matters.
    private func deliver(_ slot: Int, press: Int, deadline: ContinuousClock.Instant) {
        let session = WCSession.default
        guard session.activationState == .activated, session.isReachable else {
            return retry(slot, press: press, deadline: deadline, error: "iPhone not reachable")
        }
        session.sendMessage(
            ["slot": slot],
            replyHandler: { @Sendable reply in
                let ok = reply["ok"] as? Bool ?? false
                Task { @MainActor in PhoneLink.shared.finish(slot: slot, press: press, error: ok ? nil : "iPhone couldn't post it") }
            },
            errorHandler: { @Sendable error in
                let nsError = error as NSError
                let notReachable = nsError.domain == WCErrorDomain && nsError.code == WCError.Code.notReachable.rawValue
                let message = error.localizedDescription
                Task { @MainActor in
                    if notReachable {
                        PhoneLink.shared.retry(slot, press: press, deadline: deadline, error: "iPhone not reachable")
                    } else {
                        PhoneLink.shared.finish(slot: slot, press: press, error: message)
                    }
                }
            }
        )
    }

    private func retry(_ slot: Int, press: Int, deadline: ContinuousClock.Instant, error: String) {
        guard ContinuousClock.now < deadline else { return finish(slot: slot, press: press, error: error) }
        Task {
            try? await Task.sleep(for: .milliseconds(250))
            deliver(slot, press: press, deadline: deadline)
        }
    }

    private func finish(slot: Int, press: Int, error: String?) {
        #if !targetEnvironment(simulator) // the simulator plays haptics as sounds on the Mac
        WKInterfaceDevice.current().play(error == nil ? .success : .failure)
        #endif
        // An older press only gets its haptic; the screen keeps showing the newest press.
        guard press == latestPress else { return }
        state = error.map { .failed(slot, $0) } ?? .sent(slot)
        // Show the result for a few seconds, so reopening the app later doesn't show an old press.
        Task {
            try? await Task.sleep(for: .seconds(5))
            if press == latestPress { state = .idle }
        }
    }

    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {}
}
