# Contributing to Travel Archive

[Set up the app](../docs/building.md) and follow the [architecture overview](../docs/architecture.md) to find the relevant code. For a substantial change, open an issue with the user-facing problem and the behavior you propose.

## Code and tests

- Keep changes focused and run the tests for the behavior you change. Add a regression test when an existing test would miss the issue.
- Preserve stored IDs, backup formats, and migrations when editing how the app persists user data.
- Put user-facing strings in `lib/l10n/app_*.arb` and keep keys and ICU placeholders aligned across locales. Run `flutter gen-l10n` after changes.
- Explain constraints or tradeoffs in comments where the code alone cannot convey them. Use names that someone new to the project can find in the code.
- Use test-generated memories and sample assets in issues, tests, and screenshots. Remove personal information from logs before sharing them.
- When adding a dependency, dataset, font, or image, include its version or source, license, and attribution in the relevant notices. For tile and API changes, document the provider's usage terms where they affect the code.

```sh
dart format --output=none --set-exit-if-changed lib test tool integration_test test_driver
flutter analyze --no-pub
flutter test --no-pub --concurrency=2
```

## Pull requests

Describe the behavior change, the platforms you checked, and how you verified it. Include screenshots for UI changes and identify any new or changed dependencies or asset sources. By submitting a contribution, you agree to make it available under the license that applies to the affected code.

For releases, follow the [source release checks](../docs/releasing.md).
