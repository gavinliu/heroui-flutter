# Native 1.1.1 batch: local runtime acceptance

Tracks [issue #9](https://github.com/gavinliu/heroui-flutter/issues/9) and its
[platform acceptance ticket #15](https://github.com/gavinliu/heroui-flutter/issues/15).
Flutter 3.47.9 / Dart 3.13.7 on an Apple M3 Max MacBook Pro. See the
[Web results and pinned visual comparison](NATIVE_BATCH_WEB.md) for the other target.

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
physical navigation key. Desktop coverage includes rendered hover and focus
feedback, Tab/Enter, arrows, Escape, and focus return through integration-test input.

The first run found two stale dark foreground assertions (0xFFFAFAFA in the
old suite vs. the Native 1.1.1-aligned 0xFFFCFCFC). The assertions were updated
to the intended palette. Android and iOS ran in emulator/simulator
environments, which satisfy this batch’s mobile acceptance scope. This is not
a physical device, signing, or release-performance check.

Run the extended `integration_test/gallery_test.dart` using the device commands
in [ACCEPTANCE.md](ACCEPTANCE.md). For the macOS Flutter driver, leave loopback
addresses out of any HTTP proxy.
