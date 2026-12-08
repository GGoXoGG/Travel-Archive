#!/usr/bin/env python3
from pathlib import Path
import re, sys
ROOT = Path(__file__).resolve().parents[1]
LIB = ROOT / 'lib'
TEST = ROOT / 'test'

forbidden_files = [
    'lib/core/services/ref_db_service.dart',
    'lib/core/services/ref_db_runtime.dart',
    'lib/core/services/geonames_service.dart',
    'lib/core/services/opentripmap_service.dart',
    'lib/core/services/nearby_poi_service.dart',
    'lib/core/services/city_poi_ingestion_service.dart',
    'bundled_ref_db/ref.db',
    'bundled_ref_db/ref_manifest.json',
]
issues=[]
for rel in forbidden_files:
    if (ROOT/rel).exists(): issues.append(f'legacy file still exists: {rel}')

# Checked-in Drift generated table/manager types predate VNext. The generated
# database metadata is patched to expose only the V1 user tables, and these
# legacy model definitions must have no runtime consumer. Regenerate the file
# with build_runner in a Flutter-capable checkout to remove the textual bridge.
bridge_prefixes = {
    (LIB/'core/database/app_database.g.dart').resolve(),
    (LIB/'core/database/tables/tables.dart').resolve(),
}
for path in LIB.rglob('*.dart'):
    rp=path.resolve()
    if rp in bridge_prefixes: continue
    text=path.read_text(errors='replace')
    rel=path.relative_to(ROOT)
    for pattern,label in [
        (r'\bRefDbService\b','RefDbService'),
        (r'\bGeoNamesService\b','GeoNamesService'),
        (r'\bOpenTripMapService\b','OpenTripMapService'),
        (r'\bNearbyPoiService\b','NearbyPoiService'),
        (r'\bCityPoiIngestionService\b','CityPoiIngestionService'),
        (r'\.poiDao\b','legacy poiDao accessor'),
        (r'\.travelPlaceDao\b','legacy travelPlaceDao accessor'),
        (r'\.countryDao\b','legacy countryDao accessor'),
        (r'memory_map_v2(?:\.sqlite)?','old mutable DB filename'),
    ]:
        if re.search(pattern,text): issues.append(f'{rel}: {label}')

# Tests may contain SQL for the explicit unsupported-schema rejection fixture,
# but must not seed or call live legacy Drift geography APIs.
for path in TEST.rglob('*.dart'):
    text=path.read_text(errors='replace')
    rel=path.relative_to(ROOT)
    for pattern,label in [
        (r'\.into\(\s*\w+\.countries\b','legacy country fixture'),
        (r'\.into\(\s*\w+\.travelPlaces\b','legacy travel-place fixture'),
        (r'\.into\(\s*\w+\.pois\b','legacy POI fixture'),
        (r'\.poiDao\b','legacy poiDao test consumer'),
        (r'\.travelPlaceDao\b','legacy travelPlaceDao test consumer'),
        (r'\.countryDao\b','legacy countryDao test consumer'),
        (r'memory_map_v2(?:\.sqlite)?','old mutable DB filename in test'),
    ]:
        if re.search(pattern,text): issues.append(f'{rel}: {label}')

if issues:
    print('VNext legacy audit FAILED')
    for item in issues: print(' -', item)
    sys.exit(1)
print('VNext legacy runtime/test-consumer audit PASS')
print('NOTE: checked-in Drift generated model/manager definitions remain a textual bridge until build_runner regeneration; V1 schema metadata excludes them.')
