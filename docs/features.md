# Travel Archive feature inventory

[Product overview](../README.md) · [Travel app comparison and sources](compare-travel-apps.md)

## Explore and record

| Area | What you can do |
| --- | --- |
| **Home** | Return to recent entries, add a memory quickly, or revisit memories from the same date in earlier years. [Home](../lib/features/home/presentation/home_screen.dart) |
| **Personal Atlas** | Spin the 3D globe to see where you’ve been, then zoom into destinations and places. Mark visits and keep plans or a wish list. Open the memories attached to a place right from its map. [Atlas](https://travelarchive.app/features/atlas/) |
| **Geographic catalog** | Browse 206 countries and territories, 3,724 destinations and 67,994 places. The bundled reference catalog has 11 language packs. [Coverage, catalog files and attribution](catalog/CATALOG-NOTICE.md) |
| **Nearby and place details** | Find places near your current location on a map or list and filter by category. Open a place to look up available details, mark it, see memories saved there or open directions in your maps app. [Nearby](https://travelarchive.app/features/nearby/) · [Nearby screen](../lib/features/nearby/presentation/nearby_screen.dart) |
| **Photo import and memories** | Pick photos from your library. The app reads available dates and GPS coordinates and suggests places by name. Review the matches and save photos, dates and notes to a memory. [Journal](https://travelarchive.app/features/memories/) · [Import flow](architecture.md#how-data-moves-through-the-app) |
| **Trips** | Group related memories into a trip, revisit its entries and use the trip as the source for a book. [Trip details](../lib/features/trips/presentation/trip_detail_screen.dart) |

## Revisit and share

| Area | What you can do |
| --- | --- |
| **Gallery and search** | Browse your saved photos and filter by country, destination, place or trip. Search the geographic catalog and your own memories from the same search screen. [Gallery](../lib/features/stats/presentation/photos_screen.dart) · [Search](../lib/features/search/presentation/search_screen.dart) |
| **Statistics and On This Day** | Review travel activity, photo totals and streaks. Reopen memories from this date in earlier years and optionally enable reminders. [Statistics](../lib/features/stats/presentation/stats_screen.dart) · [On This Day](../lib/features/home/presentation/on_this_day_screen.dart) · [Reminder settings](../lib/features/settings/presentation/settings_screen.dart) |
| **Shareable travel map** | Export the places you’ve visited as a PNG in a square or vertical format, with a light or dark theme. [Share map](../lib/features/share_map/presentation/share_map_screen.dart) |
| **Travel Book** | Build a book from a trip, a place, a date range or hand-picked memories. The initial pages adapt to the selected entries and their photos. Edit the cover, photo groups, page layouts and colors, then export a PDF directly on the device. [Travel Book](https://travelarchive.app/features/travel-book/) · [Adaptive composition](../lib/features/travel_book_v2/application/travel_book_adaptive_memory_composition_service.dart) |

## Use and keep your archive

| Area | What you can do |
| --- | --- |
| **Offline access** | Download supported destination maps before traveling and browse those maps and saved memories offline. Live outside data, such as fresh place lookups, uses a connection. [Download manager](../lib/features/offline_maps/presentation/downloaded_maps_screen.dart) · [Data sources](data-sources.md) |
| **Local storage and restore** | Start without an account and keep photos and entries on your device. Export a password-encrypted backup to restore on another phone, or recover recently deleted items from Trash. [Storage and backup](architecture.md) · [Trash](../lib/features/settings/presentation/trash_screen.dart) |
