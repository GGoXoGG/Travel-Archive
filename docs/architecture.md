# Architecture

`lib/main.dart` starts the Flutter app and its recovery services. `lib/app/` contains GoRouter navigation, shared design tokens, and Riverpod providers. Feature-specific code is organized under `lib/features/` with application, domain, and presentation code where applicable.

| Area | Main entry points |
| --- | --- |
| Personal archive | `lib/core/database/`, `lib/features/memories/`, `lib/features/trips/` |
| Geographic catalog | `lib/core/geography/vnext/` and `assets/geodb_vnext/schema/` |
| Interactive maps | `lib/core/map_engine/`, `lib/features/country/`, `lib/features/travel_place/` |
| Atlas and 3D globe | `lib/features/globe/`, `assets/globe/` |
| Downloaded maps | `lib/core/offline_map/`, `lib/features/offline_maps/` |
| Travel Book editor and PDF export | `lib/features/travel_book_v2/` |
| Import, backup, and restore | `lib/features/import/`, `lib/core/services/backup_service.dart`, `lib/core/services/restore_service.dart` |

The mutable user database and media files belong to the local archive. The geographic reference database and locale packages are read-only inputs. Durable operation and restore journals coordinate file changes with SQLite transactions.

```mermaid
flowchart TD
    UI[Flutter screens and GoRouter] --> Services[Riverpod and application services]
    Services --> Archive[(Drift personal archive)]
    Services --> Media[Local photos]
    Services --> Geo[Geography isolate]
    Geo --> Catalog[(SQLite catalog and locale packs)]
    Services --> Atlas[Bundled Globe.gl in WebView]
    Services --> Maps[MapLibre]
    Maps --> Tiles[Online and downloaded map tiles]
    Archive --> Exports[On-device PDF and backup exports]
    Media --> Exports
```

## How data moves through the app

- **Photo import.** The platform photo library supplies the selected images. The import service reads available dates and location metadata, then the UI lets the person confirm a place before creating a memory. [Photo library service](../lib/core/services/photo_library_service.dart) · [Import screen](../lib/features/import/presentation/import_memories_screen.dart)
- **Search and maps.** The geography worker opens the packaged catalog in a Dart isolate. Detailed maps use MapLibre. The Atlas runs a bundled Globe.gl scene in a WebView, and the offline maps subsystem manages downloaded destination maps. [Geography worker](../lib/core/geography/vnext/geo_db_worker.dart) · [Atlas](../lib/features/globe/presentation/globe3d_screen.dart) · [Offline maps](../lib/core/offline_map/)
- **Portable copies.** The Travel Book exporter takes the editor's layout and selected memories to generate a PDF. Password-protected archive exports use Argon2id for key derivation and AES-GCM encryption. [Travel Book export](../lib/features/travel_book_v2/application/travel_book_pdf_export_service.dart) · [Encrypted backups](../lib/core/services/encrypted_backup_container.dart)

Android delivers geographic resources through Gradle asset packs for store builds and stages them in the base APK for debug builds. Xcode reads the same databases and manifests from `ios/Runner/GeoVNext/`. Both platforms use the CJK font files stored under `android/cjk_font_*/`. See [building from source](building.md) for catalog verification and updates.
