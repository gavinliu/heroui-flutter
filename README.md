<h1 align="center">
  <a href="https://gavinliu.github.io/heroui-flutter/">
    <img src="docs/images/heroui-flutter.png" width="100%" alt="HeroUI Flutter — the example app on iOS and Android">
  </a>
</h1>

<p align="center">
  <a href="https://pub.dev/packages/heroui"><img src="https://img.shields.io/pub/v/heroui.svg" alt="heroui version on pub.dev"></a>
  <a href="https://github.com/gavinliu/heroui-flutter/actions/workflows/pages.yml"><img src="https://github.com/gavinliu/heroui-flutter/actions/workflows/pages.yml/badge.svg" alt="Gallery build and tests"></a>
</p>

<p align="center">
  <a href="https://gavinliu.github.io/heroui-flutter/"><strong>Try the web gallery</strong></a> ·
  <a href="#getting-started">Get started</a> ·
  <a href="#agent-skill">Agent skill</a> ·
  <a href="heroui/README.md">Documentation</a> ·
  <a href="heroui/CHANGELOG.md">Changelog</a>
</p>

HeroUI Flutter is a community implementation of the HeroUI v3 design language. Use a single button in an existing Material or Cupertino screen, or wrap your app in `HeroTheme` to share colors and appearance settings. The [core package](heroui/) depends only on the Flutter SDK and registers no native plugins.

## Getting started

From your Flutter app's root directory, add [heroui](https://pub.dev/packages/heroui) from pub.dev.

```sh
flutter pub add heroui
```

Then try this in `lib/main.dart`. Tap **Show toast** to display a notification.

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

## Agent skill

The [`heroui-flutter` skill](skills/heroui-flutter/SKILL.md) helps coding agents add HeroUI Flutter to an existing Material or Cupertino app, choose components, and test interactions.

Run the [Skills CLI](https://github.com/vercel-labs/skills/blob/main/docs/commands.md#skills-add) from your Flutter app's root directory. The `--skill` flag selects only `heroui-flutter` from this repository.

```sh
npx skills add gavinliu/heroui-flutter --skill heroui-flutter
```

Choose your agent when prompted, or add `--agent codex` to target Codex. The default scope is the current project. Add `--global` to use the skill across projects. For a local checkout, replace `gavinliu/heroui-flutter` with the path to the repository.

The Flutter package is a separate dependency. Add it with `flutter pub add heroui` as shown in [Getting started](#getting-started).

In Codex, mention `$heroui-flutter` in your prompt.

> Use `$heroui-flutter` to add a required role picker to my profile form. Keep the existing save callback and write a widget test that verifies the form cannot be submitted without a role.

## Documentation

- [Package guide](heroui/README.md) covers theming, forms, selection, overlays and notifications.
- [Component catalog](gallery/FREE_CATALOG_ACCEPTANCE.md#public-api-and-runnable-gallery-inventory) maps all 39 Free entries from [HeroUI Native 1.1.1](https://github.com/heroui-inc/heroui-native/tree/v1.1.1) to Flutter widgets and example screens.
- [Public API](heroui/lib/heroui.dart) lists the modules available through `package:heroui/heroui.dart`.

## Preview app

[Open the web gallery](https://gavinliu.github.io/heroui-flutter/) to explore components without installing Flutter. The [classic catalog](https://gavinliu.github.io/heroui-flutter/?gallery=classic) also includes a **Profile form** with validation and submission.

On Web, Android and iOS, the [example app](gallery/README.md) has three sections.

| Section | What to try |
| --- | --- |
| **Components** | Open a component and swipe vertically through its variants. Tap the page indicator to jump to an example. |
| **Themes** | Choose Default, Lavender, Mint or Sky, then switch between light and dark mode. |
| **Showcases** | Explore six interactive demos, including a recipe, an issue editor and a model picker. |

### Run locally

Use the [Flutter version pinned by this repository](.flutter-version). From the repository root, run the following commands.

```sh
cd gallery
flutter pub get
flutter run -d chrome
```

For mobile or macOS, run `flutter devices` and replace `chrome` with your device ID. The example uses the local package, so you can edit a widget and hot reload the gallery.

For a smaller starting point, run the [profile card example](heroui/example/README.md) with Flutter Web. It uses only Flutter and the local HeroUI package.

## Contributing

[Report a bug or suggest a feature](https://github.com/gavinliu/heroui-flutter/issues). For visual issues, include the platform, Flutter version, component name and steps to reproduce. A screenshot or short recording helps with layout and animation reports.

To run the same package, example and gallery checks as the [gallery workflow](.github/workflows/pages.yml), start at the repository root.

```sh
cd heroui
flutter pub get
flutter analyze lib test
flutter test
cd example
flutter pub get
flutter analyze
flutter test
cd ../../gallery
flutter pub get
flutter analyze
flutter test
```

## Acknowledgments

The design and mobile previews draw on [HeroUI Native](https://github.com/heroui-inc/heroui-native) and its [example app](https://github.com/heroui-inc/heroui-native/tree/v1.1.1/example). The bundled preview artwork is covered by the [upstream license](gallery/assets/native/LICENSE).

## Publishing

Add release notes to
`heroui/CHANGELOG.md`. Commit the changes and push the release commit to
`master`. From that commit, push a stable tag, for example:

```sh
git tag v0.0.2
git push origin v0.0.2
```

Pushing the stable tag starts both [package publication](.github/workflows/publish.yml)
and the [gallery build and deployment to GitHub Pages](.github/workflows/pages.yml).
CI sets the version in a temporary package copy from the tag (for example,
`v0.0.2` becomes `0.0.2`). Leave the source `heroui/pubspec.yaml` unchanged.
After analysis, tests and a dry run, CI publishes the verified archive to
pub.dev using GitHub OIDC and creates a GitHub
Release with generated notes. Prerelease tags are ignored.

If only GitHub Release creation fails, rerun the failed job in Actions.
The version is already on pub.dev.
