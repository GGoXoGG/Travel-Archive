# Travel Archive geographic catalog

**Release** `geodb-v3.3-2026-09-09-kiz-kulesi-landmark`<br>
**Build** `memory-map-runtime-v3.3-kiz-kulesi-landmark`<br>
**Coverage** 206 countries and territories, 3,724 destinations, 67,994 places and 11 language packs

## Database license

Travel Archive makes its licensable rights in this combined reference database available under the [Open Database License 1.0](licenses/ODbL-1.0.txt). The catalog contains information from OpenStreetMap. © OpenStreetMap contributors. [OpenStreetMap copyright and licensing](https://www.openstreetmap.org/copyright)

Third-party material retains the applicable upstream terms and attribution below. The catalog contains reference geography. The Travel Archive source code is licensed separately under MPL 2.0.

## Get the data

The repository contains the machine-readable SQLite files in [the release catalog directory](../../ios/Runner/GeoVNext/). Download its 12 `.db` files and 11 runtime JSON manifests, or obtain them together by downloading the repository archive. The [file inventory](catalog-files.tsv) identifies the exact files by byte size and SHA-256. Android ships the same database bytes in the seed and language packs.

Keep this notice, the license texts and the attribution index with redistributed copies of the catalog.

## Sources and credits

| Source | Material used and applicable terms |
| --- | --- |
| **OpenStreetMap contributors** | Place identities, coordinates and geographic names, selected from Geofabrik extracts used by the August 2026 catalog build. [ODbL 1.0](licenses/ODbL-1.0.txt) · [OpenStreetMap copyright](https://www.openstreetmap.org/copyright) · [Geofabrik extracts](https://download.geofabrik.de/) |
| **Overture Maps Foundation** | The [2026-07-22.0 release](https://docs.overturemaps.org/blog/2026/07/22/release-notes/) supplied Places and Divisions inputs. Places evidence includes Meta, Microsoft, BrightQuery and PinMeTo under [CDLA-Permissive-2.0](licenses/CDLA-Permissive-2.0.txt), Foursquare under [Apache-2.0](licenses/Apache-2.0.txt), and AllThePlaces under [CC0](https://creativecommons.org/publicdomain/zero/1.0/). Use the [Overture theme and source notices](https://docs.overturemaps.org/attribution/) for the applicable Divisions terms and attribution. |
| **Foursquare Labs, Inc.** | Foursquare OS Places material was transformed to the Overture schema and used in the catalog's place selection and reconciliation. [Foursquare notice](licenses/Foursquare-NOTICE.txt) · [Apache-2.0](licenses/Apache-2.0.txt) · [Overture Places attribution](https://docs.overturemaps.org/attribution/#places) |
| **Wikidata contributors** | Structured identifiers, coordinates, labels, and Wikipedia sitelinks from the August 5, 2026 Wikidata dump and subsequent identity review. [CC0 for structured data](https://www.wikidata.org/wiki/Wikidata:Licensing) |
| **Wikivoyage contributors** | Listed names and coordinates from the August 2026 multilingual indexes. Values were selected, normalized and used in catalog names and coordinates. The [source-page index](wikivoyage-attribution.tsv) credits the contributors through the archived page references. Wikimedia content remains subject to its applicable terms, including [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/) where applicable. [Wikimedia terms](https://foundation.wikimedia.org/wiki/Policy:Terms_of_Use/en#7._Licensing_of_Content) |
| **GeoNames** | Administrative labels and selected city names, feature codes and administrative memberships in the companion geographic TSV files. [GeoNames attribution and CC BY terms](https://www.geonames.org/export/) |
| **Natural Earth** | Coastline and administrative geometry in the companion Atlas assets. [Natural Earth public domain terms](https://www.naturalearthdata.com/about/terms-of-use/) |

## Changes made for Travel Archive

Travel Archive selected places by destination, reconciled duplicate identities, resolved coordinates and place names, and materialized a SQLite core and eleven locale databases with search indexes. The September revision adds Kız Kulesi as a landmark and adjusts the display order of nearby Istanbul entries. Earlier place coordinates and categories are unchanged.
