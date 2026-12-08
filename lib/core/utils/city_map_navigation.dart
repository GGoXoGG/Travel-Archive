import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import 'city_map_handoff.dart';
import 'city_surface_v2_debug.dart';

/// Centralised city-map navigation helper.
///
/// When the user is already on a city map route
/// (`/country/:id/destination/:destinationId/map`), opening another
/// destination replaces the
/// current route instead of pushing on top of it. This prevents stacking
/// multiple [TravelPlaceMapScreen] instances and the associated provider /
/// controller leak that degrades performance after repeated destination changes.
///
/// When the user enters the first destination map from a different screen (country
/// map, search, home, etc.) a normal push is used so that the back button
/// returns to the previous screen.
class CityMapNavigation {
  CityMapNavigation._();

  static String location({
    required String countryId,
    required String destinationId,
    String? initialPoiId,
  }) {
    final basePath =
        '/country/${Uri.encodeComponent(countryId)}/destination/'
        '${Uri.encodeComponent(destinationId)}/map';
    final normalizedPoiId = initialPoiId?.trim();
    return normalizedPoiId == null || normalizedPoiId.isEmpty
        ? basePath
        : '$basePath?${Uri(queryParameters: {'poiId': normalizedPoiId}).query}';
  }

  /// Navigate to a destination-map screen for [destinationId] in [countryId].
  ///
  /// * First entry (not currently on a destination map) → `context.push`
  /// * Already on a destination map → `context.pushReplacement`
  static Future<void> open(
    BuildContext context, {
    required String countryId,
    required String destinationId,
    String? initialPoiId,
    CityMapHandoff? handoff,
  }) {
    // A country-originated handoff cannot use a transparent pushed route:
    // Android still offstages the underlying platform map and shows black.
    if (handoff != null) {
      citySurfaceV2Log(
        'cityMapNav open countryId=$countryId destinationId=$destinationId '
        'onCityMap=false method=in-place-overlay',
      );
      CityMapOverlayController.instance.show(
        CityMapOverlayRequest(
          countryId: countryId,
          placeId: destinationId,
          handoff: handoff,
        ),
      );
      return handoff.sceneCommit.completed;
    }

    final path = location(
      countryId: countryId,
      destinationId: destinationId,
      initialPoiId: initialPoiId,
    );
    final onCityMap = isCurrentRouteCityMap();

    citySurfaceV2Log(
      'cityMapNav open countryId=$countryId destinationId=$destinationId '
      'onCityMap=$onCityMap method=${onCityMap ? "pushReplacement" : "push"}',
    );

    if (onCityMap) {
      context.pushReplacement(path, extra: handoff);
    } else {
      unawaited(context.push(path, extra: handoff));
    }

    return Future<void>.value();
  }

  /// Returns `true` when the current GoRouter location is a destination-map route.
  static bool isCurrentRouteCityMap() {
    final lastMatch =
        routerProvider.routerDelegate.currentConfiguration.lastOrNull;
    if (lastMatch == null) return false;
    final uri = Uri.parse(lastMatch.matchedLocation);
    final segments = uri.pathSegments;
    // Expected pattern: country / :id / destination / :destinationId / map
    if (segments.length != 5) return false;
    return segments[0] == 'country' &&
        segments[2] == 'destination' &&
        segments[4] == 'map';
  }
}
