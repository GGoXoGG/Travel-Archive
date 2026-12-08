enum ContextualCountryRelationship { enclosed, neighboring }

/// Independent countries that are useful geographic context on a nearby
/// country's map. These links affect presentation only; they never change
/// country ownership, destination counts, visits, or memory relationships.
class ContextualCountryLink {
  final String hostCountryIso2;
  final String countryIso2;
  final ContextualCountryRelationship relationship;

  const ContextualCountryLink({
    required this.hostCountryIso2,
    required this.countryIso2,
    this.relationship = ContextualCountryRelationship.neighboring,
  });
}

abstract final class ContextualCountryCatalog {
  static const links = <ContextualCountryLink>[
    ContextualCountryLink(hostCountryIso2: 'ES', countryIso2: 'AD'),
    ContextualCountryLink(hostCountryIso2: 'FR', countryIso2: 'AD'),
    ContextualCountryLink(hostCountryIso2: 'SA', countryIso2: 'BH'),
    ContextualCountryLink(hostCountryIso2: 'QA', countryIso2: 'BH'),
    ContextualCountryLink(hostCountryIso2: 'CH', countryIso2: 'LI'),
    ContextualCountryLink(hostCountryIso2: 'AT', countryIso2: 'LI'),
    ContextualCountryLink(hostCountryIso2: 'FR', countryIso2: 'MC'),
    ContextualCountryLink(
      hostCountryIso2: 'IT',
      countryIso2: 'SM',
      relationship: ContextualCountryRelationship.enclosed,
    ),
    ContextualCountryLink(hostCountryIso2: 'MY', countryIso2: 'SG'),
    ContextualCountryLink(hostCountryIso2: 'ID', countryIso2: 'SG'),
    ContextualCountryLink(
      hostCountryIso2: 'IT',
      countryIso2: 'VA',
      relationship: ContextualCountryRelationship.enclosed,
    ),
  ];

  static List<ContextualCountryLink> forHost(String countryIso2) {
    final normalized = countryIso2.trim().toUpperCase();
    return links
        .where((link) => link.hostCountryIso2 == normalized)
        .toList(growable: false);
  }
}

enum ContextualCountryOpenKind { countryMap, cityMap }

class ContextualCountryOpenTarget {
  final ContextualCountryOpenKind kind;
  final String countryIso2;
  final String? destinationId;

  const ContextualCountryOpenTarget._({
    required this.kind,
    required this.countryIso2,
    this.destinationId,
  });
}

abstract final class ContextualCountryNavigation {
  static ContextualCountryOpenTarget resolve({
    required String countryIso2,
    required Iterable<String> destinationIds,
  }) {
    final normalizedCountry = countryIso2.trim().toUpperCase();
    final normalizedDestinations = destinationIds
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toList(growable: false);
    if (normalizedDestinations.length == 1) {
      return ContextualCountryOpenTarget._(
        kind: ContextualCountryOpenKind.cityMap,
        countryIso2: normalizedCountry,
        destinationId: normalizedDestinations.single,
      );
    }
    return ContextualCountryOpenTarget._(
      kind: ContextualCountryOpenKind.countryMap,
      countryIso2: normalizedCountry,
    );
  }
}
