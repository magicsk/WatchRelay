# Watch Relay

Runs iPhone-only Shortcuts actions (like Set Playback Destination or Set Noise Control Mode) from the
Apple Watch, with no server in between. It also works on iPad. Free and open source under the [MIT license](LICENSE).

Needs iOS 27 or iPadOS 27, for the Shortcuts trigger it relies on, and watchOS 26 for the watch app.

- [Report a bug or request a feature](https://github.com/magicsk/WatchRelay/issues/new/choose)
- [Privacy policy](PRIVACY.md): Watch Relay doesn't collect any data.

## Common problems

- **Nothing runs when I press a relay.** In the Shortcuts app, check that the automation is for the
  Watch Relay app, that the message contains the right text (like `relay-1`) and that it runs
  immediately. The Run buttons in the iPhone app test it without the watch.
- **"iPhone not reachable" on the watch.** Open Watch Relay on your iPhone once, and don't swipe it
  away in the App Switcher. The watch can only wake it in the background if it wasn't closed.
- **The notification shows up on my screen.** The app's Notifications page lists the settings that
  hide it and still run the automation.
- **The notification shows up on my watch.** In the Watch app on your iPhone, open Notifications and
  turn off Watch Relay.
- **A relay ran twice.** On the iPhone, open Watch Relay › Apple Watch and raise "Ignore repeats for".

## How it works

Every relay ends in a local notification `relay-N` from Watch Relay, and an iOS 27 Shortcuts
automation ("When I Get a Notification") runs your actions when it arrives:

- **Watch app or Fast Relay N** (watch control, recommended): opens the watch app →
  WatchConnectivity message → iPhone app wakes in the background → notification. The watch
  taps the wrist on press and again once it's sent. After a control press the watch app quits
  itself once it's sent (`exit(0)`, since watchOS has no API to return to the face). The
  iPhone ignores a repeat watch press of the same relay within "Ignore repeats for" (5 s by
  default, on the Apple Watch page), so a double press doesn't run the automation twice.
- **Relay N** (iPhone control shown on the watch): watchOS relays the press to the iPhone.
  Works, but took 5–10 s before the notification appeared.
- **iPad:** the app's Run buttons and the Relay N controls post the notification on the iPad itself.
  An Apple Watch can't reach an iPad.

## Setup

The iPhone app walks through all of this and checks what it can:

1. **Notifications.** Allow them, then in Settings › Notifications › Watch Relay use:
   Time Sensitive Notifications on (relays are time-sensitive, so a Focus doesn't hold them),
   Lock Screen off, Notification Center off, Banners on, Banner Style Temporary, Show on Mac off,
   Show Previews Never, Notification Grouping off, Prioritize and Summarize off. The notification
   then stays off the screen but still runs the automation.
2. **Shortcuts automations.** Automation → + → When I Get a Notification → App: Watch Relay,
   Message contains `relay-1` → Run Immediately → your actions. Repeat for relay-2…4.
3. **Apple Watch.** Press relays in the watch app, from a **Fast Relay** control in Control Center, or
   on an Ultra's Action button (Settings → Action Button). In the Watch app on the iPhone, turn off
   notifications for Watch Relay. Don't swipe the iPhone app away in the App Switcher, or the watch
   can't wake it.

## Icon

`AppIcon.icon` is an Icon Composer document shared by the iPhone and watch apps. Regenerate its
layers with `swift scripts/make_icon.swift`. The shapes are drawn in code because Apple allows neither
SF Symbols nor its own hardware in app icons.

## TestFlight and App Store

Bump `CURRENT_PROJECT_VERSION` in `project.yml`, then:

```sh
xcodegen generate
xcodebuild -project WatchRelay.xcodeproj -scheme WatchRelay -destination 'generic/platform=iOS' \
  -configuration Release -archivePath build/WatchRelay.xcarchive -allowProvisioningUpdates archive
xcodebuild -exportArchive -archivePath build/WatchRelay.xcarchive -exportOptionsPlist ExportOptions.plist \
  -exportPath build/export -allowProvisioningUpdates
asc builds upload --app 6840474043 --ipa build/export/WatchRelay.ipa
```

The Internal TestFlight group gets every build once App Store Connect finishes processing it. The same
build can go to the App Store.

`store/` has the App Store text and the notes for App Review. Push the text with
`asc metadata apply --app 6840474043 --version 1.0 --dir store/metadata`. The listing links to this repo
for support and to `PRIVACY.md` for the privacy policy, so keep both on `main`.

## Dev install on the iPhone (no watch app)

```sh
xcodebuild -project WatchRelay.xcodeproj -scheme WatchRelay -destination 'generic/platform=iOS' \
  -derivedDataPath build -allowProvisioningUpdates build
xcrun devicectl device install app --device <device-id> \
  build/Build/Products/Debug-iphoneos/WatchRelay.app
```

`xcrun devicectl list devices` shows the device ID.

To add more buttons, raise `Relay.slots` and both intents' `inclusiveRange`, then add a
`RelayNControl` / `FastRelayNControl` to each bundle and a button in the watch `RelayView`.

---

Apple Watch, iPhone, iPad and Shortcuts are trademarks of Apple Inc. Watch Relay is an independent
app, not affiliated with Apple.
