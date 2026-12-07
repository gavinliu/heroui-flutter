# HeroUI Flutter

A first-milestone Flutter component library inspired by the HeroUI v3 design system. It is designed for incremental adoption inside either a Material or a Cupertino app.

| Component | Public API |
|---|---|
| Theme | `HeroTheme`, `HeroTokens`: light, dark, system, subtree overrides |
| Button | `HeroButton`, `HeroButtonVariant`, `HeroSize`: action hierarchy, disabled and loading |
| Card | `HeroCard`, `HeroCardVariant`: content, header and footer slots |
| TextField | `HeroTextField`, `HeroFieldVariant`: native controller, validation, description, disabled and read-only |
| Select | `HeroSelect<T>`, `HeroSelectOption<T>`, `HeroSelectPresentation`: controlled single selection with adaptive or explicit presentation |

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

Pinned upstream: [HeroUI React 3.2.8](https://heroui.com/en/docs/react/releases/v3-2-8) for wide catalog, anchored Select and keyboard conventions; [HeroUI Native 1.1.1](https://heroui.com/en/docs/native/releases/v1-1-1) and its [example app](https://github.com/heroui-inc/heroui-native/tree/v1.1.1/example) for the catalog grouping and mobile sheet behavior. Each first-milestone demo uses the public package widgets and corresponds to its upstream Button, Card, TextField or Select. No HeroUI Pro code or assets are included.
