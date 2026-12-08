# Travel Archive catalog research

This directory contains the V3 catalog research pipeline for acquiring reviewed
source data and allocating canonical geographic IDs. Use the
[app build guide](../../docs/building.md) to stage a catalog for Android or iOS.

## Safety boundary

- The builder operates only in an explicit workspace outside the repository.
- The pilot profile caps the workspace at 10 GiB and reserves 1 GiB of free
  volume space. Partition planning also accounts for the proposed input size.
- It never mirrors planet-scale inputs locally. Acquisition is partitioned by
  country and Destination bucket.
- The canonical registry, allocation ledger, source manifests and review
  decisions are preserved; only verified temporary stages may be cleaned.
- A release build must run in the locked V3 OCI environment. Local Python is
  for source-level tests and development checks only.

## Set up a workspace

Workspace initialization verifies storage capacity, creates a resumable
directory structure, and records the pilot scope. Acquisition requires an
approved frozen-source descriptor. The intake plan is stored in
`config/pilot_source_plan.json`.

Foursquare's portal token is read only from `MM_FSQ_PORTAL_TOKEN` in the
builder process. It is never serialized, logged, included in a source
manifest, or shipped to the app. The verified OS Places Iceberg REST endpoint
is kept in the builder adapter; the selected dataset's warehouse is discovered
only in the authenticated Portal session. The builder never guesses either a
warehouse name or authentication syntax.

```text
python3 -m mm_catalog check-disk --workspace /absolute/catalog-workspace \
  --profile config/low_disk.json
python3 -m mm_catalog init-workspace --workspace /absolute/catalog-workspace \
  --profile config/low_disk.json --pilot config/pilot_tr_plus_9.json
```

The Turkey-plus-nine file defines test destinations for the pipeline. Canonical
IDs are allocated after a destination passes scope, geometry, source and
quality checks.

The Foursquare operation is category-first and Destination-bounded. The
frozen `categories_os` snapshot produces exactly 26 hard-include leaf
categories and 34 conditional leaf categories; 1,079 review categories are
never bulk-scanned. After a Destination geometry passes review, the first
projection contains only its FSQ ID, category IDs and coordinates plus the
country filter; `date_closed` is filter-only. Names and other enrichment
fields are read only after candidate admission and external rescue evidence.
`config/pilot_destination_scope_queue.json` prevents a candidate scan while
boundary evidence is still pending.

The destination scope for Istanbul and Cappadocia is stored in
`config/pilot_destination_scope_ledger_v1.json`. It separates
Istanbul's full province membership from scoring priority areas, and separates
Cappadocia's editorial tourism MultiPolygon from the legal management boundary
and UNESCO component evidence. Neither record carries a geometry hash yet, so
neither can unlock an FSQ POI scan.

The FSQ file worklist uses only Iceberg `DATA` entries with `status='ADDED'`
in the frozen snapshot. Deleted entries are retained only in the manifest's
entry summary, never re-ingested as active data.
