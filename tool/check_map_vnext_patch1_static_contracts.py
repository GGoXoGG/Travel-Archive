#!/usr/bin/env python3
from pathlib import Path
import re
import sys
import hashlib

ROOT = Path(__file__).resolve().parents[1]
checks = []

def text(path):
    return (ROOT / path).read_text(encoding='utf-8')

def require(path, needle, label):
    checks.append((needle in text(path), label))

def forbid(path, needle, label):
    checks.append((needle not in text(path), label))

def require_count(path, pattern, expected, label):
    count = len(re.findall(pattern, text(path), flags=re.MULTILINE))
    checks.append((count == expected, f'{label} (expected={expected}, actual={count})'))

def require_region_sha256(path, start, end, expected, label):
    source = text(path)
    start_index = source.index(start)
    end_index = source.index(end, start_index)
    digest = hashlib.sha256(source[start_index:end_index].encode('utf-8')).hexdigest()
    checks.append((digest == expected, f'{label} (sha256={digest})'))

# Runtime/adapter ownership.
require('lib/core/map_engine/adapter/maplibre_adapter.dart', 'class MapLibreAdapter', 'MapLibre adapter boundary exists')
require('lib/core/map_engine/runtime/map_runtime.dart', 'class MapRuntimeLease', 'runtime lease identity exists')
require('lib/core/map_engine/runtime/map_runtime.dart', 'candidate.sceneGeneration == _sceneGeneration', 'scene generation stale guard exists')
require('lib/core/map_engine/runtime/map_runtime.dart', 'Future<T?> run<T>', 'serialized native command lane exists')
require('lib/core/map_engine/adapter/maplibre_adapter.dart', 'MapLibreAdapter scoped(bool Function() commandIsCurrent)', 'runtime can create lease-scoped adapter views')
require('lib/core/map_engine/runtime/map_runtime.dart', 'active.scoped(() => isCurrent(candidate))', 'runtime scopes every native adapter command to its current lease')
require('lib/core/map_engine/runtime/map_runtime.dart', '_desiredCameraSceneGeneration == _sceneGeneration', 'desired camera is bound to semantic scene generation')
require('lib/core/map_engine/runtime/map_runtime.dart', 'Future<bool> reconcileDesiredCamera', 'desired camera can reconcile after style reconstruction')
require('lib/core/map_engine/scene/persistent_map_host.dart', 'final MapRuntime runtime = MapRuntime();', 'persistent Country/City host owns one runtime')
require('lib/features/nearby/presentation/nearby_map_widget.dart', 'final MapRuntime _mapRuntime = MapRuntime();', 'Nearby owns a separate per-instance runtime')
forbid('lib/core/map_engine/camera/maplibre_camera_driver.dart', 'required mgl.MapLibreMapController controller', 'camera driver no longer accepts raw controller ownership')

# Country camera + composite readiness + bridge.
require('lib/features/country/presentation/country_map_screen.dart', '_mapHost.runtime.run<mgl.CameraPosition?>', 'Country bootstrap fit is routed through runtime')
require('lib/features/country/presentation/country_map_screen.dart', '_mapHost.runtime.markCameraCommitted(lease);', 'Country final camera commit is explicit')
require('lib/features/country/presentation/country_map_screen.dart', '_mapHost.runtime.markRequiredGraphReady(lease);', 'Country required graph readiness is explicit')
require('lib/features/country/presentation/country_map_screen.dart', '_mapHost.runtime.markFirstAppCommittedFrame(lease);', 'Country app-committed frame readiness is explicit')
require('lib/features/country/presentation/country_map_screen.dart', '_mapHost.runtime.readiness.sceneReady', 'Atlas reveal uses composite runtime readiness')
require('lib/features/country/presentation/country_map_screen.dart', '_mapHost.beginCityTransaction()', 'Country-to-City handoff has an explicit transaction')
require('lib/features/country/presentation/country_map_screen.dart', 'CityMapHandoff(', 'Country-to-City transition carries one semantic handoff')
forbid('lib/features/country/presentation/country_map_screen.dart', 'controller\n          .setStyle(MapStyleConfig.styleUrlFor(MapTheme.light))', 'Country retry no longer directly owns native style command')

# City reference/user/selection render ownership.
service = 'lib/core/map_engine/native_annotations/native_annotation_layer_service.dart'
require(service, "cityUserSourceId = 'memorymap-city-user-source'", 'City user/memory source is independent')
require(service, "citySelectedSourceId = 'memorymap-city-selected-source'", 'City selection source is independent')
require(service, 'Future<NativeAnnotationUpdateResult> updateCityChannels', 'annotation service applies City channels independently')
require(service, 'Future<NativeAnnotationUpdateResult> reconcileDesiredState', 'desired annotation graph can be reconciled after style lifecycle changes')
require(service, 'if (desired.sceneGeneration != sceneGeneration)', 'desired annotation graph cannot replay into a newer semantic scene')
require(service, 'clearCityDynamicChannels', 'Country can reconcile previously-installed City dynamic channels')
require(service, 'const NativeAnnotationUpdateResult.skippedStale()', 'annotation service exposes explicit stale completion')
require(service, 'class _GenerationGuardedNativeAnnotationLayerController', 'annotation source/layer mutations are generation-guarded at plugin boundary')
plan = 'lib/features/travel_place/presentation/map/travel_place_map_native_annotation_plan.dart'
require(plan, '.where((poi) => poi.isUserCreated)', 'City user channel contains only independently-rendered user-created POIs')
require(plan, 'updateTravelMapNativeSelectionChannel', 'selection-only planner exists')
require(plan, 'selectedFeatures: selectedFeatures', 'selection channel is explicit in native plan')
runtime = 'lib/features/travel_place/presentation/map/travel_place_map_native_runtime.dart'
require(runtime, 'NativeAnnotationLayerIds.cityUserSourceId', 'City diff gate tracks user source separately')
require(runtime, 'NativeAnnotationLayerIds.citySelectedSourceId', 'City diff gate tracks selected source separately')
require(runtime, '.updateCityChannels(', 'City native apply uses channelized service')
require(runtime, '.run<NativeAnnotationUpdateResult>(', 'City source/layer mutation executes inside MapRuntime lane')
require(runtime, 'if (result.isStale)', 'City stale annotation completion cannot satisfy readiness')
require('lib/features/country/presentation/country_map_screen.dart', '.run<NativeAnnotationUpdateResult>(', 'Country source/layer mutation executes inside MapRuntime lane')
require('lib/features/country/presentation/country_map_screen.dart', '!result.isStale', 'Country stale annotation completion cannot satisfy readiness')
require('lib/features/travel_place/presentation/map/travel_place_map_surface_runtime.dart', 'equivalentExceptSelection(nativePlanSignature)', 'A->B selection reuses base/reference plan')
forbid('lib/features/travel_place/presentation/map/travel_place_map_surface_runtime.dart', 'travelMapSelectableNativePois(', 'selected POI is never reinjected into City base/reference input')
require('lib/features/travel_place/presentation/map/travel_place_map_camera_runtime.dart', 'mapReconcileLocalStyleState(runtimeLease)', 'local/deep-link City reconciles desired state after style reconstruction')

# Composite readiness is not generic MapLibre idle.
require('lib/features/nearby/presentation/nearby_map_widget.dart', 'markMapIdle(promoteFirstStableFrame: false)', 'Nearby idle is telemetry only')
require('lib/features/nearby/presentation/nearby_map_widget.dart', '_mapRuntime.markRequiredGraphReady(lease);', 'Nearby graph readiness is explicit')
require('lib/features/nearby/presentation/nearby_map_widget.dart', '_mapRuntime.markCameraCommitted(lease);', 'Nearby camera readiness is explicit')
require('lib/features/nearby/presentation/nearby_map_widget.dart', '_mapRuntime.markFirstAppCommittedFrame(lease);', 'Nearby app-committed frame is explicit')
require('lib/core/map_engine/native_annotations/native_cluster_layer_service.dart', 'class _GenerationGuardedNativeClusterLayerController', 'Nearby source/layer mutations are generation-guarded at plugin boundary')
require('lib/features/nearby/presentation/nearby_map_widget.dart', 'isGenerationCurrent: () => _mapRuntime.isCurrent(lease)', 'Nearby cluster graph is scoped to the runtime scene lease')

# Raw surface commands are forbidden. Discovery projection/rendered-feature
# fallbacks are now lease-scoped MapRuntime/MapLibreAdapter queries.
raw_pattern = r'controller\.(?:moveCamera|animateCamera|easeCamera|queryCameraPosition|queryRenderedFeatures|queryRenderedFeaturesInRect|querySourceFeatures|toScreenLocation|updateContentInsets|setLayerVisibility|setStyle|addCircles|removeCircles)\b'
require_count('lib/features/country/presentation/country_map_screen.dart', raw_pattern, 0, 'Country has no direct native controller command')
require_count('lib/features/travel_place/presentation/map/travel_place_map_interactions.dart', raw_pattern, 0, 'City has no direct native controller command')
require_count('lib/features/nearby/presentation/nearby_map_widget.dart', raw_pattern, 0, 'Nearby has no direct native controller command')
require('lib/features/travel_place/application/travel_map_poi_discovery.dart', 'required MapRuntime runtime', 'POI discovery requires runtime ownership')
require('lib/features/travel_place/application/travel_map_poi_discovery.dart', 'runtime.run<', 'POI discovery fallback is lease-scoped')

for rel in [
    'lib/features/travel_place/presentation/map/travel_place_map_camera_runtime.dart',
    'lib/features/travel_place/presentation/map/travel_place_map_lifecycle_runtime.dart',
    'lib/features/travel_place/presentation/map/travel_place_map_tap_runtime.dart',
    'lib/features/travel_place/presentation/map/travel_place_map_actions.dart',
]:
    require_count(rel, raw_pattern, 0, f'{Path(rel).name} has no competing raw native command')

failed = [label for ok, label in checks if not ok]
for ok, label in checks:
    print(('PASS' if ok else 'FAIL') + ': ' + label)
if failed:
    print(f'\n{len(failed)} static contract(s) failed.', file=sys.stderr)
    sys.exit(1)
print(f'\nMap VNext Patch 1 static contracts PASS ({len(checks)} checks)')
