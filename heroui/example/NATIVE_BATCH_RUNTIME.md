# Native 1.1.1 batch: local runtime acceptance

Application source: `87de8bc784ea2691652db7745dd75179c4657379` (PR #16).
Flutter 3.47.9 / Dart 3.13.7 on an Apple M3 Max MacBook Pro. Changes in this
checkout are tests and this record only; app/package source was unchanged.

| Target | Environment | Result |
| --- | --- | --- |
| Android | Pixel 10 emulator, Android 17 / API 37, arm64 | Eight functional integration cases passed. |
| iOS | iPhone 18 Pro simulator, iOS 27.2 | Eight functional integration cases passed. |
| macOS | macOS 27.2.1 arm64, Flutter debug app, 800 logical pixels wide | Eight functional integration cases passed; Flutter driver reported success. |

Each platform skipped the Select test for the other input mode. All 12
Gallery demos rendered; the Profile flow rejected blank/invalid data and
saved corrected data. The adaptive overlay and explicit dialog supported
adding, removing, retaining, and clearing typed choices. Mobile runs
observed nonzero software-keyboard insets; text was supplied through Flutter's
test input channel. Android used Flutter's platform Back callback, not a
physical navigation key. Desktop verified hover feedback, Tab/Enter, arrows,
Escape, and focus return through integration-test input.

The first run found two stale dark foreground assertions (0xFFFAFAFA in the
old suite vs. the Native 1.1.1-aligned 0xFFFCFCFC). The assertions were updated
to the intended palette; no product code was changed. Mobile tests ran in
emulators/simulators, not on physical handsets. This is not a signing or
release-performance check.

Run the extended `integration_test/gallery_test.dart` using the device commands
in [ACCEPTANCE.md](ACCEPTANCE.md). For the macOS Flutter driver, leave loopback
addresses out of any HTTP proxy.
