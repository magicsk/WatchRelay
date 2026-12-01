import AppIntents
import SwiftUI
import WidgetKit

// watchOS 26+ shows these iPhone controls on the watch (Control Center, Smart Stack,
// Ultra Action button). A press runs RelayIntent on the iPhone, not on the watch.
@main
struct RelayControls: WidgetBundle {
    var body: some Widget {
        Relay1Control()
        Relay2Control()
        Relay3Control()
        Relay4Control()
    }
}

@MainActor
private func relayControl(_ slot: Int) -> some ControlWidgetConfiguration {
    StaticControlConfiguration(kind: "eu.magicsk.WatchRelay.relay\(slot)") {
        ControlWidgetButton(action: RelayIntent(slot: slot)) {
            Label("Relay \(slot)", systemImage: "\(slot).circle.fill")
        }
    }
    .displayName("Relay \(slot)")
    .description("Posts a \"relay-\(slot)\" notification for a Shortcuts automation.")
}

struct Relay1Control: ControlWidget {
    var body: some ControlWidgetConfiguration { relayControl(1) }
}

struct Relay2Control: ControlWidget {
    var body: some ControlWidgetConfiguration { relayControl(2) }
}

struct Relay3Control: ControlWidget {
    var body: some ControlWidgetConfiguration { relayControl(3) }
}

struct Relay4Control: ControlWidget {
    var body: some ControlWidgetConfiguration { relayControl(4) }
}
