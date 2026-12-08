# Third-party notices

The [MPL 2.0](../LICENSE) applies to the original Travel Archive source code. Third-party files and materials retain their upstream terms.

| Component | Local files | Terms and source |
| --- | --- | --- |
| Flutter project templates | Generated platform runner and build scaffolding | [Flutter Authors BSD license](../third_party/FLUTTER_TEMPLATE_LICENSE.txt), [upstream source](https://github.com/flutter/flutter/tree/master/packages/flutter_tools/templates). |
| Gradle Wrapper | `android/gradlew`, `android/gradlew.bat`, and `android/gradle/wrapper/` | [Apache 2.0](../third_party/cryptography_flutter/LICENSE), [upstream source](https://github.com/gradle/gradle), and [published checksums](https://gradle.org/release-checksums/). |
| cryptography_flutter 2.3.4 | `third_party/cryptography_flutter/` | [Apache 2.0 license](../third_party/cryptography_flutter/LICENSE) and [local changes](../third_party/cryptography_flutter/LOCAL_PATCH.md). |
| Globe.GL 2.45.0 | `assets/globe/vendor/globe.gl.min.js` | [MIT notice](../assets/licenses/globe-gl.txt), [upstream source](https://github.com/vasturiano/globe.gl). The browser bundle is built from the locked npm packages under `tool/globe_bundle/`. [Bundled dependency notices](../assets/licenses/globe-gl-dependencies.txt). |
| Globe textures | `assets/globe/textures/` | The four files match the [three-globe example assets](https://github.com/vasturiano/three-globe/tree/master/example/img). [Upstream license and file hashes](../assets/licenses/globe-textures.txt). |
| OpenFreeMap Liberty | `assets/map_styles/memorymap_openfreemap_liberty_v1.json` | [Upstream code and design notices](../assets/licenses/openfreemap-liberty.md). Includes work from OpenMapTiles, OSM Bright and Maki. |
| OpenFreeMap Dark | `assets/map_styles/memorymap_openfreemap_dark_v1.json` | [Upstream code and design notices](../assets/licenses/openfreemap-dark.md). Includes work from OpenMapTiles, MapTiler, CartoDB, Stamen and Paul Norman. |
| Inter | `assets/fonts/inter-*.ttf` | [SIL OFL 1.1](../assets/licenses/inter.txt), [upstream](https://github.com/rsms/inter). Copyright 2016 The Inter Project Authors. |
| Noto Serif Display | `assets/fonts/noto-serif-display-*.ttf` | [SIL OFL 1.1](../assets/licenses/noto-serif-display.txt), [upstream](https://github.com/google/fonts/tree/main/ofl/notoserifdisplay). The bundled files identify Google Inc. as copyright holder. |
| Noto Sans Japanese, Korean, and Simplified Chinese | `android/cjk_font_*/src/main/assets/` | [SIL OFL 1.1](../assets/licenses/noto-sans-cjk.txt), [upstream](https://github.com/notofonts/noto-cjk). The bundled files identify Adobe and reserve the font name “Source.” |
| Roboto | `assets/fonts/roboto-*.ttf` | [Apache 2.0](../assets/licenses/roboto-apache-2.0.txt) as identified in the bundled font metadata. Copyright 2011 Google Inc. |
| flag-icons | `assets/travel_book/flags/` | [MIT notice](../assets/travel_book/flags/LICENSE.flag-icons.txt). |
| Google Material Icons | City marker illustrations in `assets/map_poi/city/` | [Apache 2.0](../assets/licenses/material-icons.txt). Rebuilt from Flutter's Material Icons font with `tool/export_city_poi_sprites.dart`. |
| Onboarding photography | `assets/onboarding/demo_goreme_*.jpg`, localized Travel Book page captures, and the journal and book illustrations in `docs/media/` | [CC0 source links and photographer credits](../assets/licenses/onboarding-photos.txt). |
| Geographic datasets | `assets/natural_earth/`, reference catalogs and associated geographic files | [Source and license information](data-sources.md) and [catalog notice and license texts](catalog/CATALOG-NOTICE.md). |

Flutter collects the license files of resolved packages into the app's license screen. See `pubspec.lock` for exact Dart package versions. This repository also preserves the local build notes for the vendored cryptography integration.

## Native and hosted components

- Android resolves MapLibre Native 13.5.0 through its Flutter plugin. The iOS plugin declares MapLibre Native 6.28.0 through CocoaPods. See [MapLibre Native licensing](https://github.com/maplibre/maplibre-native/blob/main/LICENSE.md).
- Android also resolves Play Asset Delivery and selected Google Play services from Google's Maven repository. Their SDK terms apply to those dependencies. [Google Play Core libraries and terms](https://developer.android.com/guide/playcore).
- The app displays retrieved Wikipedia and Commons material with source information. Optional historical weather uses Open-Meteo's hosted endpoint. The service's non-commercial access terms and the weather data's CC BY attribution requirements apply to builds that use that endpoint. [Open-Meteo terms](https://open-meteo.com/en/terms).
