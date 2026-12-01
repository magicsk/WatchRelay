import AppIntents
import SwiftUI
import WidgetKit

// Watch-native controls for the Action button. Unlike the iPhone "Relay" controls,
// these open the watch app, which messages the iPhone directly.
@main
struct FastRelayControls: WidgetBundle {
    var body: some Widget {
        FastRelay1Control()
        FastRelay2Control()
        FastRelay3Control()
        FastRelay4Control()
    }
}

@MainActor
private func fastRelayControl(_ slot: Int) -> some ControlWidgetConfiguration {
    StaticControlConfiguration(kind: "eu.magicsk.WatchRelay.fastRelay\(slot)") {
        ControlWidgetButton(action: FastRelayIntent(slot: slot)) {
            Label("Fast Relay \(slot)", systemImage: "\(slot).circle.fill")
        }
    }
    .displayName("Fast Relay \(slot)")
    .description("Opens Watch Relay and posts \"relay-\(slot)\" on the iPhone.")
}

struct FastRelay1Control: ControlWidget {
    var body: some ControlWidgetConfiguration { fastRelayControl(1) }
}

struct FastRelay2Control: ControlWidget {
    var body: some ControlWidgetConfiguration { fastRelayControl(2) }
}

struct FastRelay3Control: ControlWidget {
    var body: some ControlWidgetConfiguration { fastRelayControl(3) }
}

struct FastRelay4Control: ControlWidget {
    var body: some ControlWidgetConfiguration { fastRelayControl(4) }
}
