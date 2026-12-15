# Native 1.1.1 batch: Web acceptance

Tracks [issue #9](https://github.com/gavinliu/heroui-flutter/issues/9). The
same package and Gallery expose 12 of the target catalog's 39 Free entries.
This report is for Web; it does not replace the Android, iOS, and macOS
runtime acceptance for this batch.

## Verified on 2026-12-08

Flutter 3.47.9 (Dart 3.13.7) is pinned. The original Web delivery passed
static analysis and 24 package plus eight Gallery widget tests. The follow-up
acceptance expands those suites to 40 package and nine Gallery widget cases.
The Pages workflow builds a release under the production base path and
verifies these Chrome interaction paths:

| Viewport | What passed |
| --- | --- |
| 1280×900 | Pointer and Tab/Enter Button activation, light/dark/system switch, keyboard Select popover with arrows, Escape and focus return, multi-select add/remove without dismissing, explicit dialog, and corrected Profile submission. |
| 390×844 (touch emulation) | Catalog back navigation, Button tap, adaptive sheet, multi-select add/remove without dismissing, explicit dialog, and corrected Profile submission. |

Widget tests do not imply native runtime coverage. Narrow Web uses touch
emulation, not a physical phone.

## Visual reference

The [pinned Native styles](https://github.com/heroui-inc/heroui-native/tree/v1.1.1/src/styles)
and [pinned Gallery examples](https://github.com/heroui-inc/heroui-native/tree/v1.1.1/example)
are the comparison source. Colors are represented as 8-bit sRGB in Flutter;
interactive controls use standard Flutter focus and accessibility actions.

| Representative state | Comparison and Web adaptation |
| --- | --- |
| Button idle, hover, press, focus | Native 40/48/56 heights with 14/16/18 type sizes, rounded outline and square icon actions. Scale plus highlight is the default; the ripple alternative combines scale with pointer-origin ink, and explicit animation opt-out suppresses press effects. Desktop interaction checks sample actual rendered hover and focus pixels. |
| Card and Surface | Native default/secondary/tertiary/transparent surfaces, 16-unit inset, 24-unit radius, and light shadows. Card title/description follow the Native 18/16 hierarchy. Surface does not clip child focus rings. |
| Editable, invalid and disabled fields | Native-size label, required marker, rounded input, supporting text and error. Flutter keeps a thin resting outline where the light or dark field fill would disappear into a same-color Card. Flutter manages text editing and validation. |
| Select closed and open | Label, placeholder or selected summary, group headings, descriptions, disabled choices and selection indicators. Desktop keyboard uses an anchored menu; narrow touch uses a dismissible sheet; the explicit dialog stays available at either width. |
| Profile form | Existing controlled single-select and form validation preserved. The demonstration is local state only and does not persist or send profile data. |

The light and dark `*-card-*.png` and `*-surface-*.png` renders show
separate default, secondary, and tertiary layers. Transparent reveals the
page instead of painting an extra layer. The violet override is an API demo,
not a Native default; it changes only the two scoped examples. Compare the
`*-profile-invalid-light.png` and `*-profile-saved-dark.png` frames for field
legibility inside a Card, and the adaptive and dialog frames for the platform
presentation differences above.

## Reproduce

Use the SDK in `.flutter-version`. Run `flutter analyze` and `flutter test`
under the package and the example. Build and serve a release as described in
the [Gallery README](README.md). Run `node tool/chrome-smoke.cjs`, with
Playwright available on `NODE_PATH` if installed outside this repository and
`CHROME_EXECUTABLE` pointed at Chrome if needed. Set `HERO_SCREENSHOTS` to
save representative release renders. GitHub Actions exposes the rendered
Flutter frames under the workflow run’s `gallery-render-evidence` artifact.
The pinned Native source and examples above are the reference, not a
claim of cross-framework pixel identity.
