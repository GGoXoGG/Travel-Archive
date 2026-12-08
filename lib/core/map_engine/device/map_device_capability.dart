class MapDeviceCapabilityProfile {
  final bool reduceMotion;
  final bool lowMemory;
  final bool lowPower;
  final double? refreshRate;

  const MapDeviceCapabilityProfile({
    this.reduceMotion = false,
    this.lowMemory = false,
    this.lowPower = false,
    this.refreshRate,
  });

  const MapDeviceCapabilityProfile.fromEnvironment({
    required bool reduceMotion,
    required bool lowMemory,
    required bool lowPower,
    double? refreshRateHz,
  }) : this(
         reduceMotion: reduceMotion,
         lowMemory: lowMemory,
         lowPower: lowPower,
         refreshRate: refreshRateHz,
       );

  bool get allowThreeDimensionalBuildings =>
      !reduceMotion && !lowMemory && !lowPower;

  bool get allowThreeDimensional => allowThreeDimensionalBuildings;

  bool get useSparseLabels => lowMemory || lowPower;

  int? get recommendedMaximumFps {
    if (lowPower || lowMemory) return 30;
    final rate = refreshRate;
    if (rate == null || !rate.isFinite || rate <= 0) return null;
    if (rate >= 115) return 120;
    if (rate >= 85) return 90;
    return 60;
  }

  int? get maximumFps => recommendedMaximumFps;
}
