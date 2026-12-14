<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="heroui/example/assets/native/logo-dark.png">
    <img src="heroui/example/assets/native/logo-light.png" width="144" alt="HeroUI">
  </picture>
</p>

<h1 align="center">HeroUI Flutter</h1>

<p align="center">
  39 components inspired by HeroUI Native, built entirely with Flutter.
</p>

<p align="center">
  <a href="heroui/pubspec.yaml"><img src="https://img.shields.io/badge/heroui-v0.0.1-006fee" alt="heroui version 0.0.1"></a>
  <a href="https://github.com/gavinliu/heroui-flutter/actions/workflows/pages.yml"><img src="https://github.com/gavinliu/heroui-flutter/actions/workflows/pages.yml/badge.svg" alt="Gallery build and tests"></a>
</p>

<p align="center">
  <a href="https://gavinliu.github.io/heroui-flutter/"><strong>Try the web gallery</strong></a> ·
  <a href="#getting-started">Get started</a> ·
  <a href="heroui/README.md">Documentation</a> ·
  <a href="heroui/CHANGELOG.md">Changelog</a>
</p>

HeroUI Flutter is a community implementation of the HeroUI v3 design language. Use a single button in an existing Material or Cupertino screen, or wrap your app in `HeroTheme` to share colors and appearance settings. The [core package](heroui/) depends only on the Flutter SDK and registers no native plugins.

## Getting started

Add `heroui` to the dependencies in your app's `pubspec.yaml`. The package lives in the `heroui` subdirectory of this repository.

```yaml
dependencies:
  flutter:
    sdk: flutter
  heroui:
    git:
      url: https://github.com/gavinliu/heroui-flutter.git
      path: heroui
```

Run `flutter pub get`, then try this in `lib/main.dart`. Tap **Show toast** to display a notification.

```dart
import 'package:flutter/material.dart';
import 'package:heroui/heroui.dart';

void main() {
  runApp(
    MaterialApp(
      builder: (context, child) => HeroTheme(
        mode: ThemeMode.system,
        child: HeroToastHost(child: child!),
      ),
      home: Scaffold(
        body: Center(
          child: Builder(
            builder: (context) => HeroButton(
              onPressed: () => HeroToastHost.of(context).show('Hello, HeroUI!'),
              child: const Text('Show toast'),
            ),
          ),
        ),
      ),
    ),
  );
}
```

Placing `HeroToastHost` above the navigator lets screens and modal routes share notifications. You can also nest `HeroTheme` around one section to give it a different palette.

## Documentation

- [Package guide](heroui/README.md) covers theming, forms, selection, overlays and notifications.
- [Component catalog](heroui/example/FREE_CATALOG_ACCEPTANCE.md#public-api-and-runnable-gallery-inventory) maps all 39 Free entries from [HeroUI Native 1.1.1](https://github.com/heroui-inc/heroui-native/tree/v1.1.1) to Flutter widgets and example screens.
- [Public API](heroui/lib/heroui.dart) lists the modules available through `package:heroui/heroui.dart`.

## Preview app

[Open the web gallery](https://gavinliu.github.io/heroui-flutter/) to explore components without installing Flutter. On web and macOS, try **Profile form** to see validation and submission in a complete screen.

On Android and iOS, the [example app](heroui/example/README.md) has three sections.

| Section | What to try |
| --- | --- |
| **Components** | Open a component and swipe vertically through its variants. Tap the page indicator to jump to an example. |
| **Themes** | Choose Default, Lavender, Mint or Sky, then switch between light and dark mode. |
| **Showcases** | Explore six interactive demos, including a recipe, an issue editor and a model picker. |

### Run locally

Use the [Flutter version pinned by this repository](.flutter-version). From the repository root, run the following commands.

```sh
cd heroui/example
flutter pub get
flutter run -d chrome
```

For mobile or macOS, run `flutter devices` and replace `chrome` with your device ID. The example uses the local package, so you can edit a widget and hot reload the gallery.

## Contributing

[Report a bug or suggest a feature](https://github.com/gavinliu/heroui-flutter/issues). For visual issues, include the platform, Flutter version, component name and steps to reproduce. A screenshot or short recording helps with layout and animation reports.

To run the same package and example checks as the [gallery workflow](.github/workflows/pages.yml), start at the repository root.

```sh
cd heroui
flutter pub get
flutter analyze lib test
flutter test
cd example
flutter pub get
flutter analyze
flutter test
```

## Acknowledgments

The design and mobile previews draw on [HeroUI Native](https://github.com/heroui-inc/heroui-native) and its [example app](https://github.com/heroui-inc/heroui-native/tree/v1.1.1/example). The bundled preview artwork is covered by the [upstream license](heroui/example/assets/native/LICENSE).
