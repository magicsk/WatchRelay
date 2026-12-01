# Watch Relay

Runs iPhone-only Shortcuts actions (like Set Playback Destination or Set Noise Control Mode) from the
Apple Watch Action button, with no server in between.

Every relay ends in a local notification `relay-N` from Watch Relay, and an iOS 27 Shortcuts
automation ("When I Get a Notification") runs your actions when it arrives:

- **Fast Relay N** (watch control, recommended): Action button → opens the watch app →
  WatchConnectivity message → iPhone app wakes in the background → notification.
- **Relay N** (iPhone control shown on the watch): watchOS relays the press to the iPhone.
  Works, but took 5–10 s before the notification appeared.

## Setup

The iPhone app walks through all of this and checks what it can:

1. **Notifications.** Allow them, then in Settings › Notifications › Watch Relay use:
   Lock Screen off, Notification Center off, Banners on, Banner Style Temporary, Show on Mac off,
   Show Previews Never, Notification Grouping off, Prioritize and Summarize off. The notification
   then stays off the screen but still runs the automation.
2. **Shortcuts automations.** Automation → + → When I Get a Notification → App: Watch Relay,
   Message contains `relay-1` → Run Immediately → your actions. Repeat for relay-2…4.
3. **Apple Watch.** Watch → Settings → Action Button → a **Fast Relay** control. In the Watch app
   on the iPhone, turn off notification mirroring for Watch Relay. Don't swipe the iPhone app away
   in the App Switcher, or the watch can't wake it.

## Icon

`AppIcon.icon` is an Icon Composer document shared by the iPhone and watch apps. Regenerate its
layers with `swift scripts/make_icon.swift`.

## TestFlight

Bump `CURRENT_PROJECT_VERSION` in `project.yml`, then:

```sh
xcodegen generate
xcodebuild -project WatchRelay.xcodeproj -scheme WatchRelay -destination 'generic/platform=iOS' \
  -configuration Release -archivePath build/WatchRelay.xcarchive -allowProvisioningUpdates archive
xcodebuild -exportArchive -archivePath build/WatchRelay.xcarchive -exportOptionsPlist ExportOptions.plist \
  -exportPath build/export -allowProvisioningUpdates
asc builds upload --app 6840474043 --ipa build/export/WatchRelay.ipa
```

The Internal TestFlight group gets every build once App Store Connect finishes processing it.

## Dev install on the iPhone (no watch app)

```sh
xcodebuild -project WatchRelay.xcodeproj -scheme WatchRelay -destination 'generic/platform=iOS' \
  -derivedDataPath build -allowProvisioningUpdates build
xcrun devicectl device install app --device 00008130-000919602242001C \
  build/Build/Products/Debug-iphoneos/WatchRelay.app
```

To add more buttons, raise `Relay.slots` and both intents' `inclusiveRange`, then add a
`RelayNControl` / `FastRelayNControl` to each bundle and a button in the watch `RelayView`.
