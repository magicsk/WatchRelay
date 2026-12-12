import SwiftUI

// The setup steps, each its own page.

struct NotificationsGuide: View {
    private let model = AppModel.shared
    @Environment(\.openURL) private var openURL

    var body: some View {
        List {
            Section {
                GuideIntro(symbol: "bell.badge.fill", color: .red,
                           text: "Every press posts a relay notification, and your Shortcuts automation runs when it arrives. Set it up like this so it stays off your screen but still runs the automation.")
            }

            if model.notifications.loaded && model.notifications.authorization == .notDetermined {
                Section {
                    Button("Allow Notifications") {
                        Task { await model.requestNotifications() }
                    }
                    .frame(maxWidth: .infinity)
                }
            }

            Section {
                ForEach(model.notifications.recommendations) { RecommendationRow(item: $0) }
            } header: {
                Text("Settings › Notifications › Watch Relay")
            } footer: {
                Text(!model.notifications.loaded ? "Checking notification settings…"
                     : model.notifications.allowed ? "The app can't read the settings marked with a dash, so check those by hand. Your \(AppModel.device) may not have all of them."
                     : "Allow notifications first. The app checks the other settings after that.")
            }

            Section {
                Button {
                    openURL(URL(string: UIApplication.openNotificationSettingsURLString)!)
                } label: {
                    Label("Open Notification Settings", systemImage: "gearshape")
                }
            }
        }
        .navigationTitle("Notifications")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct AutomationsGuide: View {
    @Bindable private var model = AppModel.shared
    @Environment(\.openURL) private var openURL
    @State private var copied: Int?

    var body: some View {
        List {
            Section {
                GuideIntro(symbol: "square.2.layers.3d.fill", color: .indigo,
                           text: "Create one automation per relay. It runs your actions, like switching playback to your AirPods or changing the noise control mode, as soon as its notification arrives.")
            }

            Section("In Shortcuts") {
                StepText(number: 1, text: "Open the **Automation** tab and tap **+**.")
                StepText(number: 2, text: "Choose **When I Get a Notification**.")
                StepText(number: 3, text: "Set **App** to Watch Relay and **Message** to **Contains** `relay-1`.")
                StepText(number: 4, text: "Pick **Run Immediately**, then tap **Next**.")
                StepText(number: 5, text: "Add your actions, like **Set Playback Destination** or **Set Noise Control Mode**.")
                StepText(number: 6, text: "Repeat for each relay you use.")
            }

            Section {
                ForEach(Array(Relay.slots), id: \.self) { slot in
                    HStack {
                        Text("relay-\(slot)")
                            .monospaced()
                        Spacer()
                        Button {
                            UIPasteboard.general.string = "relay-\(slot)"
                            copied = slot
                        } label: {
                            Label(copied == slot ? "Copied" : "Copy",
                                  systemImage: copied == slot ? "checkmark" : "doc.on.doc")
                        }
                        .buttonStyle(.borderless)
                    }
                }
            } header: {
                Text("Message text")
            } footer: {
                Text("Paste it into the automation's Message field.")
            }

            Section {
                Button {
                    openURL(URL(string: "shortcuts://")!)
                } label: {
                    Label("Open Shortcuts", systemImage: "arrow.up.forward.app")
                }
                Toggle("I've created my automations", isOn: $model.automationsDone)
            }
        }
        .sensoryFeedback(.selection, trigger: copied)
        .navigationTitle("Shortcuts Automations")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct WatchGuide: View {
    @Bindable private var model = AppModel.shared

    var body: some View {
        List {
            Section {
                GuideIntro(symbol: "applewatch", color: .blue,
                           text: "Press a relay on your watch, with or without an Action button. This iPhone posts the notification. The watch taps your wrist when you press and again when it's done.")
            }

            Section {
                StatusRow(title: "Apple Watch", ok: model.watch.known ? model.watch.paired : nil,
                          yes: "Paired", no: "Not paired")
                StatusRow(title: "Watch Relay", ok: model.watch.known ? model.watch.appInstalled : nil,
                          yes: "Installed", no: "Not installed")
            } header: {
                Text("Watch app")
            } footer: {
                if model.watch.paired && !model.watch.appInstalled {
                    Text("Install it from the Watch app on this iPhone: My Watch › Available Apps.")
                }
            }

            Section {
                TipRow(symbol: "square.grid.2x2", title: "In the app",
                       text: "Open Watch Relay on the watch and tap 1 to 4.")
                TipRow(symbol: "switch.2", title: "In Control Center",
                       text: "Press the side button, scroll down and tap Edit. Tap the add button and pick a Fast Relay control.")
                TipRow(symbol: "button.programmable", title: "On the Action button",
                       text: "On an Apple Watch Ultra, open Settings › Action Button and pick a Fast Relay control.")
            } header: {
                Text("Ways to press a relay")
            } footer: {
                Text("Use the Fast Relay controls. They open Watch Relay, which closes once the relay is sent. watchOS also lists the iPhone's own Relay controls, but those take 5 to 10 seconds.")
            }

            Section {
                Picker("Ignore repeats for", selection: $model.repeatWindow) {
                    ForEach(AppModel.repeatWindows, id: \.self) { seconds in
                        Text(seconds == 0 ? "Off" : "\(seconds) seconds").tag(seconds)
                    }
                }
            } header: {
                Text("Double presses")
            } footer: {
                Text("Pressing the same relay on the watch again within this time does nothing, so a double press doesn't run your automation twice.")
            }

            Section {
                StepText(number: 1, text: "Open the **Watch** app on this iPhone and tap **Notifications**.")
                StepText(number: 2, text: "Turn off **Watch Relay**. If it opens a page instead, choose **Custom** › **Notifications Off**.")
            } header: {
                Text("Turn off notifications on the watch")
            } footer: {
                Text("This keeps relay notifications off your wrist. Your automations still run.")
            }

            Section {
                Toggle("My watch is set up", isOn: $model.watchDone)
            } footer: {
                Text("Don't swipe Watch Relay away in this iPhone's App Switcher, or the watch can't wake it. If you did, open it once.")
            }
        }
        .navigationTitle("Apple Watch")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Rows

private struct RecommendationRow: View {
    let item: NotificationRecommendation

    var body: some View {
        HStack {
            Text(item.title)
            Spacer()
            Text(item.ok == false ? "Change to \(item.value)" : item.value)
                .foregroundStyle(item.ok == false ? Color.orange : Color.secondary)
            Group {
                switch item.ok {
                case true?:
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                        .accessibilityLabel("Set")
                case false?:
                    Image(systemName: "exclamationmark.circle.fill").foregroundStyle(.orange)
                        .accessibilityLabel("Needs changing")
                case nil:
                    Image(systemName: "minus.circle").foregroundStyle(.tertiary)
                        .accessibilityLabel("Check by hand")
                }
            }
            .font(.body)
            .frame(width: 24)
        }
    }
}

// MARK: - Building blocks

private struct GuideIntro: View {
    let symbol: String
    let color: Color
    let text: String

    var body: some View {
        VStack(spacing: 12) {
            IconTile(symbol: symbol, color: color, size: 60)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
    }
}

private struct StepText: View {
    let number: Int
    let text: LocalizedStringKey

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text("\(number)")
                .font(.footnote.bold().monospacedDigit())
                .foregroundStyle(.white)
                .frame(width: 22, height: 22)
                .background(.tint, in: .circle)
            Text(text)
        }
        .accessibilityElement(children: .combine)
    }
}

/// `ok` is nil until the watch session has answered.
private struct StatusRow: View {
    let title: String
    let ok: Bool?
    let yes: String
    let no: String

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            if let ok {
                Text(ok ? yes : no)
                    .foregroundStyle(.secondary)
                Image(systemName: ok ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                    .foregroundStyle(ok ? Color.green : Color.orange)
                    .frame(width: 24)
            } else {
                Text("Checking…")
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

private struct TipRow: View {
    let symbol: String
    let title: String
    let text: String

    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(text)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        } icon: {
            Image(systemName: symbol)
                .foregroundStyle(.tint)
        }
    }
}
