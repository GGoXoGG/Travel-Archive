import 'dart:convert';

/// Durable, user-visible provenance for a Travel Book.
///
/// A book can be sourced from a Trip, a date range, a country/destination or
/// an explicit memory selection. Only real memories are persisted in the
/// project selection table; no synthetic or hidden Trip is created.
enum TravelBookSourceKind { trip, dateRange, place, selectedMemories }

class TravelBookSourceSpec {
  static const int currentVersion = 1;

  final int version;
  final TravelBookSourceKind kind;
  final String title;
  final String? tripId;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? countryId;
  final String? placeId;
  final Set<String> memoryIds;

  const TravelBookSourceSpec._({
    this.version = currentVersion,
    required this.kind,
    required this.title,
    this.tripId,
    this.startDate,
    this.endDate,
    this.countryId,
    this.placeId,
    this.memoryIds = const <String>{},
  });

  const TravelBookSourceSpec.trip({required String tripId, String title = ''})
    : this._(kind: TravelBookSourceKind.trip, title: title, tripId: tripId);

  const TravelBookSourceSpec.dateRange({
    required DateTime startDate,
    required DateTime endDate,
    required String title,
  }) : this._(
         kind: TravelBookSourceKind.dateRange,
         title: title,
         startDate: startDate,
         endDate: endDate,
       );

  const TravelBookSourceSpec.place({
    required String title,
    String? countryId,
    String? placeId,
  }) : this._(
         kind: TravelBookSourceKind.place,
         title: title,
         countryId: countryId,
         placeId: placeId,
       );

  const TravelBookSourceSpec.selectedMemories({
    required Set<String> memoryIds,
    required String title,
  }) : this._(
         kind: TravelBookSourceKind.selectedMemories,
         title: title,
         memoryIds: memoryIds,
       );

  bool get isTrip => kind == TravelBookSourceKind.trip;

  TravelBookSourceSpec normalized() {
    final normalizedTitle = title.trim();
    final normalizedTripId = tripId?.trim();
    final normalizedCountryId = countryId?.trim();
    final normalizedPlaceId = placeId?.trim();
    final normalizedMemoryIds = memoryIds
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet();

    switch (kind) {
      case TravelBookSourceKind.trip:
        if (normalizedTripId == null || normalizedTripId.isEmpty) {
          throw const FormatException('Travel Book trip source is missing.');
        }
        break;
      case TravelBookSourceKind.dateRange:
        if (startDate == null || endDate == null) {
          throw const FormatException('Travel Book date range is incomplete.');
        }
        if (endDate!.isBefore(startDate!)) {
          throw const FormatException('Travel Book date range is reversed.');
        }
        break;
      case TravelBookSourceKind.place:
        if ((normalizedCountryId == null || normalizedCountryId.isEmpty) &&
            (normalizedPlaceId == null || normalizedPlaceId.isEmpty)) {
          throw const FormatException('Travel Book place source is missing.');
        }
        break;
      case TravelBookSourceKind.selectedMemories:
        if (normalizedMemoryIds.isEmpty) {
          throw const FormatException(
            'Travel Book memory selection cannot be empty.',
          );
        }
        break;
    }

    return TravelBookSourceSpec._(
      version: currentVersion,
      kind: kind,
      title: normalizedTitle,
      tripId: normalizedTripId,
      startDate: startDate,
      endDate: endDate,
      countryId: normalizedCountryId,
      placeId: normalizedPlaceId,
      memoryIds: normalizedMemoryIds,
    );
  }

  Map<String, Object?> toJson() {
    final spec = normalized();
    return <String, Object?>{
      'version': currentVersion,
      'kind': spec.kind.name,
      'title': spec.title,
      if (spec.tripId != null) 'tripId': spec.tripId,
      if (spec.startDate != null)
        'startDate': spec.startDate!.toUtc().toIso8601String(),
      if (spec.endDate != null)
        'endDate': spec.endDate!.toUtc().toIso8601String(),
      if (spec.countryId != null) 'countryId': spec.countryId,
      if (spec.placeId != null) 'placeId': spec.placeId,
      if (spec.memoryIds.isNotEmpty)
        'memoryIds': spec.memoryIds.toList(growable: false)..sort(),
    };
  }

  String toJsonString() => jsonEncode(toJson());

  factory TravelBookSourceSpec.fromJson(Map<String, Object?> json) {
    final rawVersion = json['version'];
    final version = rawVersion is int ? rawVersion : 1;
    if (version < 1 || version > currentVersion) {
      throw FormatException('Unsupported Travel Book source version: $version');
    }
    final kindName = json['kind'] as String?;
    final kind = TravelBookSourceKind.values.firstWhere(
      (value) => value.name == kindName,
      orElse: () => throw FormatException(
        'Unsupported Travel Book source kind: $kindName',
      ),
    );
    final rawMemoryIds = json['memoryIds'];
    final memoryIds = rawMemoryIds is List
        ? rawMemoryIds.whereType<String>().toSet()
        : const <String>{};
    return TravelBookSourceSpec._(
      version: version,
      kind: kind,
      title: json['title'] as String? ?? '',
      tripId: json['tripId'] as String?,
      startDate: _tryDate(json['startDate']),
      endDate: _tryDate(json['endDate']),
      countryId: json['countryId'] as String?,
      placeId: json['placeId'] as String?,
      memoryIds: memoryIds,
    ).normalized();
  }

  factory TravelBookSourceSpec.fromJsonString(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid Travel Book source payload.');
    }
    return TravelBookSourceSpec.fromJson(decoded);
  }

  static DateTime? _tryDate(Object? value) {
    if (value is! String || value.trim().isEmpty) return null;
    return DateTime.tryParse(value)?.toLocal();
  }
}
