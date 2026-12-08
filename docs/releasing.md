# Validate a source release

Start from a clean Git checkout. Follow the [build guide](building.md) to install dependencies and verify the included store catalog. Record the Git tag, locked toolchain version, and the catalog revision used for verification.

## Check the package

- Run the format, analysis, localization, catalog and test checks from the [quality workflow](../.github/workflows/quality.yml).
- Run the credential and source hygiene checks against the files in Git. Review notices when adding a dependency, changing a provider, or adding an image or dataset. [Third-party notices](../THIRD_PARTY_NOTICES.md)
- Check that the README commands work from a new checkout with the same Flutter version. Exercise geographical search with the full catalog, photo import, Travel Book export, and backup and restore.

## Verify Android and iOS

The workflow builds Android debug and standalone release APKs and uses an emulator for the native startup and CJK font checks. Run on a physical Android device for real photo library, map and file-sharing behavior. On macOS, verify both an iOS simulator build and the device release configuration. Use an iPhone to check photo permissions, CJK on-demand fonts, and native file sharing.

Store builds use the maintainer's own signing and release configuration. Keep passwords, certificates and signing files outside the repository. Artifact and store releases can be linked from the source release when they correspond to the same code.

## Publish geographic data

Before publishing the full catalog, verify both platform copies against the release manifests and publish the corresponding source-access information and notices. [Geographic data and attribution](data-sources.md)
