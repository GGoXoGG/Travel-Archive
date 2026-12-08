enum MapEngineMode {
  country,
  city,
  nearby,
  travelPlace;

  String get debugName {
    switch (this) {
      case MapEngineMode.country:
        return 'country';
      case MapEngineMode.city:
        return 'city';
      case MapEngineMode.nearby:
        return 'nearby';
      case MapEngineMode.travelPlace:
        return 'travelPlace';
    }
  }

  bool get isCountry => this == MapEngineMode.country;
  bool get isCity => this == MapEngineMode.city;
  bool get isNearby => this == MapEngineMode.nearby;
  bool get isTravelPlace => this == MapEngineMode.travelPlace;
}
