/// Regression boundary for retired design-token aliases.
///
/// `AppColorTokens` is the sole authoritative color system. The old alias
/// layer was removed after its remaining production consumers migrated. The
/// contract test keeps the allowlist empty so it cannot silently return.
abstract final class LegacyTokenPolicy {
  static const retiredAliasConsumerAllowlist = <String>{};

  static const removalCondition =
      'Any new alias requires an explicit migration plan and visual regression review.';
}
