# Watch Relay

Watch Relay runs Shortcuts automations on your iPhone from your Apple Watch, including actions that
aren't available on the watch. It also works on iPad.

This repository is for **bug reports, feature requests and support**. The app's source code isn't
public.

- [Report a bug or request a feature](https://github.com/magicsk/WatchRelay-issues/issues/new)
- [Privacy policy](PRIVACY.md)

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

Watch Relay needs iOS 27 or iPadOS 27, and watchOS 26 for the watch app.

---

Apple Watch, iPhone, iPad and Shortcuts are trademarks of Apple Inc. Watch Relay is an independent
app, not affiliated with Apple.
