# Geographic data

Travel Archive has two SQLite data stores. The personal archive contains memories, visits, photos and book projects. The read-only geography catalog contains reference countries, destinations, places and localized labels. Database tests use their own fixtures under `test/fixtures/geodb_vnext/`.

## Catalog inputs and attribution

The repository contains the complete catalog from the Android and iOS store builds. The revision is `geodb-v3.3-2026-09-09-kiz-kulesi-landmark`. Both platform copies contain 206 countries, 3,724 destinations, 67,994 points of interest, and 11 locale packs. The [building guide](building.md) describes how to verify or update the catalog.

| Source | Material | Terms |
| --- | --- | --- |
| OpenStreetMap contributors | Source place identities and geographic names. | [ODbL 1.0 and attribution](https://www.openstreetmap.org/copyright). |
| Overture Maps Foundation | Places and geographic divisions used in production catalog preparation. | [Attribution by theme and upstream dataset](https://docs.overturemaps.org/attribution/), including ODbL for applicable divisions. The archived Places inputs are from the [2026-07-22.0 release](https://docs.overturemaps.org/blog/2026/07/22/release-notes/) and include CDLA-Permissive-2.0, Apache-2.0 and CC0-1.0 source records. |
| Wikidata | Structured identifiers and labels. | [CC0 1.0 for structured data](https://www.wikidata.org/wiki/Wikidata:Licensing). |
| Wikivoyage contributors | Source-backed name recall in selected locales. | [Wikimedia reuse terms](https://foundation.wikimedia.org/wiki/Policy:Terms_of_Use). The catalog distribution must credit the source pages for reused material where required. |
| GeoNames | Administrative labels in `assets/country_admin1_labels.tsv` and selected city names, feature codes, and administrative memberships in `assets/country_surface_metadata.tsv`. | [CC BY 4.0](https://www.geonames.org/export/), with credit to GeoNames. |
| Natural Earth | Physical layers, coastline assets, and the generated Atlas polygons and border paths. | [Public domain](https://www.naturalearthdata.com/about/terms-of-use/). |

The runtime catalog can store Wikipedia page IDs. When a place article is requested online, Wikimedia's text and media reuse terms apply to the retrieved material.

Each Wikipedia page ID is stored in the locale pack for its language edition.

The [catalog schemas](../assets/geodb_vnext/schema/) include the base core and locale definitions plus the source metadata and article ID tables. The staging validator checks these runtime tables and compares each database's internal catalog identity with its manifest.

## Online maps and offline downloads

The map styles use OpenFreeMap and OpenMapTiles with OpenStreetMap data. Use the on-map attribution links to find the providers. The public OpenFreeMap service permits user-initiated offline downloads within its published tile count, size, concurrency, and client identification limits. Each supported area is checked against the provider's budget before download. For large areas and independent deployments, use a provider instance whose terms cover the intended use. [OpenFreeMap terms](https://openfreemap.org/tos/)

## Publishing a catalog revision

Compared with the August 25 catalog, the September revision preserves the coordinates and categories of all 67,993 existing places. The maintainer added Kız Kulesi and assigned its landmark category. The existing place-name, alias and article-route rows in all eleven locale databases are unchanged. The new place adds a name to each locale and a Wikipedia page route where one is available. Its addition shifts some existing Istanbul display ranks.

The [catalog notice](catalog/CATALOG-NOTICE.md) identifies the exact Open Database License 1.0 release, gives the download location for the machine-readable SQLite package and preserves the upstream terms. The distribution includes a [SHA-256 file inventory](catalog/catalog-files.tsv) and a [Wikivoyage source-page index](catalog/wikivoyage-attribution.tsv).

Keep the catalog notice and upstream license texts with copies of the reference database. Preserve page or item credits where the reused material's terms require them. [ODbL 1.0 sections 4.2–4.7](https://opendatacommons.org/licenses/odbl/1-0/)

## Rebuild the globe geometry

The checked-in Atlas polygons use Natural Earth 5.1.2 map units at 1:110m, with Bermuda and Malta from the 1:50m file. The alpha-3 IDs are formatted for the Atlas. Territories with multiple geometry components retain each component. [Natural Earth source](https://github.com/nvkelso/natural-earth-vector/tree/v5.1.2/geojson)

```sh
python3 tool/build_world_country_shapes.py \
  ne_110m_admin_0_map_units.geojson ne_50m_admin_0_map_units.geojson assets/countries.geo.json
python3 tool/build_atlas_world_borders.py assets/countries.geo.json assets/globe/world_borders.geojson
```
