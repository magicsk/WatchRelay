import AppIntents

/// Run by the watch "Fast Relay" controls. It opens the watch app, which then
/// messages the iPhone app directly over WatchConnectivity and closes once it's sent.
struct FastRelayIntent: AppIntent {
    static let title: LocalizedStringResource = "Fast Relay"
    // Foreground: the system opens the watch app and runs perform() there,
    // because WatchConnectivity isn't available in the controls extension.
    static let supportedModes: IntentModes = .foreground

    @Parameter(title: "Slot", inclusiveRange: (1, 4))
    var slot: Int

    init() {}

    init(slot: Int) {
        self.slot = slot
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        #if WATCH_APP
        PhoneLink.shared.send(slot, closeWhenSent: true)
        #endif
        return .result()
    }
}
