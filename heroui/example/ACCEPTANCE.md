# First milestone acceptance

The [first milestone](https://github.com/gavinliu/heroui-flutter/issues/1) and [composed-form ticket](https://github.com/gavinliu/heroui-flutter/issues/6) use the public gallery as the platform test. The Profile form combines Card, TextField, Select, and Button through the package entry point. It validates blank names, malformed email addresses, and missing roles. A corrected submission shows the saved name and role in the form.

## Flutter widget tests

Flutter 3.47.9 and Dart 3.13.7 passed 18 package widget tests and seven gallery widget tests on December 8, 2026. Static analysis also passed. The package tests cover scoped themes, Material and Cupertino composition, component states, button paint, input validation, typed Select callbacks, presentation overrides, and focus. Paint checks verify that resting TextField and Select outlines remain visible within a default Card in Light, Dark, and a scoped theme. The gallery widget tests exercise the form from validation through submission, the standalone email example, and the contrasting Profile field and Card fills. They also verify a persistent catalog under 600-logical-pixel macOS test constraints and list-to-detail navigation on Android and iOS at 960 logical pixels.

Run `flutter test -r expanded` from both `heroui` and `heroui/example`.

## Gallery integration runs

The runs load the same gallery on supported targets. Each executes Button, Card, TextField, Select, and Profile form, with one Select case skipped for the other input mode.

| Environment | Runtime observations |
| --- | --- |
| Android 17, API 37, headless Pixel 10 emulator, default size and 960 logical pixels wide | List-to-detail navigation at both widths, touch, visible software keyboard, adaptive bottom sheet, disabled options, dismissal, focus return, the platform Back path through Flutter, light and dark appearance, and successful Profile submission. |
| iOS 27.2, iPhone 18 Pro simulator | Narrow catalog, touch, visible software keyboard, adaptive bottom sheet, disabled options, dismissal, focus return, the gallery Back action, light and dark appearance, and successful Profile submission. |
| macOS 27.2.1, arm64, 800 logical pixels wide | Persistent sidebar, rendered Button hover feedback, Tab and Enter, keyboard text editing, the anchored Select popover, arrows, Escape, focus return, light and dark appearance, and successful Profile submission. |
| Chrome 158.0.8127.108, headless, 1280×900 and 390×844 | Wide sidebar with a keyboard popover and narrow list/detail with a touch sheet. Both sizes cover light and dark appearance, editable fields, validation, and submission. The served release also passes the Playwright smoke at both viewports using browser input. |

The Android integration test invokes Flutter's platform Back route callback with `handlePopRoute` and verifies the return to the catalog. On Android and iOS, the tests verify a nonzero view inset after tapping the editor to observe the real software keyboard. The Profile run observed 883 physical pixels on Android and 987 on iOS. Flutter sent the text through its test input channel while the keyboard was open. On macOS, Flutter sends in-process mouse and key events and the editor uses the macOS text-input selector path. The desktop app launches in the background.

### Rerun the platform checks

From `heroui/example` with Flutter 3.47.9 and dependencies restored, set the device variables from the output of `flutter devices`.

```sh
flutter devices
flutter test integration_test/gallery_test.dart -d "$android_device" -r expanded
flutter test integration_test/gallery_test.dart -d "$ios_device" -r expanded
```

For background macOS testing, build the integration target and attach the test driver to the Dart VM URI printed to the app's stdout.

```sh
flutter build macos --debug --target=integration_test/gallery_test.dart \
  --dart-define=GALLERY_EXPECTED_WIDTH=800
gallery_log=$(mktemp)
gallery_error_log=$(mktemp)
open -g -n --stdout "$gallery_log" --stderr "$gallery_error_log" \
  build/macos/Build/Products/Debug/heroui_example.app
```

After the log contains `The Dart VM service is listening on`, attach to that process.

```sh
gallery_vm=$(sed -n 's/^.*Dart VM service is listening on //p' "$gallery_log" | tail -1)
flutter drive --no-pub -d macos --use-existing-app="$gallery_vm" \
  --no-keep-app-running --driver=test_driver/integration_test.dart \
  --target=integration_test/gallery_test.dart
```

For Web, run a ChromeDriver compatible with the installed Chrome on loopback, then run the target twice. The `@1` flag enables mobile viewport emulation.

```sh
chromedriver --port=9566 --allowed-ips=127.0.0.1
```

```sh
flutter drive -d web-server --headless --no-web-resources-cdn --driver-port=9566 \
  --browser-dimension=1280x900 --dart-define=GALLERY_EXPECTED_WIDTH=1280 \
  --driver=test_driver/integration_test.dart --target=integration_test/gallery_test.dart
flutter drive -d web-server --headless --no-web-resources-cdn --driver-port=9566 \
  --browser-dimension=390x844@1 --dart-define=GALLERY_EXPECTED_WIDTH=390 \
  --driver=test_driver/integration_test.dart --target=integration_test/gallery_test.dart
```

## Pinned visual comparison

Compared light and dark Chrome release renders at both widths against [HeroUI Native 1.1.1](https://github.com/heroui-inc/heroui-native/tree/v1.1.1) and [HeroUI React 3.2.8](https://github.com/heroui-inc/heroui/tree/v3.2.8), using Native as the mobile reference and React as the desktop and Web reference.

| Gallery state | Comparison |
| --- | --- |
| Button variants, loading, hover and keyboard focus | Rounded buttons share the neutral fill for secondary and tertiary and distinguish those actions through their foregrounds. Flutter uses a foreground-colored in-place focus outline and a stronger pink/red danger palette. The standard visual density preserves the intended minimum height of 36 logical pixels for a medium wide Button and 48 on Android. [Native Button](https://github.com/heroui-inc/heroui-native/blob/v1.1.1/src/styles/components/button.css) · [React Button](https://github.com/heroui-inc/heroui/blob/v3.2.8/packages/styles/components/button.css) |
| Default, secondary, tertiary and transparent Cards | The first three render distinct fills with subtle shadows in light appearance, while transparent shows the canvas through the full surface. The Flutter inset is 16 logical pixels and the existing theme radius is 20. [Native Card examples](https://github.com/heroui-inc/heroui-native/blob/v1.1.1/example/src/app/(home)/components/card.tsx) · [React Card](https://github.com/heroui-inc/heroui/blob/v3.2.8/packages/styles/components/card.css) |
| Resting, invalid and corrected TextFields | Labels sit above rounded filled controls and supporting text sits below. Invalid fields show danger on the label, outline, and feedback. The gallery demonstrates a visible focus outline, a disabled field, and editable validation. The fields use the scoped border color for a resting outline. Profile keeps a distinct field fill over a secondary Card in both appearances. [Native TextField examples](https://github.com/heroui-inc/heroui-native/blob/v1.1.1/example/src/app/(home)/components/text-field.tsx) · [React TextField examples](https://github.com/heroui-inc/heroui/blob/v3.2.8/packages/react/src/components/textfield/textfield.stories.tsx) |
| Unselected and selected Select | The narrow touch picker is a rounded bottom sheet with a close action. The desktop menu aligns to the trigger and spans its width. Both render disabled options and mark the current selection. Flutter uses Material overlays and a four-logical-pixel desktop anchor gap. [Native Select examples](https://github.com/heroui-inc/heroui-native/blob/v1.1.1/example/src/app/(home)/components/select.tsx) · [React Select](https://github.com/heroui-inc/heroui/blob/v3.2.8/packages/styles/components/select.css) |
| Profile form | The original example uses the shared Card and field surfaces, required markers, local validation, and one full-width primary action. Android and iOS present the form as a detail screen with Back. The catalog remains visible on macOS, and Web adapts at 780 logical pixels. [Native showcases](https://github.com/heroui-inc/heroui-native/blob/v1.1.1/example/src/app/(home)/showcases/index.tsx) |

To repeat the visual check, build and serve the release from the [gallery README](README.md). Capture both viewport sizes in Light and Dark after opening each demo. For Profile, capture validation on Save with missing values, the open role picker, and the success state after correcting the values.
