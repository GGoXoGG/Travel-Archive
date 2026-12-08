# Build Travel Archive

Use Flutter 3.47.6 on its stable channel. Check the platform toolchain with `flutter doctor -v`. The lockfile pins Dart package versions. The catalog and validation tools use Python 3.11 or newer.

## Build from a clean checkout

```sh
flutter pub get --enforce-lockfile
flutter devices
```

The checkout includes the full store catalog and all 11 locale packs in the Android and iOS projects.

### Android

Install Android Studio or the Android command-line tools, an Android SDK for the installed Flutter release, and JDK 21. If `flutter doctor -v` reports a different JDK, point Flutter to JDK 21 with `flutter config --jdk-dir "<path-to-jdk-21>"`. Accept the SDK licenses with `flutter doctor --android-licenses`.

```sh
flutter run -d <android-device-id>
flutter build apk --debug
```

The debug application ID ends in `.debug`. Gradle uses its local debug signing key. The APK is under `build/app/outputs/flutter-apk/`.

To build an optimized standalone APK with the full catalog and bundled PDF fonts, use the local release configuration.

```sh
ORG_GRADLE_PROJECT_localRelease=true ORG_GRADLE_PROJECT_standaloneGeo=true \
  flutter build apk --release --target-platform android-arm64 \
  --dart-define-from-file=tool/release_defines.example.json
```

This APK has the application ID `com.travelarchive.app.localrelease` and uses the Android debug signing key for local installation. The store bundle uses Play Asset Delivery and the maintainer's release signing configuration.

### iOS

Use macOS with Xcode 26 and CocoaPods. The app targets iPhone and requires iOS 15 or later. Open an iPhone simulator or select your own signing team in `ios/Runner.xcworkspace` for a physical device. When signing a fork, use a bundle identifier you control.

```sh
open -a Simulator
flutter run -d <ios-simulator-id>
flutter build ios --simulator --debug
```

The Xcode project uses CocoaPods to build the geolocator plugin with foreground-only location permissions. Flutter runs CocoaPods using `ios/Podfile.lock` and generates the local package referenced by Xcode. When changing iOS dependencies, check the updated lockfile by building from a clean checkout. The Android source tree also contains the CJK fonts used by iOS on-demand resources.

## Update the geographic catalog

When preparing a new data release, the catalog folder must contain `geo_core.db`, `geo_locale_en.db`, `geo_seed_manifest.json`, and each of the other 10 locale databases and its matching manifest. All packages must share a schema version, build ID, and catalog revision. Obtain the corresponding source and attribution records with the catalog.

```sh
python3 tool/prepare_vnext_release_catalog.py <catalog-directory>
python3 tool/stage_geography_catalog.py --catalog <catalog-directory> --replace
python3 tool/vnext_package_manifest_smoke.py
```

The staging tool verifies database integrity and manifest hashes before updating both platform copies. Include their changes and the corresponding source record in the catalog update.

## Run checks

```sh
dart run tool/check_patch7_l10n.dart
python3 tool/vnext_package_manifest_smoke.py
python3 tool/vnext_sql_smoke.py
python3 tool/vnext_user_db_smoke.py
python3 tool/check_source_package_hygiene.py
flutter analyze --no-pub
flutter test --no-pub --concurrency=2
```

Run native startup tests on a connected emulator or simulator with `flutter test integration_test/release_launch_smoke_test.dart -d <device-id>`.

Store release builds need a complete catalog, matching release metadata, and the maintainer's signing setup. Use `tool/release_defines.example.json` as a configuration template.

## Rebuild the onboarding samples

Run the Flutter renderer with `BOOK_PREVIEW_OUTPUT` set to an empty directory. It uses the bundled fonts and credited sample photographs.

```sh
BOOK_PREVIEW_OUTPUT=/tmp/travel-archive-book-pages flutter test test/tools/render_onboarding_book_test.dart
```

For each page, encode the resulting PNG as a 900-pixel-wide WebP and keep the locale and side in the filename under `assets/onboarding/book/`.

Run the optional PDF color and CJK rendering check with a local output directory. It loads the same font files shipped in the mobile font packs directly from the checkout.

```sh
flutter test --dart-define=TB_RENDER_EVIDENCE_DIR=/tmp/travel-archive-pdf-colors \
  test/travel_book_render_visual_evidence_test.dart
```

The Atlas preview capture uses Node, Playwright Core, Chrome, and a local HTTP server. Start the server from the repository root with `python3 -m http.server 8765 --bind 127.0.0.1`. In another terminal, run the capture with your Chrome path.

```sh
atlas_tools=$(mktemp -d)
npm install --prefix "$atlas_tools" playwright-core
NODE_PATH="$atlas_tools/node_modules" CHROME_BIN=/usr/bin/google-chrome \
  node tool/onboarding/capture_atlas_preview.cjs /tmp/travel-archive-atlas-frames
```

The capture emits 240 frames per theme. Encode them in order at 100 ms per frame and use frame zero for each still image.

## Rebuild the local globe library

The application bundles its JavaScript and loads it locally. Use Node and npm if you need to change that bundle. The build checks the upstream license files and updates the JavaScript, its manifest, and dependency notices together.

```sh
cd tool/globe_bundle
npm ci --ignore-scripts
npm run build
```
