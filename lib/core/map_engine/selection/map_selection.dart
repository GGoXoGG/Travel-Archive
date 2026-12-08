enum MapSelectedEntityKind {
  country,
  city,
  poi,
  cluster,
  memoryPlace,
  tripPlace,
  userPlace,
}

class MapSelectedEntity {
  final MapSelectedEntityKind kind;
  final String id;

  const MapSelectedEntity({required this.kind, required this.id});

  const MapSelectedEntity.country(String id)
    : this(kind: MapSelectedEntityKind.country, id: id);

  const MapSelectedEntity.city(String id)
    : this(kind: MapSelectedEntityKind.city, id: id);

  const MapSelectedEntity.poi(String id)
    : this(kind: MapSelectedEntityKind.poi, id: id);

  const MapSelectedEntity.cluster(String id)
    : this(kind: MapSelectedEntityKind.cluster, id: id);

  const MapSelectedEntity.memoryPlace(String id)
    : this(kind: MapSelectedEntityKind.memoryPlace, id: id);

  const MapSelectedEntity.tripPlace(String id)
    : this(kind: MapSelectedEntityKind.tripPlace, id: id);

  const MapSelectedEntity.userPlace(String id)
    : this(kind: MapSelectedEntityKind.userPlace, id: id);

  bool get isValid => id.trim().isNotEmpty;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'kind': kind.name,
    'id': id,
  };

  static MapSelectedEntity? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final rawKind = raw['kind'];
    final rawId = raw['id'];
    if (rawKind is! String || rawId is! String || rawId.trim().isEmpty) {
      return null;
    }
    MapSelectedEntityKind? kind;
    for (final candidate in MapSelectedEntityKind.values) {
      if (candidate.name == rawKind) {
        kind = candidate;
        break;
      }
    }
    if (kind == null) return null;
    return MapSelectedEntity(kind: kind, id: rawId.trim());
  }

  @override
  bool operator ==(Object other) =>
      other is MapSelectedEntity && other.kind == kind && other.id == id;

  @override
  int get hashCode => Object.hash(kind, id);
}
