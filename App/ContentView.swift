import SwiftUI

/// Home screen: how a press travels, the three setup steps with live status, test buttons and recent relays.
struct ContentView: View {
    private let model = AppModel.shared
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationStack {
            List {
                Section { OverviewHeader(stepsDone: model.stepsDone) }

                Section("Setup") {
                    NavigationLink { NotificationsGuide() } label: {
                        StepRow(title: "Notifications", detail: notificationsDetail,
                                symbol: "bell.badge.fill", color: .red, done: model.notificationsReady)
                    }
                    NavigationLink { AutomationsGuide() } label: {
                        StepRow(title: "Shortcuts Automations",
                                detail: model.automationsDone ? "Created" : "One per relay",
                                symbol: "square.2.layers.3d.fill", color: .indigo, done: model.automationsDone)
                    }
                    NavigationLink { WatchGuide() } label: {
                        StepRow(title: "Apple Watch", detail: watchDetail,
                                symbol: "applewatch", color: .blue, done: model.watchReady)
                    }
                }

                Section {
                    ForEach(Array(Relay.slots), id: \.self) { RelayRow(slot: $0) }
                } header: {
                    Text("Relays")
                } footer: {
                    Text(model.notifications.loaded && !model.notifications.allowed
                         ? "Allow notifications first, under Notifications above."
                         : "Test posts the notification from this iPhone, just like a watch press. Its automation should run right away.")
                }

                Section("Recent") {
                    if model.activity.isEmpty {
                        Text("Presses from your watch show up here.")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(model.activity) { ActivityRow(event: $0) }
                }
            }
            .navigationTitle("Watch Relay")
        }
        .task { await model.refresh() }
        .onChange(of: scenePhase) { _, phase in
            // Pick up changes made in Settings or the Watch app.
            if phase == .active { Task { await model.refresh() } }
        }
    }

    private var notificationsDetail: String {
        let state = model.notifications
        guard state.loaded else { return "Checking…" }
        switch state.authorization {
        case .notDetermined: return "Not allowed yet"
        case .denied: return "Turned off in Settings"
        default: break
        }
        let left = state.recommendations.filter { $0.ok == false }.count
        return left == 0 ? "Hidden, still runs automations" : "\(left) setting\(left == 1 ? "" : "s") to change"
    }

    private var watchDetail: String {
        let watch = model.watch
        if !watch.known { return "Checking…" }
        if !watch.paired { return "No Apple Watch paired" }
        if !watch.appInstalled { return "Install the watch app" }
        return model.actionButtonDone ? "Fast Relay on the Action button" : "Set up the Action button"
    }
}

/// Press → iPhone → notification → Shortcut, plus overall progress.
private struct OverviewHeader: View {
    let stepsDone: Int

    private var ready: Bool { stepsDone == AppModel.stepCount }

    var body: some View {
        VStack(spacing: 16) {
            HStack(spacing: 2) {
                FlowNode(symbol: "applewatch", label: "Watch")
                FlowArrow()
                FlowNode(symbol: "iphone", label: "iPhone")
                FlowArrow()
                FlowNode(symbol: "bell.badge", label: "Notification")
                FlowArrow()
                FlowNode(symbol: "square.2.layers.3d", label: "Shortcut")
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Watch to iPhone to notification to Shortcut")
            VStack(spacing: 6) {
                Text(ready ? "Ready to Relay" : "Finish Setup")
                    .font(.title3.bold())
                Text(ready
                     ? "Press the Action button on your watch to run a Shortcuts automation on this iPhone."
                     : "Run iPhone-only Shortcuts actions from your watch's Action button. \(stepsDone) of \(AppModel.stepCount) steps done.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            if !ready {
                ProgressView(value: Double(stepsDone), total: Double(AppModel.stepCount))
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }
}

private struct FlowNode: View {
    let symbol: String
    let label: String

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: symbol)
                .font(.title3)
                .foregroundStyle(.tint)
                .frame(width: 48, height: 48)
                .background(.tint.opacity(0.12), in: .circle)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .fixedSize()
        }
        .frame(maxWidth: .infinity)
    }
}

private struct FlowArrow: View {
    var body: some View {
        Image(systemName: "chevron.forward")
            .font(.caption.bold())
            .foregroundStyle(.tertiary)
            .padding(.bottom, 20)
    }
}

private struct StepRow: View {
    let title: String
    let detail: String
    let symbol: String
    let color: Color
    let done: Bool

    var body: some View {
        HStack(spacing: 12) {
            IconTile(symbol: symbol, color: color)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: done ? "checkmark.circle.fill" : "circle")
                .font(.title3)
                .foregroundStyle(done ? Color.green : Color.secondary.opacity(0.5))
                .accessibilityLabel(done ? "Done" : "To do")
        }
    }
}

private struct RelayRow: View {
    let slot: Int
    private let model = AppModel.shared
    @State private var sent = 0

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "\(slot).circle.fill")
                .font(.title2)
                .foregroundStyle(.tint)
            VStack(alignment: .leading, spacing: 2) {
                Text("Relay \(slot)")
                Text("relay-\(slot)")
                    .font(.footnote.monospaced())
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button("Test") {
                Task {
                    if (try? await model.test(slot)) != nil { sent += 1 }
                }
            }
            .buttonStyle(.bordered)
            .buttonBorderShape(.capsule)
            .disabled(model.notifications.loaded && !model.notifications.allowed)
        }
        .sensoryFeedback(.success, trigger: sent)
        .contextMenu {
            Button("Copy relay-\(slot)", systemImage: "doc.on.doc") {
                UIPasteboard.general.string = "relay-\(slot)"
            }
        }
    }
}

private struct ActivityRow: View {
    let event: RelayEvent

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: event.source == .watch ? "applewatch" : "iphone")
                .foregroundStyle(.secondary)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text("relay-\(event.slot)")
                    .monospaced()
                Text(event.source == .watch ? "From Apple Watch" : "Test from this iPhone")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(event.date, format: .dateTime.month(.abbreviated).day().hour().minute())
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }
}

/// A Settings-style rounded square with a white symbol.
struct IconTile: View {
    let symbol: String
    let color: Color
    var size: CGFloat = 30

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.5, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(color.gradient, in: .rect(cornerRadius: size * 0.24))
            .accessibilityHidden(true)
    }
}
