# HeroUI Native 1.1.1 Free catalog acceptance

Scope: [catalog specification #18](https://github.com/gavinliu/heroui-flutter/issues/18) and [verification #46](https://github.com/gavinliu/heroui-flutter/issues/46). The version reference is [HeroUI Native v1.1.1](https://github.com/heroui-inc/heroui-native/tree/v1.1.1), commit `a8f5bd23cfb373f4348fa4f952364728762bef92`. The coverage denominator comes from the [official Free directory](https://heroui.com/en/docs/native/components), reconciled against the release's [component documentation](https://github.com/heroui-inc/heroui-native/blob/v1.1.1/docs/components.md) and [example registry](https://github.com/heroui-inc/heroui-native/blob/v1.1.1/example/src/helpers/data/components.ts). The example registry has 38 titles: the still-counted SkeletonGroup is demonstrated on Native's Skeleton screen, not as its own route. Native documents Typography internally as Text. Radio and SubMenu are public composable parts of their owners, not additional directory entries. Glass material/theme effects and all Pro entries are excluded. Overview and Profile form are Gallery pages, not components.

## Public API and runnable Gallery inventory

The API is imported from [`package:heroui/heroui.dart`](../heroui/lib/heroui.dart). “Gallery” is the exact navigation title and the `Demo` identifier in [`lib/main.dart`](lib/main.dart); the identifier doubles as the suffix of the `catalog-…` key. The inventory verifies the public export and registered view at source level; runtime and visuals are recorded separately below.

| Checkpoint | Native Free entry | Flutter public API | Gallery title / identifier |
| --- | --- | --- | --- |
| Baseline | Button | `HeroButton` | Button / `button` |
| Baseline | Card | `HeroCard` | Card / `card` |
| Baseline | TextField | `HeroTextField` | TextField / `textField` |
| Baseline | Select | `HeroSelect<T>`, `HeroSelectOption<T>` | Select / `select` |
| Baseline | PressableFeedback | `HeroPressableFeedback` | PressableFeedback / `pressable` |
| Baseline | Spinner | `HeroSpinner` | Spinner / `spinner` |
| Baseline | CloseButton | `HeroCloseButton` | CloseButton / `closeButton` |
| Baseline | Surface | `HeroSurface` | Surface / `surface` |
| Baseline | Label | `HeroLabel` | Label / `label` |
| Baseline | Input | `HeroInput` | Input / `input` |
| Baseline | Description | `HeroDescription` | Description / `description` |
| Baseline | FieldError | `HeroFieldError` | FieldError / `fieldError` |
| 1. Overlays and menus | BottomSheet | `HeroBottomSheet.show<T>` | BottomSheet / `bottomSheet` |
| 1. Overlays and menus | Popover | `HeroPopover` | Popover / `popover` |
| 1. Overlays and menus | Dialog | `HeroDialog.show<T>` | Dialog / `dialog` |
| 1. Overlays and menus | Menu | `HeroMenu<T>`, `HeroMenuGroup<T>`, `HeroMenuItem<T>`, `HeroSubMenu<T>` | Menu / `menu` |
| 1. Overlays and menus | Separator | `HeroSeparator` | Separator / `separator` (also used by Menu) |
| 2. Form controls | Checkbox | `HeroCheckbox` | Checkbox / `checkbox` |
| 2. Form controls | Switch | `HeroSwitch` | Switch / `toggleSwitch` |
| 2. Form controls | RadioGroup | `HeroRadioGroup<T>`, `HeroRadio<T>` | RadioGroup / `radio` |
| 2. Form controls | ControlField | `HeroControlField` | ControlField / `controlField` |
| 2. Form controls | Slider | `HeroSlider`, `HeroRangeSlider` | Slider / `slider` |
| 3. Text editing | InputGroup | `HeroInputGroup` | InputGroup / `inputGroup` |
| 3. Text editing | SearchField | `HeroSearchField` | SearchField / `searchField` |
| 3. Text editing | TextArea | `HeroTextArea` | TextArea / `textArea` |
| 3. Text editing | InputOTP | `HeroInputOtp` | InputOTP / `inputOtp` |
| 4. Navigation and collections | Accordion | `HeroAccordion<T>`, `HeroAccordionItem<T>` | Accordion / `accordion` |
| 4. Navigation and collections | ListGroup | `HeroListGroup`, `HeroListGroupItem` | ListGroup / `listGroup` |
| 4. Navigation and collections | Tabs | `HeroTabs<T>`, `HeroTab<T>` | Tabs / `tabs` |
| 4. Navigation and collections | TagGroup | `HeroTagGroup<T>`, `HeroTagItem<T>` | TagGroup / `tagGroup` |
| 5. Feedback | Alert | `HeroAlert` | Alert / `alert` |
| 5. Feedback | Skeleton | `HeroSkeleton` | Skeleton / `skeleton` |
| 5. Feedback | SkeletonGroup | `HeroSkeletonGroup`, `HeroSkeletonGroupItem` | SkeletonGroup / `skeletonGroup` |
| 5. Feedback | Toast | `HeroToastHost`, `HeroToastController` | Toast / `toast` |
| 6. General | LinkButton | `HeroLinkButton` | LinkButton / `linkButton` |
| 6. General | Avatar | `HeroAvatar` | Avatar / `avatar` |
| 6. General | Chip | `HeroChip` | Chip / `chip` |
| 6. General | Typography | `HeroTypography`, `HeroTypographyType` | Typography / `typography` |
| 6. General | ScrollShadow | `HeroScrollShadow` | ScrollShadow / `scrollShadow` |

**Count:** 12 baseline + 5 + 5 + 4 + 4 + 4 + 5 = 39 distinct public entries and Gallery titles. [MenuDemo](lib/catalog/menu_demo.dart) enables `showSeparator: true` on Preferences and exercises `HeroSubMenu` beneath it. The [group renderer](../heroui/lib/src/menu.dart) uses the same public `HeroSeparator` as the [standalone demo](lib/catalog/separator_demo.dart); the integration assertion checks for that widget while the menu is open.

## Representative light and dark comparison

This is a comparison of the pinned Gallery examples and styles to Flutter source, not a pixel diff or a platform test. The values below come from Native's [default theme variables](https://github.com/heroui-inc/heroui-native/blob/v1.1.1/src/styles/variables.css) and [theme calculations](https://github.com/heroui-inc/heroui-native/blob/v1.1.1/src/styles/theme.css), and Flutter's [HeroTokens](../heroui/lib/src/theme.dart). Flutter values are sRGB literals, not a claim of exact conversion of all Native OKLCH values. Native measurements expressed via spacing/radius variables are described at the default scale.

| Group and states to capture | Pinned visual reference | Flutter light / dark and known differences |
| --- | --- | --- |
| **1. Separator** thin and thick, including the grouped Menu divider | [Example](https://github.com/heroui-inc/heroui-native/blob/v1.1.1/example/src/app/(home)/components/separator.tsx) · [CSS](https://github.com/heroui-inc/heroui-native/blob/v1.1.1/src/styles/components/separator.css): dedicated separator token (Native light OKLCH 74%, dark 40%); physical hairline or 6 units, either axis. | [Separator](../heroui/lib/src/separator.dart) uses one device pixel or 6 logical pixels and `separator` (`#AAAAAD` / `#47474B`). Menu adds its own insets. Native theme backdrop is 20% in both modes; Flutter uses 20% for Dialog, 40% for BottomSheet and no visible scrim for an anchored Popover. Flutter detents are explicit fractions of the available viewport instead of Native’s default content-fit `auto` and header/footer `peek` modes. Do not infer identical shadows or route presentation. |
| **2. Checkbox** unchecked/checked, secondary and invalid | [Example](https://github.com/heroui-inc/heroui-native/blob/v1.1.1/example/src/app/(home)/components/checkbox.tsx) · [CSS](https://github.com/heroui-inc/heroui-native/blob/v1.1.1/src/styles/components/checkbox.css): 24×24, radius 8; primary field fill with field shadow, secondary default fill, selected accent, invalid danger. | [Checkbox](../heroui/lib/src/checkbox.dart) paints 24×24, radius 8; field `#FFFFFF` / `#18181B` and neutral `#EBEBEC` / `#27272A`; blue `#0485F7` both modes; invalid `#FF383C` / `#DB3B3E`. Flutter paints a separate focus affordance beyond the indicator and adapts hit targets and glyphs. |
| **3. SearchField** resting, focused and clearing a query | [Example](https://github.com/heroui-inc/heroui-native/blob/v1.1.1/example/src/app/(home)/components/search-field.tsx) · [SearchField CSS](https://github.com/heroui-inc/heroui-native/blob/v1.1.1/src/styles/components/search-field.css) · [Input CSS](https://github.com/heroui-inc/heroui-native/blob/v1.1.1/src/styles/components/input.css): search/clear affordances around shared field with radius 14, default border width 0, and field fill white / dark surface. | [SearchField](../heroui/lib/src/search_field.dart) composes [Input](../heroui/lib/src/input.dart) with that 14 radius and `#FFFFFF` / `#18181B` field fill, plus muted placeholder `#71717A` / `#9F9FA9`. Flutter deliberately draws a visible resting outline and a two-logical-pixel accent focus border; editor layout and keyboard come from Flutter, not native Tailwind sizing. |
| **4. ListGroup** default group with title, supporting line and actionable row | [Example](https://github.com/heroui-inc/heroui-native/blob/v1.1.1/example/src/app/(home)/components/list-group.tsx) · [CSS](https://github.com/heroui-inc/heroui-native/blob/v1.1.1/src/styles/components/list-group.css): no group padding; rows have 16 inset and 12 gap; 16 medium foreground title, 14 muted description. | [ListGroup](../heroui/lib/src/list_group.dart) uses the same nominal inset, gap and type sizes over [Surface](../heroui/lib/src/surface.dart), white / `#18181B`, with light-only shadow. Supporting text uses `#71717A` / `#9F9FA9`. Interactive rows use Flutter hover, pressed and focus handling, and content can wrap rather than forcing a row height. |
| **5. Alert** success, warning, danger and informational | [Example](https://github.com/heroui-inc/heroui-native/blob/v1.1.1/example/src/app/(home)/components/alert.tsx) · [CSS](https://github.com/heroui-inc/heroui-native/blob/v1.1.1/src/styles/components/alert.css): 12 padding, 12 gap, 24 radius, surface fill, muted description; status title uses soft foreground tokens (e.g. success 70% success hue mixed with 30% foreground in OKLab). | [Alert](../heroui/lib/src/alert.dart) uses the themed surface and 12/12 spacing, foreground and muted hierarchy, and chooses success `#16753D` / `#63DD8D` and warning `#866012` / `#FFCC65`. Hue/foreground blends for accent and danger use Flutter color interpolation. Status color and icon shapes are adaptations, not exact Native colors or glyphs. |
| **6. Typography and Chip** heading/body/code and default/soft badge | [Typography example](https://github.com/heroui-inc/heroui-native/blob/v1.1.1/example/src/app/(home)/components/typography.tsx) · [Text CSS](https://github.com/heroui-inc/heroui-native/blob/v1.1.1/src/styles/components/text.css) · [Chip CSS](https://github.com/heroui-inc/heroui-native/blob/v1.1.1/src/styles/components/chip.css): h1 is 36/40, body 16/28, code 14/20 with 6 radius, 6×2 padding and default fill; medium chip uses 12×4 padding, radius 16, accent/soft roles. | [Typography](../heroui/lib/src/typography.dart) uses those type/line-height and code shape/spacing values, foreground `#18181B` / `#FCFCFC` and code neutral `#EBEBEC` / `#27272A`. It uses platform monospace fallbacks and platform text scaling. [Chip](../heroui/lib/src/chip.dart) uses the 12×4 medium padding and accent `#0485F7` in both modes, but uses a stadium rather than exact fixed per-size radii; the soft accent fill uses alpha .15 while text uses Flutter color interpolation, not the Native OKLab mixture. |

Use the Gallery Appearance toggle to force Light/Dark. Reviewed Flutter screenshots are collected by the release-browser smoke run as the **gallery-render-evidence** workflow artifact. The comparison above uses Native's pinned example source and style rules; the Native example app was not built for matched rendered captures, and pixel parity is not claimed.

## Runtime, widget, and capture records

Final local package, Gallery unit and native integration receipts were recorded on integration commit `c7670eb`. Hosted-format Chrome release checks used `7fce721`, which differs only in the test waiting for the active OTP autofill element. Subsequent changes to this document do not change runtime code.

The integrated Gallery suite covers representative workflows from every group. The package tests cover the separate control contracts, including dark/light paint, variants, reduced motion, timing, layout, semantic values, and keyboard/pointer paths. These are distinct claims: a platform result does not imply every separate widget assertion was repeated on that OS.

| Checkpoint | Representative Gallery journey exercised | Other contract coverage (widget tests) |
| --- | --- | --- |
| 1 | BottomSheet editing and sticky footer, Dialog dismiss/confirm, edge and sheet Popover, grouped Menu/Separator and nested action, adaptive and explicit Select | Detent changes and content scrolling, focus return, disabled options, exact route cleanup and RTL |
| 2 | Toggle a ControlField to clear and restore its error; adjust a single slider and both range endpoints in the native runner | Checkbox/Switch/RadioGroup state and keyboard rules, fractional steps and independent range semantics |
| 3 | Correct multiline validation natively; focus and complete InputOTP in a sheet/dialog on all four platforms | InputGroup slots and actions, SearchField submit/clear, actual Flutter clipboard paste filtering, touch caret correction |
| 4 | Switch Tabs and inspect the associated visible panel; disabled tab coverage in the native runner | Accordion expansion, ListGroup row actions, TagGroup selection/removal, tab indicator and panel semantics |
| 5 | Enter a verification code while the mobile keyboard is displayed, interact with Toast above BottomSheet and Dialog, dismiss the notice without dismissing its underlying route | Alert status/color, Skeleton/Group reduced motion, Toast bounds, promotion, timer, actions and cleanup |
| 6 | Follow LinkButton to the starter guide from the Gallery | Avatar fallback and decode, Chip paint and wrapping, typography heading/scaling, ScrollShadow edge/fit/direction changes |
| Profile | Submit invalid fields, correct name/email/role, save, and confirm saved content across a theme change | Public editor and typed Select contracts |

Android and iOS use list-to-detail navigation and the software keyboard on their isolated virtual targets. macOS keeps the sidebar and exercises desktop focus and key input. Web selects its catalog layout by available width (780 logical pixels) and covers wide Tab/Enter/arrows/Escape as well as narrow touch sheet selection. An injected editor value on a simulator is not a physical keyboard or device claim.

### Reproduce

From the repository root, capture exact Flutter/Dart versions and package/Gallery widget totals separately. Use the project-pinned Flutter for primary results and 3.32.0 for the declared support-floor contracts.

```sh
flutter --version
(cd heroui && flutter pub get && flutter analyze && flutter test -r expanded)
(cd gallery && flutter pub get && flutter analyze && flutter test -r expanded)
# With Flutter 3.32.0 selected:
(cd heroui && flutter pub get --no-example && flutter analyze --no-pub lib test && flutter test --no-pub -r expanded)
```

From `gallery`, run `flutter test integration_test/gallery_test.dart -d <device-id> -r expanded` for the selected Android and iOS targets. For macOS and Chrome's device configurations, follow the [existing integration runner instructions](ACCEPTANCE.md#rerun-the-platform-checks). To test a served release with browser input, follow [the Gallery README](README.md) and run `node tool/chrome-smoke.cjs`; retain distinct results for 1280×900 keyboard/pointer and 390×844 touch. A previous milestone's receipt is a reference, not evidence on the catalog integration revision.

| Separate receipt | Revision / SDK / environment | Result or artifact |
| --- | --- | --- |
| Package widget tests and analysis | Flutter 3.47.9 | Analyzer clean; 168 pass / 1 browser-only skip |
| Gallery widget tests and analysis | Flutter 3.47.9 | Analyzer clean; 10 pass, including a mount of every Free demo |
| Flutter 3.32.0 contracts | Dart 3.8.0, package only | Analyzer clean; 168 pass / 1 browser-only skip |
| Android Gallery integration | Android 17 / API 37, Pixel 10 emulator | 18 pass / 1 desktop-only skip |
| iOS Gallery integration | iOS 27.2, iPhone 18 Pro simulator | 18 pass / 1 desktop-only skip |
| macOS Gallery integration | macOS 27.2.1, Apple silicon, 800 logical px | 19 pass / 1 mobile-only skip |
| Chrome wide keyboard/pointer | Headless Chromium 156.0.8078.4, 1280×900 | Pass: keyboard popover and focus return, composed Profile, Menu, Tabs, code/Toast and LinkButton |
| Chrome narrow touch | Same Chromium, 390×844 with touch | Pass: shared sheet, grouped actions, composed Profile, code/Toast and LinkButton |
| Flutter rendering and pinned Native comparison | 52 release-Chromium captures across both widths; Native v1.1.1 source | Flutter screenshots retained by the workflow; Native comparison is source-based, not a pixel diff |

## Follow-up to the review of `964ae1e`

- InputGroup preserves an uncontrolled draft, selection and focus as accessories appear or disappear; InputOTP works under a pure Cupertino host.
- Checkbox, Switch, Tabs and both Slider thumbs handle accessibility focus. An explicitly named ListGroup row preserves separate inline controls.
- Anchored Select passes the outside click to the underlying control. One click can switch Selects; standalone Popover is still modal. The sheet and Popover share guarded focus restoration.
- Toasts keep their caller's scoped appearance. Alt+Shift+F8 runs the first visible action and Alt+Shift+F9 dismisses the first closable notification without moving focus out of the active dialog. Chrome also checks continued editing after the final Toast is dismissed, not just visual focus.
- The Chrome regression now adjusts the single slider and both independently labeled range thumbs at 1280×900 by keyboard and at 390×844 by touch. The previous table documents the original acceptance run; the PR check reruns release Chrome and both package SDK gates for the review fix.
