# HeroUI Flutter gallery

Run `flutter pub get` and then `flutter run -d <device-id>` from this directory. The Android, iOS and Web example follows the [HeroUI Native 1.1.1 preview](https://github.com/heroui-inc/heroui-native/tree/v1.1.1/example). Scroll vertically through a component's usage variants or tap the page indicator to jump to a variant. Theme previews and six showcases are available from the home screen. See [the upstream license](assets/native/LICENSE) for the bundled preview artwork.

The TagGroup member avatars use the image files referenced by the [upstream TagGroup sample](https://github.com/heroui-inc/heroui-native/blob/v1.1.1/example/src/app/%28home%29/components/tag-group.tsx), bundled so the sample works offline.

The Chip and Accordion samples use icons from the [HeroUI Native example](https://github.com/heroui-inc/heroui-native/tree/v1.1.1/example/src/components/icons).

Run `flutter run -d chrome` to open the mobile preview in a browser. Use the iPhone and iPad buttons to switch between portrait device frames without leaving the current demo. The preview scales to fit the browser window. Drag vertically with a mouse or swipe on a touch screen to switch variants.

Add `?gallery=classic` to the URL for the original catalog and its **Profile form** example. This catalog is the default on macOS.

For a production smoke run, build with the Pages base path.

```sh
flutter build web --release --no-web-resources-cdn --pwa-strategy=none --base-href /heroui-flutter/
```

Serve `build/web` at `/heroui-flutter/` and run `node tool/chrome-smoke.cjs` with Playwright and Chromium installed. Set `HERO_GALLERY_URL` if the local or hosted URL differs from the script default. The smoke test covers the mobile preview, the classic Profile form and representative interactions from each of the six catalog groups, at wide keyboard/pointer and narrow touch viewport sizes. Set `HERO_SCREENSHOTS` to capture the representative light and dark states.

See [first milestone acceptance](ACCEPTANCE.md) for the Flutter integration commands, verified environments, and pinned visual comparison.

See the [39-entry catalog acceptance record](FREE_CATALOG_ACCEPTANCE.md) for the matrix, comparison links, and platform command details. The **Toast** page includes code entry inside a BottomSheet and a Dialog.
