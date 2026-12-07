# HeroUI Flutter

`heroui` is a Flutter package for building a Flutter implementation of the HeroUI design system. The package currently provides the library entry point for future components.

## Development

From the repository root, install dependencies and run static analysis:

```sh
cd heroui
flutter pub get
flutter analyze
```

To use the local package from a Flutter app, add `heroui` as a path dependency in the app's `pubspec.yaml` and point it at this package directory. Import the public library with:

```dart
import 'package:heroui/heroui.dart';
```
