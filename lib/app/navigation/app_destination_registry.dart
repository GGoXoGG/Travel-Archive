import 'package:flutter/foundation.dart';

enum AppPresentationFamily {
  rootEditorial,
  archiveCollection,
  entityDetail,
  editorialGuide,
  immersiveMap,
  utility,
  search,
  form,
  wizard,
  viewer,
  workspace,
  standalone,
  redirect,
}

enum AppShellVisibility { visible, hidden, notApplicable }

/// Runtime counterpart of the reviewed destination-registry checkpoint.
///
/// It is deliberately independent of screen/widget classes: route ontology,
/// canonical parentage and direct-link recovery are product facts.
@immutable
class AppDestinationDefinition {
  final String id;
  final String pattern;
  final AppPresentationFamily family;
  final String? canonicalParentPattern;
  final AppShellVisibility shellVisibility;

  const AppDestinationDefinition({
    required this.id,
    required this.pattern,
    required this.family,
    required this.canonicalParentPattern,
    required this.shellVisibility,
  });

  Map<String, String>? match(String path) {
    final actual = Uri(path: path).pathSegments;
    final expected = Uri(path: pattern).pathSegments;
    if (actual.length != expected.length) return null;
    final parameters = <String, String>{};
    for (var index = 0; index < expected.length; index++) {
      final segment = expected[index];
      if (segment.startsWith(':')) {
        parameters[segment.substring(1)] = actual[index];
      } else if (segment != actual[index]) {
        return null;
      }
    }
    return parameters;
  }

  String? canonicalParentFor(String path) {
    final parent = canonicalParentPattern;
    if (parent == null) return null;
    final parameters = match(path);
    if (parameters == null) return null;
    return parent.replaceAllMapped(
      RegExp(r':([A-Za-z][A-Za-z0-9]*)'),
      (match) => parameters[match.group(1)] ?? match.group(0)!,
    );
  }
}

abstract final class AppDestinationRegistry {
  static const definitions = <AppDestinationDefinition>[
    AppDestinationDefinition(
      id: 'first-memory',
      pattern: '/first-memory',
      family: AppPresentationFamily.standalone,
      canonicalParentPattern: '/home',
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'onboarding',
      pattern: '/onboarding',
      family: AppPresentationFamily.standalone,
      canonicalParentPattern: null,
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'home',
      pattern: '/home',
      family: AppPresentationFamily.rootEditorial,
      canonicalParentPattern: null,
      shellVisibility: AppShellVisibility.visible,
    ),
    AppDestinationDefinition(
      id: 'atlas',
      pattern: '/globe',
      family: AppPresentationFamily.immersiveMap,
      canonicalParentPattern: null,
      shellVisibility: AppShellVisibility.visible,
    ),
    AppDestinationDefinition(
      id: 'archive',
      pattern: '/memories',
      family: AppPresentationFamily.rootEditorial,
      canonicalParentPattern: null,
      shellVisibility: AppShellVisibility.visible,
    ),
    AppDestinationDefinition(
      id: 'nearby',
      pattern: '/nearby',
      family: AppPresentationFamily.immersiveMap,
      canonicalParentPattern: null,
      shellVisibility: AppShellVisibility.visible,
    ),
    AppDestinationDefinition(
      id: 'stats',
      pattern: '/stats',
      family: AppPresentationFamily.archiveCollection,
      canonicalParentPattern: '/memories',
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'search',
      pattern: '/search',
      family: AppPresentationFamily.search,
      canonicalParentPattern: '/home',
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'country_map',
      pattern: '/country/:id/map',
      family: AppPresentationFamily.immersiveMap,
      canonicalParentPattern: '/country/:id',
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'country_guide',
      pattern: '/country/:id/info',
      family: AppPresentationFamily.editorialGuide,
      canonicalParentPattern: '/country/:id',
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'country',
      pattern: '/country/:id',
      family: AppPresentationFamily.entityDetail,
      canonicalParentPattern: '/globe',
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'destination_map',
      pattern: '/country/:id/destination/:destinationId/map',
      family: AppPresentationFamily.immersiveMap,
      canonicalParentPattern: '/country/:id/destination/:destinationId',
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'destination_guide',
      pattern: '/country/:id/destination/:destinationId/info',
      family: AppPresentationFamily.editorialGuide,
      canonicalParentPattern: '/country/:id/destination/:destinationId',
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'destination',
      pattern: '/country/:id/destination/:destinationId',
      family: AppPresentationFamily.entityDetail,
      canonicalParentPattern: '/country/:id',
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'poi',
      pattern: '/poi/:id',
      family: AppPresentationFamily.entityDetail,
      canonicalParentPattern: '/globe',
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'memory',
      pattern: '/memory/:id',
      family: AppPresentationFamily.entityDetail,
      canonicalParentPattern: '/feed',
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'memory_edit',
      pattern: '/memory/:id/edit',
      family: AppPresentationFamily.form,
      canonicalParentPattern: '/memory/:id',
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'poi_memory_new',
      pattern: '/poi/:poiId/memory/new',
      family: AppPresentationFamily.form,
      canonicalParentPattern: '/poi/:poiId',
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'poi_memory_quick',
      pattern: '/poi/:poiId/memory/quick',
      family: AppPresentationFamily.form,
      canonicalParentPattern: '/poi/:poiId',
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'destination_memory_quick',
      pattern: '/destination/:destinationId/memory/quick',
      family: AppPresentationFamily.form,
      canonicalParentPattern: '/globe',
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'destination_memory_new',
      pattern: '/destination/:destinationId/memory/new',
      family: AppPresentationFamily.form,
      canonicalParentPattern: '/globe',
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'create_memory',
      pattern: '/create-memory',
      family: AppPresentationFamily.form,
      canonicalParentPattern: '/home',
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'quick_memory',
      pattern: '/quick-memory',
      family: AppPresentationFamily.redirect,
      canonicalParentPattern: '/create-memory',
      shellVisibility: AppShellVisibility.notApplicable,
    ),
    AppDestinationDefinition(
      id: 'add_poi',
      pattern: '/destination/:destinationId/poi/new',
      family: AppPresentationFamily.form,
      canonicalParentPattern: '/globe',
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'settings',
      pattern: '/settings',
      family: AppPresentationFamily.utility,
      canonicalParentPattern: '/home',
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'about',
      pattern: '/about',
      family: AppPresentationFamily.utility,
      canonicalParentPattern: '/settings',
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'trash',
      pattern: '/trash',
      family: AppPresentationFamily.utility,
      canonicalParentPattern: '/settings',
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'offline_maps',
      pattern: '/offline-maps',
      family: AppPresentationFamily.utility,
      canonicalParentPattern: '/settings',
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'on_this_day',
      pattern: '/on-this-day',
      family: AppPresentationFamily.entityDetail,
      canonicalParentPattern: '/home',
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'feed',
      pattern: '/feed',
      family: AppPresentationFamily.archiveCollection,
      canonicalParentPattern: '/memories',
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'trips',
      pattern: '/trips',
      family: AppPresentationFamily.archiveCollection,
      canonicalParentPattern: '/memories',
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'trip',
      pattern: '/trip/:tripId',
      family: AppPresentationFamily.entityDetail,
      canonicalParentPattern: '/trips',
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'trip_book',
      pattern: '/trip/:tripId/book',
      family: AppPresentationFamily.wizard,
      canonicalParentPattern: '/trip/:tripId',
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'travel_books',
      pattern: '/travel-books',
      family: AppPresentationFamily.archiveCollection,
      canonicalParentPattern: '/memories',
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'travel_book_new',
      pattern: '/travel-book/new',
      family: AppPresentationFamily.wizard,
      canonicalParentPattern: '/travel-books',
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'travel_book_configure',
      pattern: '/travel-book/new/configure',
      family: AppPresentationFamily.wizard,
      canonicalParentPattern: '/travel-book/new',
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'travel_book_editor',
      pattern: '/travel-book/projects/:projectId',
      family: AppPresentationFamily.workspace,
      canonicalParentPattern: '/travel-books',
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'gallery',
      pattern: '/gallery',
      family: AppPresentationFamily.archiveCollection,
      canonicalParentPattern: '/memories',
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'gallery_view',
      pattern: '/gallery/view',
      family: AppPresentationFamily.viewer,
      canonicalParentPattern: '/gallery',
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'photos',
      pattern: '/photos',
      family: AppPresentationFamily.redirect,
      canonicalParentPattern: '/gallery',
      shellVisibility: AppShellVisibility.notApplicable,
    ),
    AppDestinationDefinition(
      id: 'places',
      pattern: '/places',
      family: AppPresentationFamily.archiveCollection,
      canonicalParentPattern: '/stats',
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'destinations',
      pattern: '/destinations',
      family: AppPresentationFamily.archiveCollection,
      canonicalParentPattern: '/stats',
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'countries',
      pattern: '/countries',
      family: AppPresentationFamily.archiveCollection,
      canonicalParentPattern: '/stats',
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'backup',
      pattern: '/backup',
      family: AppPresentationFamily.utility,
      canonicalParentPattern: '/settings',
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'import',
      pattern: '/import',
      family: AppPresentationFamily.wizard,
      canonicalParentPattern: '/home',
      shellVisibility: AppShellVisibility.hidden,
    ),
    AppDestinationDefinition(
      id: 'share_map',
      pattern: '/share-map',
      family: AppPresentationFamily.viewer,
      canonicalParentPattern: '/stats',
      shellVisibility: AppShellVisibility.hidden,
    ),
  ];

  static AppDestinationDefinition? resolve(String path) {
    for (final definition in definitions) {
      if (definition.match(path) != null) return definition;
    }
    return null;
  }

  static String? canonicalFallbackFor(String path) =>
      resolve(path)?.canonicalParentFor(path);
}
