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

/// Four big relay buttons. The pressed one shows its progress, and a line below says how it went.
struct RelayView: View {
    private let link = PhoneLink.shared
    private let tints: [Color] = [.blue, .orange, .green, .pink]

    var body: some View {
        NavigationStack {
            VStack(spacing: 8) {
                Grid(horizontalSpacing: 8, verticalSpacing: 8) {
                    GridRow { relayButton(1); relayButton(2) }
                    GridRow { relayButton(3); relayButton(4) }
                }
                status
                    .font(.footnote)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
            }
            .navigationTitle("Relay")
        }
    }

    private func relayButton(_ slot: Int) -> some View {
        Button {
            link.send(slot)
        } label: {
            Group {
                switch link.state {
                case .sending(slot): ProgressView()
                case .sent(slot): Image(systemName: "checkmark")
                case .failed(slot, _): Image(systemName: "exclamationmark.triangle.fill")
                default: Text("\(slot)")
                }
            }
            .font(.title2.bold())
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .buttonStyle(.bordered)
        .buttonBorderShape(.roundedRectangle(radius: 16))
        .tint(tints[slot - 1])
        .accessibilityLabel("Relay \(slot)")
    }

    @ViewBuilder private var status: some View {
        switch link.state {
        case .idle:
            Text("Tap a relay to run it on your iPhone.")
                .foregroundStyle(.secondary)
        case .sending(let slot):
            Text("Sending relay-\(slot)…")
                .foregroundStyle(.secondary)
        case .sent(let slot):
            Label("Sent relay-\(slot)", systemImage: "checkmark.circle.fill")
                .foregroundStyle(.green)
        case .skipped(let slot):
            Label("Ignored a repeat of relay-\(slot)", systemImage: "hand.raised.fill")
                .foregroundStyle(.secondary)
        case .failed(_, let message):
            Label(message, systemImage: "exclamationmark.triangle.fill")
                .foregroundStyle(.yellow)
        }
    }
}
