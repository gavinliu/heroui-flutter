# HeroUI Flutter

A Flutter component library inspired by the HeroUI v3 design system. It is designed for incremental adoption inside either a Material or a Cupertino app.

The package uses Flutter widgets, text layout, and scroll behavior without registering native plugins. The Example app includes its own mobile hosts and demo-specific integrations.

| Component | Public API |
|---|---|
| Theme | `HeroTheme`, `HeroTokens`: light, dark, system, subtree overrides |
| Glass background | `HeroGlassView`, `HeroThemeBackground`: Flutter backdrop blur on iOS and opaque theme-color fallback elsewhere |
| Button | `HeroButton`, `HeroButtonVariant`, `HeroSize`: action hierarchy, disabled and loading |
| Card | `HeroCard`, `HeroCardVariant`, `HeroCardTitle`, `HeroCardDescription`: content, header and footer slots with themed text |
| TextField | `HeroTextField`, `HeroFieldVariant`: native controller, validation, description, disabled and read-only |
| Select | `HeroSelect<T>`, `HeroSelectOption<T>`, `HeroSelectPresentation`: controlled single or multiple selection with adaptive or explicit presentation |

```dart
import 'package:flutter/material.dart';
import 'package:heroui/heroui.dart';

Widget buildProfileCard(VoidCallback save) {
  return HeroTheme(
    mode: ThemeMode.system,
    child: HeroCard(
      header: const Text('Profile'),
      footer: HeroButton(onPressed: save, child: const Text('Save')),
      child: const HeroTextField(
        label: 'Name',
        placeholder: 'Alex Rivera',
      ),
    ),
  );
}
```

Select defaults to a sheet on Android/iOS, and a popover on macOS or Web. On Web, a touch tap at a viewport under 600 logical pixels opens the sheet. An explicit `presentation` takes priority. Supply a stable `value`, a list with unique typed values, and an `onChanged` callback; a null callback disables the control.

Set `HeroTheme(appearance: HeroThemeAppearance.glass, ...)` to use the glass background in Surface, Card, dialogs and popovers. Menus and Select use the same popup background. BottomSheet paints its material with Flutter, and Toast uses an opaque theme-color fill to keep overlapping notifications legible.

## Complete Free catalog

The [Free catalog matrix](example/FREE_CATALOG_ACCEPTANCE.md) links all 39 entries to the public API and runnable Gallery. Composite items such as Radio and SubMenu are documented through RadioGroup and Menu.

For an explicit Select dialog, set `useDialog: true` on either constructor. If you used the interim `HeroSelectPresentation.dialog` enum case, replace that argument with `useDialog: true`; the restored three-case enum supports existing exhaustive switches.

An anchored Select sizes to its options by default. Set `popoverWidthMode` to `HeroPopoverWidth.trigger` to match the trigger or `HeroPopoverWidth.full` to fill the available width. Set `popoverWidth` to use a fixed width. The viewport caps all three modes.

`HeroBottomSheet`, `HeroPopover`, and `HeroDialog` are also available independently of Select. Bottom sheets accept fractional detents alongside `HeroSheetDetent.auto` and `HeroSheetDetent.peek`. Use `HeroBottomSheet.motionOf(context)` inside a sheet to drive animations from its position. Register route builders in `HeroNamedSheetHost` to present, resize, or dismiss a sheet by name.

For notifications spanning screens and modal routes, mount `HeroToastHost` above the Navigator.

```dart
MaterialApp(
  builder: (context, child) => HeroToastHost(child: child!),
  home: const MyHome(),
);
```

Call `HeroToastHost.of(context).show('Saved')` from a screen or an overlay. The host displays a bounded set of notifications, retains a bounded FIFO waiting queue, and does not autofocus a toast. Look up the controller from the caller's `BuildContext` when showing a notification to use that subtree's theme. While a modal has focus, use `Alt+Shift+F8` to run the first visible notification action and `Alt+Shift+F9` to dismiss the first visible closable notification. These commands leave focus in the active route.

Set `stacked: true` to layer notifications behind the newest visible toast. Use `contentBuilder` on `show` to render a custom card with the host's placement and dismissal behavior.

## Run the gallery

From this directory, verify the package and start the gallery in Chrome.

```sh
flutter pub get
flutter analyze lib test
flutter test
cd example
flutter pub get
flutter run -d chrome
```

Use `flutter devices` to choose an Android, iOS, or macOS target. The gallery uses list-to-detail navigation on Android and iOS and a persistent sidebar on macOS. On Web, the sidebar appears at 780 logical pixels and above. The Profile form saves its demonstration state within the gallery. See the verified environments and Flutter integration commands in [First milestone acceptance](example/ACCEPTANCE.md).

## References

The first alignment batch uses [HeroUI Native 1.1.1](https://heroui.com/en/docs/native/releases/v1-1-1) and its [example app](https://github.com/heroui-inc/heroui-native/tree/v1.1.1/example) as the shared component reference. The wide Gallery and keyboard interaction remain adapted to Flutter desktop and Web. No HeroUI Pro code or assets are included.

## Native 1.1.1 building blocks

Compose an existing screen with `HeroSurface`, `HeroLabel`, `HeroInput`,
`HeroDescription`, and `HeroFieldError` without using Card or TextField.
`HeroPressableFeedback`, `HeroSpinner`, and `HeroCloseButton` can be used
independently. An icon-only `HeroButton` takes a `semanticLabel`.

Existing `HeroSelect<T>` single-value constructors are unchanged. For multi-select,
own a `Set<T>` in the caller and rebuild with the set supplied by the callback:

```dart
HeroSelect<String>.multiple(
  label: 'Interests',
  options: const [
    HeroSelectOption('motion', 'Motion', group: 'Design', description: 'Transitions'),
    HeroSelectOption('color', 'Color', group: 'Design'),
  ],
  values: interests,
  onChangedMultiple: (value) => setState(() => interests = value),
)
```

Multi-select stays open after a toggle by default. Set `closeOnPress` on an
individual `HeroSelectOption<T>` to choose whether it dismisses the list.
Pass `useDialog: true` to `HeroSelect<T>` or `HeroSelect<T>.multiple` to
request an explicit dialog.
Otherwise, `presentation` retains its three choices: adaptive (the default),
popover, and bottom sheet.
