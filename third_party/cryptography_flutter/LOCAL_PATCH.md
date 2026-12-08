# Local Android build integration

Source: https://pub.dev/packages/cryptography_flutter/versions/2.3.4
Upstream: https://github.com/dint-dev/cryptography
Upstream archive SHA-256:
`d1c7e7a31a072d63b27ce0537b89868f9bda9188f2b1651ae728a295762921d4`

Runtime directories (`lib`, `android/src`, `ios`, `macos`), LICENSE, README
and upstream changelog are preserved unchanged from version 2.3.4.
The example application and upstream analysis configuration are not vendored.

Local changes:

- Android build: AGP 9.1.0 with built-in Kotlin, no separate Kotlin Gradle
  Plugin, and typed JVM 17 compiler options. No cryptographic code changed.
- Package metadata: unpublished local dependency; Flutter >=3.47 and Dart
  >=3.13 required. Removed the upstream monorepo-only sibling path override.
- The host retains `android.newDsl=false` independently of built-in Kotlin.

Do not patch the global pub cache. Once an upstream version supports this
configuration, replace the root path dependency with that hosted version,
verify encrypted-backup compatibility and debug/release builds, then remove
this local copy. Retain the upstream license in any redistribution.
