# HeroUI Flutter gallery

Run `flutter pub get && flutter run -d chrome` from this directory. On Web, switch between wide and narrow viewports to check both catalog layouts. On Android and iOS, the catalog opens each demo on a detail screen. On macOS, the catalog stays visible beside the demo. Choose **Profile form** for a local validation and submission example.

For a production smoke run, build with the Pages base path.

```sh
flutter build web --release --no-web-resources-cdn --pwa-strategy=none --base-href /heroui-flutter/
```

Serve `build/web` at `/heroui-flutter/` and run `node tool/chrome-smoke.cjs` with Playwright and Chromium installed. Set `HERO_GALLERY_URL` if the local or hosted URL differs from the script default. The smoke test covers the Profile form and representative interactions from each of the six catalog groups, at wide keyboard/pointer and narrow touch viewport sizes. Set `HERO_SCREENSHOTS` to capture the representative light and dark states.

See [first milestone acceptance](ACCEPTANCE.md) for the Flutter integration commands, verified environments, and pinned visual comparison.

See the [39-entry catalog acceptance record](FREE_CATALOG_ACCEPTANCE.md) for the matrix, comparison links, and platform command details. The **Toast** page includes code entry inside a BottomSheet and a Dialog.
