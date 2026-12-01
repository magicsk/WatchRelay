# Watch Relay

Runs iPhone-only Shortcuts actions from the Apple Watch Action button, with no server in between.

Two paths, both end in a local notification `relay-N` from Watch Relay that an iOS 27
Shortcuts automation ("When I get a notification") reacts to:

- **Fast Relay N** (watch control, recommended): Action button → opens the watch app →
  WatchConnectivity message → iPhone app wakes in the background → notification.
- **Relay N** (iPhone control shown on the watch): watchOS relays the press to the iPhone.
  Works, but took 5–10 s before the notification appeared.

## Setup

1. Open Watch Relay once on the iPhone and allow notifications.
2. Shortcuts → Automation → + → When I get a notification → App: Watch Relay,
   message contains `relay-1` → Run Immediately → your actions. Repeat for relay-2…4.
3. Watch → Settings → Action Button → choose a **Fast Relay** control.
4. In the Watch app on the iPhone, turn off notification mirroring for Watch Relay so the watch doesn't buzz.

## TestFlight

```sh
xcodegen generate
xcodebuild -project WatchRelay.xcodeproj -scheme WatchRelay -destination 'generic/platform=iOS' \
  -configuration Release -archivePath build/WatchRelay.xcarchive -allowProvisioningUpdates archive
xcodebuild -exportArchive -archivePath build/WatchRelay.xcarchive -exportOptionsPlist ExportOptions.plist \
  -exportPath build/export -allowProvisioningUpdates
```

The export uploads straight to App Store Connect (internal testing only) and bumps the build number itself.

## Dev install on the iPhone (no watch app)

```sh
xcodebuild -project WatchRelay.xcodeproj -scheme WatchRelay -destination 'generic/platform=iOS' \
  -derivedDataPath build -allowProvisioningUpdates build
xcrun devicectl device install app --device 00008130-000919602242001C \
  build/Build/Products/Debug-iphoneos/WatchRelay.app
```

To add more buttons, raise `Relay.slots` and both intents' `inclusiveRange`, then add a
`RelayNControl` / `FastRelayNControl` to each bundle and a button in the watch `RelayView`.
