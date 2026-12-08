import '../application/country_surface_models.dart';

class DestinationCluster {
  final String id;
  final String countryCode;
  final String label;
  final double lat;
  final double lon;
  final SurfaceBounds bounds;
  final int priority;
  final List<int> memberGeonameIds;

  const DestinationCluster({
    required this.id,
    required this.countryCode,
    required this.label,
    required this.lat,
    required this.lon,
    required this.bounds,
    required this.priority,
    required this.memberGeonameIds,
  });

  factory DestinationCluster.fromTsvColumns(List<String> columns) {
    if (columns.length < 11) {
      throw FormatException(
        'Expected 11 columns for destination cluster, got ${columns.length}.',
      );
    }

    final memberGeonameIds = columns[10]
        .split(',')
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .map(int.parse)
        .toList(growable: false);

    return DestinationCluster(
      id: columns[0].trim(),
      countryCode: columns[1].trim().toUpperCase(),
      label: columns[2].trim(),
      lat: double.parse(columns[3].trim()),
      lon: double.parse(columns[4].trim()),
      bounds: SurfaceBounds(
        minLat: double.parse(columns[5].trim()),
        minLon: double.parse(columns[6].trim()),
        maxLat: double.parse(columns[7].trim()),
        maxLon: double.parse(columns[8].trim()),
      ),
      priority: int.parse(columns[9].trim()),
      memberGeonameIds: memberGeonameIds,
    );
  }
}
