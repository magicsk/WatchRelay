import SwiftUI

@main
struct WatchRelayWatchApp: App {
    init() {
        _ = PhoneLink.shared // start activating WatchConnectivity right at launch
    }

    var body: some Scene {
        WindowGroup { RelayView() }
    }
}

struct RelayView: View {
    private let link = PhoneLink.shared

    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                ForEach(1...4, id: \.self) { slot in
                    Button {
                        link.send(slot)
                    } label: {
                        Label("Relay \(slot)", systemImage: "\(slot).circle.fill")
                            .frame(maxWidth: .infinity)
                    }
                }
                Text(link.status)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
