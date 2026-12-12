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
        /// The iPhone ignored the press: the same relay ran moments earlier (a double press).
        case skipped(Int)
        case failed(Int, String)
    }

    private(set) var state = State.idle
    /// Numbers each press, so only the latest one updates `state`.
    private var latestPress = 0
    /// The press that closes the app once it's sent: one from a control or the Action button.
    private var closingPress: Int?

    override init() {
        super.init()
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    func send(_ slot: Int, closeWhenSent: Bool = false) {
        tap(.start) // right away, so a press is felt even with gloves on
        latestPress += 1
        closingPress = closeWhenSent ? latestPress : nil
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
                let result: State = reply["ok"] as? Bool != true ? .failed(slot, "iPhone couldn't post it")
                    : reply["skipped"] as? Bool == true ? .skipped(slot) : .sent(slot)
                Task { @MainActor in PhoneLink.shared.finish(press: press, result) }
            },
            errorHandler: { @Sendable error in
                let nsError = error as NSError
                let notReachable = nsError.domain == WCErrorDomain && nsError.code == WCError.Code.notReachable.rawValue
                let message = error.localizedDescription
                Task { @MainActor in
                    if notReachable {
                        PhoneLink.shared.retry(slot, press: press, deadline: deadline, error: "iPhone not reachable")
                    } else {
                        PhoneLink.shared.finish(press: press, .failed(slot, message))
                    }
                }
            }
        )
    }

    private func retry(_ slot: Int, press: Int, deadline: ContinuousClock.Instant, error: String) {
        guard ContinuousClock.now < deadline else { return finish(press: press, .failed(slot, error)) }
        Task {
            try? await Task.sleep(for: .milliseconds(250))
            deliver(slot, press: press, deadline: deadline)
        }
    }

    private func finish(press: Int, _ result: State) {
        let failed = if case .failed = result { true } else { false }
        // A skipped press only had its press tap: nothing ran on the iPhone.
        if case .sent = result { tap(.success) } else if failed { tap(.failure) }
        // An older press only gets its haptic; the screen keeps showing the newest press.
        guard press == latestPress else { return }
        state = result
        if !failed, press == closingPress {
            // ponytail: watchOS has no API to close an app or show the watch face, so exit(0) is the
            // only way back; if App Review objects, drop it and the face returns on its own timer.
            Task {
                try? await Task.sleep(for: .milliseconds(600)) // let the success tap play first
                if press == latestPress { exit(0) }
            }
        }
        // Show the result for a few seconds, so reopening the app later doesn't show an old press.
        Task {
            try? await Task.sleep(for: .seconds(5))
            if press == latestPress { state = .idle }
        }
    }

    private func tap(_ haptic: WKHapticType) {
        #if !targetEnvironment(simulator) // the simulator plays haptics as sounds on the Mac
        WKInterfaceDevice.current().play(haptic)
        #endif
    }

    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {}
}
