# Immutable first-public-release V1 fixture

Captured 2026-09-25 from the working-tree AppDatabase **before** compatibility implementation. No real users exist yet; preserve this candidate as the first public data contract. Contains no personal data or secret.

- `schema.json`: exact sqlite_master DDL for every runtime table and explicit index, plus schemaVersion.
- `schema.sha256`: immutable snapshot checksum; changing both is not an accepted way to fix a schema test.
- `user_graph.json`: synthetic UUID-linked historical graph; `@ROOT@` is a test-only media-root placeholder.

Run `flutter test --no-pub test/online_compatibility_foundation_test.dart`.

The seeded migration test uses raw sqlite3 to create historical V1, then current AppDatabase to open/migrate it. It validates full schema equality against a fresh install, foreign keys, integrity and historical values. A future version must preserve this fixture and add its own migration cases/snapshot. See `docs/online_compatibility/CONTRACT.md` for old-backup upgrade requirements.
