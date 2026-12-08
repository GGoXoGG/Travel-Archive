import '../../../core/database/app_database.dart';
import 'poi_display.dart';
import 'poi_surface_policy.dart';

class PlaceMapViewState {
  final TravelDestination? place;
  final List<PoiDisplay> pois;
  final List<PoiDisplay> surfacePois;
  final List<PoiDisplay> filteredPois;
  final List<PoiDisplay> visiblePois;
  final Map<String, String> localizedNames;
  final PlaceMapFilterState filter;
  final bool isLoading;
  final bool isNotFound;

  const PlaceMapViewState({
    required this.place,
    required this.pois,
    required this.surfacePois,
    required this.filteredPois,
    required this.visiblePois,
    required this.localizedNames,
    required this.filter,
    this.isLoading = false,
    this.isNotFound = false,
  });

  factory PlaceMapViewState.notFound({required PlaceMapFilterState filter}) {
    return PlaceMapViewState(
      place: null,
      pois: const <PoiDisplay>[],
      surfacePois: const <PoiDisplay>[],
      filteredPois: const <PoiDisplay>[],
      visiblePois: const <PoiDisplay>[],
      localizedNames: const <String, String>{},
      filter: filter,
      isNotFound: true,
    );
  }

  PlaceMapViewState copyWith({
    TravelDestination? place,
    bool clearPlace = false,
    List<PoiDisplay>? pois,
    List<PoiDisplay>? surfacePois,
    List<PoiDisplay>? filteredPois,
    List<PoiDisplay>? visiblePois,
    Map<String, String>? localizedNames,
    PlaceMapFilterState? filter,
    bool? isLoading,
    bool? isNotFound,
  }) => PlaceMapViewState(
    place: clearPlace ? null : place ?? this.place,
    pois: pois ?? this.pois,
    surfacePois: surfacePois ?? this.surfacePois,
    filteredPois: filteredPois ?? this.filteredPois,
    visiblePois: visiblePois ?? this.visiblePois,
    localizedNames: localizedNames ?? this.localizedNames,
    filter: filter ?? this.filter,
    isLoading: isLoading ?? this.isLoading,
    isNotFound: isNotFound ?? this.isNotFound,
  );
}
