import 'dart:async';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:sqlite3/sqlite3.dart';

import '../../performance/performance_diagnostics.dart';
import 'geo_models.dart';

class GeoDbWorker {
  final Isolate _isolate;
  final SendPort _commands;
  final ReceivePort _responses;
  final Map<int, Completer<Object?>> _pending = {};
  final Map<int, PerformanceSpan> _performanceSpans = {};
  var _nextId = 0;

  GeoDbWorker._(this._isolate, this._commands, this._responses) {
    _responses.listen((raw) {
      final m = (raw as Map).cast<Object?, Object?>();
      final id = (m['id'] as num).toInt();
      final c = _pending.remove(id);
      if (c == null) return;
      final span = _performanceSpans.remove(id);
      if (m['error'] != null) {
        span?.finish(
          fields: <String, Object?>{
            'workerUs': (m['workerUs'] as num?)?.toInt() ?? -1,
          },
          error: StateError('geo_worker_error'),
        );
        c.completeError(StateError(m['error'] as String));
      } else {
        final result = m['result'];
        span?.finish(
          fields: <String, Object?>{
            'workerUs': (m['workerUs'] as num?)?.toInt() ?? -1,
            'resultCount': result is List
                ? result.length
                : result == null
                ? 0
                : 1,
          },
        );
        c.complete(result);
      }
    });
  }

  static Future<GeoDbWorker> open({
    required String corePath,
    required String englishLocalePath,
    required String currentLocalePath,
  }) async {
    final ready = ReceivePort();
    final responses = ReceivePort();
    final isolate = await Isolate.spawn(_entry, <Object?>[
      ready.sendPort,
      responses.sendPort,
      corePath,
      englishLocalePath,
      currentLocalePath,
    ], debugName: 'geo-db-worker');
    final commands = await ready.first as SendPort;
    return GeoDbWorker._(isolate, commands, responses);
  }

  Future<T> _call<T>(String op, [Map<String, Object?> args = const {}]) {
    final id = ++_nextId;
    final c = Completer<Object?>();
    _pending[id] = c;
    if (PerformanceDiagnostics.enabled) {
      _performanceSpans[id] = PerformanceDiagnostics.begin(
        'geo_database',
        op,
        fields: <String, Object?>{
          'argumentCount': args.length,
          if (args['limit'] is num) 'limit': args['limit'],
        },
      );
    }
    _commands.send({'id': id, 'op': op, 'args': args});
    return c.future.then((v) => v as T);
  }

  Future<List<GeoCountry>> loadCountries() =>
      _call<List<Object?>>('countries').then(
        (r) => r
            .map((e) => GeoCountry.fromMap((e as Map).cast<Object?, Object?>()))
            .toList(growable: false),
      );
  Future<GeoCountry?> loadCountry(String id) =>
      _call<Object?>('country', {'id': id}).then(
        (r) => r == null
            ? null
            : GeoCountry.fromMap((r as Map).cast<Object?, Object?>()),
      );
  Future<List<GeoBoundsPart>> loadCountryBounds(String countryId) =>
      _call<List<Object?>>('country_bounds', {'country': countryId}).then(
        (r) => r
            .map(
              (e) => GeoBoundsPart.fromMap((e as Map).cast<Object?, Object?>()),
            )
            .toList(growable: false),
      );
  Future<List<GeoAdminRegion>> loadCountryAdmin1(String countryId) =>
      _call<List<Object?>>('admin1', {'country': countryId}).then(
        (r) => r
            .map(
              (e) =>
                  GeoAdminRegion.fromMap((e as Map).cast<Object?, Object?>()),
            )
            .toList(growable: false),
      );
  Future<List<GeoDestination>> loadCountryDestinations(String countryId) =>
      _call<List<Object?>>('destinations', {
        'country': countryId,
      }).then(_destinations);
  Future<List<GeoDestination>> loadDestinationSuggestions({int limit = 200}) =>
      _call<List<Object?>>('destination_suggestions', {
        'limit': limit,
      }).then(_destinations);
  Future<GeoDestination?> loadDestination(String id) =>
      _call<Object?>('destination', {'id': id}).then(
        (r) => r == null
            ? null
            : GeoDestination.fromMap((r as Map).cast<Object?, Object?>()),
      );
  Future<GeoEntityDetailBase?> loadEntityDetail(
    GeoEntityKind kind,
    String id,
  ) => _call<Object?>('entity_detail', {'kind': kind.name, 'id': id}).then((r) {
    if (r == null) return null;
    final m = (r as Map).cast<Object?, Object?>();
    GeoWikipediaRoute? route(String prefix) {
      final pageId = m['${prefix}_page_id'] as num?;
      return pageId == null ? null : GeoWikipediaRoute(pageId.toInt());
    }

    return GeoEntityDetailBase(
      kind: kind,
      stableId: m['stable_id'] as String,
      displayName: m['display_name'] as String,
      wikidataQid: m['wikidata_qid'] as String?,
      localeWikipedia: route('locale'),
      englishWikipedia: route('english'),
    );
  });
  Future<GeoEntityMetrics> loadEntityMetrics(GeoEntityKind kind, String id) =>
      _call<Object?>('entity_metrics', {'kind': kind.name, 'id': id}).then((r) {
        final m = (r as Map).cast<Object?, Object?>();
        return GeoEntityMetrics(
          destinationCount: (m['destination_count'] as num).toInt(),
          poiCount: (m['poi_count'] as num).toInt(),
        );
      });
  Future<GeoDestination?> loadNearestDestination(
    double lat,
    double lon, {
    double maxMeters = 75000,
  }) =>
      _call<Object?>('nearest_destination', {'lat': lat, 'lon': lon}).then((r) {
        if (r == null) return null;
        final d = GeoDestination.fromMap((r as Map).cast<Object?, Object?>());
        return GeoMath.distanceMeters(lat, lon, d.lat, d.lon) <= maxMeters
            ? d
            : null;
      });
  Future<List<GeoDestination>> loadDestinationsByIds(
    Iterable<String> ids,
  ) async {
    final all = ids.where((e) => e.isNotEmpty).toSet().toList(growable: false);
    if (all.isEmpty) return const <GeoDestination>[];
    final out = <GeoDestination>[];
    for (var i = 0; i < all.length; i += 400) {
      final chunk = all.sublist(i, math.min(i + 400, all.length));
      out.addAll(
        await _call<List<Object?>>('destinations_by_ids', {
          'ids': chunk,
        }).then(_destinations),
      );
    }
    return out;
  }

  Future<List<GeoPoiMapItem>> loadDestinationMapSet(
    String id, {
    int limit = 500,
  }) =>
      _call<List<Object?>>('city_pois', {'id': id, 'limit': limit}).then(_pois);
  Future<List<GeoPoiMapItem>> loadCountryPoiSet(
    String country, {
    int limit = 500,
  }) => _call<List<Object?>>('country_pois', {
    'country': country,
    'limit': limit,
  }).then(_pois);
  Future<List<GeoPoiMapItem>> loadPoisByIds(Iterable<String> ids) async {
    final all = ids.where((e) => e.isNotEmpty).toSet().toList(growable: false);
    if (all.isEmpty) return const <GeoPoiMapItem>[];
    final out = <GeoPoiMapItem>[];
    for (var i = 0; i < all.length; i += 400) {
      final chunk = all.sublist(i, math.min(i + 400, all.length));
      out.addAll(
        await _call<List<Object?>>('pois_by_ids', {'ids': chunk}).then(_pois),
      );
    }
    return out;
  }

  Future<GeoPoiDetailBase?> loadPoiDetailBase(String id) =>
      _call<Object?>('poi_detail', {'id': id}).then((r) {
        if (r == null) return null;
        final m = (r as Map).cast<Object?, Object?>();
        GeoWikipediaRoute? route(String p) {
          final n = m['${p}_page_id'] as num?;
          return n == null ? null : GeoWikipediaRoute(n.toInt());
        }

        return GeoPoiDetailBase(
          poi: GeoPoiMapItem.fromMap(m),
          wikidataQid: m['wikidata_qid'] as String?,
          localeWikipedia: route('locale'),
          englishWikipedia: route('english'),
          commonsPageIds: (m['commons_page_ids'] as List<Object?>? ?? const [])
              .whereType<num>()
              .map((e) => e.toInt())
              .toList(growable: false),
        );
      });
  Future<List<GeoSearchHit>> search(String query, {int limit = 40}) =>
      _call<List<Object?>>('search', {'query': query, 'limit': limit}).then(
        (r) => r
            .map(
              (e) => GeoSearchHit.fromMap((e as Map).cast<Object?, Object?>()),
            )
            .toList(growable: false),
      );
  Future<List<GeoNearbyItem>> queryNearby({
    required double lat,
    required double lon,
    required double radiusMeters,
    int limit = 100,
  }) =>
      _call<List<Object?>>('nearby', {
        'lat': lat,
        'lon': lon,
        'radius': radiusMeters,
        'limit': limit,
      }).then(
        (r) => r
            .map((e) {
              final m = (e as Map).cast<Object?, Object?>();
              return GeoNearbyItem(
                stableId: m['stable_id'] as String,
                destinationStableId: m['destination_stable_id'] as String,
                name: m['display_name'] as String,
                lat: (m['lat'] as num).toDouble(),
                lon: (m['lon'] as num).toDouble(),
                categoryKey: m['category_key'] as String,
                renderClass: (m['render_class'] as num).toInt(),
                displayRank: (m['display_rank'] as num).toInt(),
                wikidataQid: m['wikidata_qid'] as String?,
                distanceMeters: (m['distance_m'] as num).toDouble(),
              );
            })
            .toList(growable: false),
      );
  Future<List<GeoEntityRedirect>> loadRedirects() =>
      _call<List<Object?>>('redirects').then(
        (r) => r
            .map(
              (e) => GeoEntityRedirect.fromMap(
                (e as Map).cast<Object?, Object?>(),
              ),
            )
            .toList(growable: false),
      );
  Future<List<String>> explainHotQueries() =>
      _call<List<Object?>>('explain').then((r) => r.cast<String>());
  Future<Map<String, Object?>> catalogDiagnostics() =>
      _call<Map<Object?, Object?>>(
        'catalog_diagnostics',
      ).then((r) => r.cast<String, Object?>());
  Future<void> close() async {
    try {
      await _call<Object?>('close');
    } catch (_) {
      PerformanceDiagnostics.instant('geo_db', 'worker_close_command_failed');
    }
    for (final c in _pending.values) {
      if (!c.isCompleted) c.completeError(StateError('worker closed'));
    }
    _pending.clear();
    for (final span in _performanceSpans.values) {
      span.finish(error: StateError('geo_worker_closed'));
    }
    _performanceSpans.clear();
    _responses.close();
    _isolate.kill(priority: Isolate.immediate);
  }

  static List<GeoDestination> _destinations(List<Object?> r) => r
      .map((e) => GeoDestination.fromMap((e as Map).cast<Object?, Object?>()))
      .toList(growable: false);
  static List<GeoPoiMapItem> _pois(List<Object?> r) => r
      .map((e) => GeoPoiMapItem.fromMap((e as Map).cast<Object?, Object?>()))
      .toList(growable: false);

  static void _entry(List<Object?> init) {
    final ready = init[0] as SendPort, responses = init[1] as SendPort;
    final receive = ReceivePort();
    ready.send(receive.sendPort);
    final db = sqlite3.open(init[2] as String, mode: OpenMode.readOnly);
    db.execute("ATTACH DATABASE ? AS en", [init[3]]);
    db.execute('PRAGMA en.query_only=ON');
    final same = init[3] == init[4];
    if (!same) {
      db.execute("ATTACH DATABASE ? AS loc", [init[4]]);
      db.execute('PRAGMA loc.query_only=ON');
    }
    final ls = same ? 'en' : 'loc';
    Map<String, Object?> row(Row r) => {for (final k in r.keys) k: r[k]};
    List<Map<String, Object?>> rows(String sql, [List<Object?> p = const []]) =>
        db.select(sql, p).map(row).toList(growable: false);
    String destSelect(String where) =>
        '''SELECT d.stable_id,c.iso2 country_iso2,COALESCE(ln.name,en.destination_names.name,d.stable_id) display_name,d.center_lat lat,d.center_lon lon,d.destination_kind,d.display_rank,COALESCE(f.population,0) population,COALESCE(f.admin_level,0) admin_level,COALESCE(f.feature_code,'') feature_code,COALESCE(f.is_capital,0) is_capital,COALESCE(f.reference_poi_count,0) reference_poi_count,a.stable_id admin1_stable_id,COALESCE(aln.name,aen.name) admin1_name,COALESCE(f.override_action,0) override_action,COALESCE(f.score_delta,0) score_delta FROM destinations d JOIN countries c ON c.id=d.country_id LEFT JOIN en.destination_names ON en.destination_names.destination_id=d.id LEFT JOIN $ls.destination_names ln ON ln.destination_id=d.id LEFT JOIN destination_surface_facts f ON f.destination_id=d.id LEFT JOIN admin_regions a ON a.id=f.admin1_region_id LEFT JOIN en.admin_region_names aen ON aen.admin_region_id=a.id LEFT JOIN $ls.admin_region_names aln ON aln.admin_region_id=a.id WHERE $where''';
    String poiSelect(String where) =>
        '''SELECT p.stable_id,d.stable_id destination_stable_id,COALESCE(ln.name,en.poi_names.name,p.stable_id) display_name,p.lat,p.lon,c.stable_key category_key,p.render_class,p.display_rank,p.wikidata_qid FROM pois p JOIN destinations d ON d.id=p.destination_id JOIN categories c ON c.id=p.category_id LEFT JOIN en.poi_names ON en.poi_names.poi_id=p.id LEFT JOIN $ls.poi_names ln ON ln.poi_id=p.id WHERE $where''';
    receive.listen((raw) {
      final m = (raw as Map).cast<Object?, Object?>();
      final id = (m['id'] as num).toInt();
      final op = m['op'] as String;
      final a = (m['args'] as Map).cast<String, Object?>();
      final operationWatch = Stopwatch()..start();
      try {
        Object? result;
        switch (op) {
          case 'countries':
            result = rows(
              '''SELECT c.stable_id,c.iso2,COALESCE(ln.name,en.country_names.name,c.iso2) display_name,c.center_lat lat,c.center_lon lon,c.display_rank FROM countries c LEFT JOIN en.country_names ON en.country_names.country_id=c.id LEFT JOIN $ls.country_names ln ON ln.country_id=c.id ORDER BY c.display_rank,c.id''',
            );
            break;
          case 'country':
            final r = rows(
              '''SELECT c.stable_id,c.iso2,COALESCE(ln.name,en.country_names.name,c.iso2) display_name,c.center_lat lat,c.center_lon lon,c.display_rank FROM countries c LEFT JOIN en.country_names ON en.country_names.country_id=c.id LEFT JOIN $ls.country_names ln ON ln.country_id=c.id WHERE c.iso2=? OR c.stable_id=? LIMIT 1''',
              [a['id'], a['id']],
            );
            result = r.isEmpty ? null : r.first;
            break;
          case 'country_bounds':
            result = rows(
              '''SELECT b.min_lat,b.min_lon,b.max_lat,b.max_lon FROM entity_bounds_parts b JOIN countries c ON c.id=b.entity_id WHERE b.entity_type=1 AND (c.iso2=? OR c.stable_id=?) ORDER BY b.part_index''',
              [a['country'], a['country']],
            );
            break;
          case 'admin1':
            result = rows(
              '''SELECT ar.stable_id,c.iso2 country_iso2,ar.region_code,COALESCE(ln.name,en.admin_region_names.name,ar.region_code) display_name,ar.admin_level,ar.center_lat lat,ar.center_lon lon FROM admin_regions ar JOIN countries c ON c.id=ar.country_id LEFT JOIN en.admin_region_names ON en.admin_region_names.admin_region_id=ar.id LEFT JOIN $ls.admin_region_names ln ON ln.admin_region_id=ar.id WHERE c.iso2=? AND ar.admin_level=1 ORDER BY display_name,ar.id''',
              [a['country']],
            );
            break;
          case 'destinations':
            result = rows(
              '${destSelect('c.iso2=?')} ORDER BY d.display_rank,d.id',
              [a['country']],
            );
            break;
          case 'destination_suggestions':
            result = rows(
              "${destSelect('COALESCE(f.override_action,0) NOT IN (2,3)')} ORDER BY d.display_rank,d.id LIMIT ?",
              [a['limit']],
            );
            break;
          case 'destination':
            final r = rows('${destSelect('d.stable_id=?')} LIMIT 1', [a['id']]);
            result = r.isEmpty ? null : r.first;
            break;
          case 'entity_detail':
            final kind = a['kind'] as String;
            final requestedId = a['id'] as String;
            if (kind == 'country') {
              final r = rows(
                '''SELECT c.id entity_id,c.stable_id,
                  COALESCE(ln.name,en.country_names.name,c.iso2) display_name,
                  (SELECT qid FROM entity_wikidata_ids
                    WHERE entity_type=1 AND entity_id=c.id
                    ORDER BY role,qid LIMIT 1) wikidata_qid
                  FROM countries c
                  LEFT JOIN en.country_names ON en.country_names.country_id=c.id
                  LEFT JOIN $ls.country_names ln ON ln.country_id=c.id
                  WHERE c.iso2=? OR c.stable_id=? LIMIT 1''',
                [requestedId, requestedId],
              );
              if (r.isEmpty) {
                result = null;
                break;
              }
              final base = r.first;
              final entityId = base.remove('entity_id') as int;
              final localePage = db.select(
                'SELECT page_id FROM $ls.country_wikipedia_pages WHERE country_id=?',
                [entityId],
              );
              final englishPage = db.select(
                'SELECT page_id FROM en.country_wikipedia_pages WHERE country_id=?',
                [entityId],
              );
              base['locale_page_id'] = localePage.isEmpty
                  ? null
                  : localePage.first['page_id'];
              base['english_page_id'] = englishPage.isEmpty
                  ? null
                  : englishPage.first['page_id'];
              result = base;
              break;
            }
            if (kind == 'destination') {
              final r = rows(
                '''SELECT d.id entity_id,d.stable_id,
                  COALESCE(ln.name,en.destination_names.name,d.stable_id) display_name,
                  (SELECT qid FROM entity_wikidata_ids
                    WHERE entity_type=3 AND entity_id=d.id
                    ORDER BY role,qid LIMIT 1) wikidata_qid
                  FROM destinations d
                  LEFT JOIN en.destination_names ON en.destination_names.destination_id=d.id
                  LEFT JOIN $ls.destination_names ln ON ln.destination_id=d.id
                  WHERE d.stable_id=? LIMIT 1''',
                [requestedId],
              );
              if (r.isEmpty) {
                result = null;
                break;
              }
              final base = r.first;
              final entityId = base.remove('entity_id') as int;
              final localePage = db.select(
                'SELECT page_id FROM $ls.destination_wikipedia_pages WHERE destination_id=?',
                [entityId],
              );
              final englishPage = db.select(
                'SELECT page_id FROM en.destination_wikipedia_pages WHERE destination_id=?',
                [entityId],
              );
              base['locale_page_id'] = localePage.isEmpty
                  ? null
                  : localePage.first['page_id'];
              base['english_page_id'] = englishPage.isEmpty
                  ? null
                  : englishPage.first['page_id'];
              result = base;
              break;
            }
            throw StateError('Unknown entity detail kind $kind');
          case 'entity_metrics':
            final kind = a['kind'] as String;
            final requestedId = a['id'] as String;
            if (kind == 'country') {
              final r = rows(
                '''SELECT
                  COUNT(DISTINCT d.id) destination_count,
                  COUNT(p.id) poi_count
                FROM countries c
                LEFT JOIN destinations d ON d.country_id=c.id
                LEFT JOIN pois p ON p.destination_id=d.id
                WHERE c.iso2=? OR c.stable_id=?''',
                [requestedId, requestedId],
              );
              result = r.first;
              break;
            }
            if (kind == 'destination') {
              final r = rows(
                '''SELECT 0 destination_count,COUNT(p.id) poi_count
                FROM destinations d
                LEFT JOIN pois p ON p.destination_id=d.id
                WHERE d.stable_id=?''',
                [requestedId],
              );
              result = r.first;
              break;
            }
            throw StateError('Unknown entity metrics kind $kind');
          case 'nearest_destination':
            final lat = (a['lat'] as num).toDouble(),
                lon = (a['lon'] as num).toDouble();
            final r = rows(
              "${destSelect('COALESCE(f.override_action,0) NOT IN (2,3)')} ORDER BY ((d.center_lat-?)*(d.center_lat-?))+((d.center_lon-?)*(d.center_lon-?)) LIMIT 1",
              [lat, lat, lon, lon],
            );
            result = r.isEmpty ? null : r.first;
            break;
          case 'destinations_by_ids':
            final ids = (a['ids'] as List).cast<String>();
            final marks = List.filled(ids.length, '?').join(',');
            result = rows(
              "${destSelect('d.stable_id IN ($marks)')} ORDER BY d.display_rank,d.id",
              ids,
            );
            break;
          case 'city_pois':
            result = rows(
              '${poiSelect('d.stable_id=?')} ORDER BY p.display_rank,p.id LIMIT ?',
              [a['id'], a['limit']],
            );
            break;
          case 'country_pois':
            result = rows(
              '${poiSelect('EXISTS(SELECT 1 FROM countries cc WHERE cc.id=d.country_id AND cc.iso2=?)')} ORDER BY p.display_rank,p.id LIMIT ?',
              [a['country'], a['limit']],
            );
            break;
          case 'pois_by_ids':
            final ids = (a['ids'] as List).cast<String>();
            final marks = List.filled(ids.length, '?').join(',');
            result = rows(
              "${poiSelect('p.stable_id IN ($marks)')} ORDER BY p.display_rank,p.id",
              ids,
            );
            break;
          case 'poi_detail':
            final r = rows('${poiSelect('p.stable_id=?')} LIMIT 1', [a['id']]);
            if (r.isEmpty) {
              result = null;
              break;
            }
            final base = r.first;
            final iid =
                db.select('SELECT id FROM pois WHERE stable_id=?', [
                      a['id'],
                    ]).first['id']
                    as int;
            final lr = db.select(
              'SELECT page_id FROM $ls.wikipedia_pages WHERE poi_id=?',
              [iid],
            );
            final er = db.select(
              'SELECT page_id FROM en.wikipedia_pages WHERE poi_id=?',
              [iid],
            );
            base['locale_page_id'] = lr.isEmpty ? null : lr.first['page_id'];
            base['english_page_id'] = er.isEmpty ? null : er.first['page_id'];
            base['commons_page_ids'] = db
                .select(
                  'SELECT commons_page_id FROM poi_commons_hints WHERE poi_id=? ORDER BY position',
                  [iid],
                )
                .map((e) => e['commons_page_id'])
                .toList();
            result = base;
            break;
          case 'search':
            result = _search(
              db,
              ls,
              a['query'] as String,
              (a['limit'] as num).toInt(),
            );
            break;
          case 'nearby':
            result = _nearby(
              db,
              ls,
              (a['lat'] as num).toDouble(),
              (a['lon'] as num).toDouble(),
              (a['radius'] as num).toDouble(),
              (a['limit'] as num).toInt(),
              rows,
            );
            break;
          case 'redirects':
            result = rows(
              'SELECT entity_type,old_stable_id,new_stable_id FROM entity_redirects ORDER BY entity_type,old_stable_id',
            );
            break;
          case 'catalog_diagnostics':
            result = <String, Object?>{
              'countries': db
                  .select('SELECT COUNT(*) c FROM countries')
                  .first['c'],
              'destinations': db
                  .select('SELECT COUNT(*) c FROM destinations')
                  .first['c'],
              'pois': db.select('SELECT COUNT(*) c FROM pois').first['c'],
              'schema_version': db
                  .select('PRAGMA user_version')
                  .first
                  .values
                  .first,
              'catalog_revision': db
                  .select(
                    "SELECT value FROM geo_meta WHERE key='catalog_revision'",
                  )
                  .first['value'],
              'build_id': db
                  .select("SELECT value FROM geo_meta WHERE key='build_id'")
                  .first['value'],
            };
            break;
          case 'explain':
            result = <String>[
              ...db
                  .select(
                    'EXPLAIN QUERY PLAN SELECT id FROM destinations WHERE country_id=? ORDER BY display_rank,id LIMIT 500',
                    [1],
                  )
                  .map((r) => r['detail'].toString()),
              ...db
                  .select(
                    'EXPLAIN QUERY PLAN SELECT id FROM pois WHERE destination_id=? ORDER BY display_rank,id LIMIT 500',
                    [1],
                  )
                  .map((r) => r['detail'].toString()),
              ...db
                  .select(
                    'EXPLAIN QUERY PLAN SELECT id FROM pois WHERE lat BETWEEN ? AND ? AND lon BETWEEN ? AND ?',
                    [0, 1, 0, 1],
                  )
                  .map((r) => r['detail'].toString()),
            ];
            break;
          case 'close':
            db.close();
            responses.send({
              'id': id,
              'result': null,
              'workerUs': operationWatch.elapsedMicroseconds,
            });
            receive.close();
            return;
          default:
            throw StateError('Unknown geo op $op');
        }
        responses.send({
          'id': id,
          'result': result,
          'workerUs': operationWatch.elapsedMicroseconds,
        });
      } catch (e) {
        responses.send({
          'id': id,
          'error': e.toString(),
          'workerUs': operationWatch.elapsedMicroseconds,
        });
      }
    });
  }

  static List<Map<String, Object?>> _search(
    Database db,
    String localeSchema,
    String raw,
    int limit,
  ) {
    final q = _key(raw);
    if (q.isEmpty || limit <= 0) return const [];
    final out = <String, Map<String, Object?>>{};
    final prefix = '$q*';

    void addRows(
      String entityType,
      String sql,
      List<Object?> vars,
      int score,
      String matchKind,
    ) {
      for (final row in db.select(sql, vars)) {
        final m = <String, Object?>{for (final k in row.keys) k: row[k]};
        final id = m['stable_id'] as String;
        final key = '$entityType|$id';
        final existing = out[key];
        if (existing == null) {
          out[key] = <String, Object?>{
            'entity_type': entityType,
            ...m,
            'score': score,
            'match_kind': matchKind,
          };
        } else if (score > (existing['score'] as int)) {
          // The same entity can match a lower-priority localized prefix and a
          // higher-priority English exact/alias candidate. Keep the best
          // ranking evidence while preserving the current-locale display
          // projection returned by this query shape.
          existing['score'] = score;
          existing['match_kind'] = matchKind;
        }
      }
    }

    void addPrimaryForSchema(String schema, int localePenalty) {
      final countryBase = 1200 - localePenalty;
      final destinationBase = 1100 - localePenalty;
      final poiBase = 1000 - localePenalty;
      addRows(
        'country',
        '''SELECT c.stable_id,COALESCE(loc.name,en.country_names.name) display_name,
          NULL parent_stable_id,c.iso2 country_iso2,c.center_lat lat,c.center_lon lon,NULL category_key
        FROM countries c LEFT JOIN en.country_names ON en.country_names.country_id=c.id
        LEFT JOIN $localeSchema.country_names loc ON loc.country_id=c.id
        JOIN $schema.country_names s ON s.country_id=c.id
        WHERE s.search_key=? ORDER BY c.display_rank,c.id LIMIT ?''',
        [q, limit],
        countryBase,
        'exact',
      );
      addRows(
        'country',
        '''SELECT c.stable_id,COALESCE(loc.name,en.country_names.name) display_name,
          NULL parent_stable_id,c.iso2 country_iso2,c.center_lat lat,c.center_lon lon,NULL category_key
        FROM countries c LEFT JOIN en.country_names ON en.country_names.country_id=c.id
        LEFT JOIN $localeSchema.country_names loc ON loc.country_id=c.id
        JOIN $schema.country_names s ON s.country_id=c.id
        WHERE s.search_key GLOB ? ORDER BY c.display_rank,c.id LIMIT ?''',
        [prefix, limit],
        countryBase - 80,
        'prefix',
      );
      addRows(
        'destination',
        '''SELECT d.stable_id,COALESCE(loc.name,en.destination_names.name,d.stable_id) display_name,
          NULL parent_stable_id,c.iso2 country_iso2,d.center_lat lat,d.center_lon lon,NULL category_key
        FROM destinations d JOIN countries c ON c.id=d.country_id
        LEFT JOIN destination_surface_facts f ON f.destination_id=d.id
        LEFT JOIN en.destination_names ON en.destination_names.destination_id=d.id
        LEFT JOIN $localeSchema.destination_names loc ON loc.destination_id=d.id
        JOIN $schema.destination_names s ON s.destination_id=d.id
        WHERE COALESCE(f.override_action,0)<>3 AND s.search_key=? ORDER BY d.display_rank,d.id LIMIT ?''',
        [q, limit],
        destinationBase,
        'exact',
      );
      addRows(
        'destination',
        '''SELECT d.stable_id,COALESCE(loc.name,en.destination_names.name,d.stable_id) display_name,
          NULL parent_stable_id,c.iso2 country_iso2,d.center_lat lat,d.center_lon lon,NULL category_key
        FROM destinations d JOIN countries c ON c.id=d.country_id
        LEFT JOIN destination_surface_facts f ON f.destination_id=d.id
        LEFT JOIN en.destination_names ON en.destination_names.destination_id=d.id
        LEFT JOIN $localeSchema.destination_names loc ON loc.destination_id=d.id
        JOIN $schema.destination_names s ON s.destination_id=d.id
        WHERE COALESCE(f.override_action,0)<>3 AND s.search_key GLOB ? ORDER BY d.display_rank,d.id LIMIT ?''',
        [prefix, limit],
        destinationBase - 80,
        'prefix',
      );
      addRows(
        'poi',
        '''SELECT p.stable_id,COALESCE(loc.name,en.poi_names.name,p.stable_id) display_name,
          d.stable_id parent_stable_id,c.iso2 country_iso2,p.lat,p.lon,cat.stable_key category_key
        FROM pois p JOIN destinations d ON d.id=p.destination_id JOIN countries c ON c.id=d.country_id
        JOIN categories cat ON cat.id=p.category_id LEFT JOIN en.poi_names ON en.poi_names.poi_id=p.id
        LEFT JOIN $localeSchema.poi_names loc ON loc.poi_id=p.id JOIN $schema.poi_names s ON s.poi_id=p.id
        WHERE s.search_key=? ORDER BY p.display_rank,p.id LIMIT ?''',
        [q, limit],
        poiBase,
        'exact',
      );
      addRows(
        'poi',
        '''SELECT p.stable_id,COALESCE(loc.name,en.poi_names.name,p.stable_id) display_name,
          d.stable_id parent_stable_id,c.iso2 country_iso2,p.lat,p.lon,cat.stable_key category_key
        FROM pois p JOIN destinations d ON d.id=p.destination_id JOIN countries c ON c.id=d.country_id
        JOIN categories cat ON cat.id=p.category_id LEFT JOIN en.poi_names ON en.poi_names.poi_id=p.id
        LEFT JOIN $localeSchema.poi_names loc ON loc.poi_id=p.id JOIN $schema.poi_names s ON s.poi_id=p.id
        WHERE s.search_key GLOB ? ORDER BY p.display_rank,p.id LIMIT ?''',
        [prefix, limit],
        poiBase - 80,
        'prefix',
      );
    }

    // Match current locale and English separately so each pack can use its own
    // search_key index. COALESCE remains only in the display projection.
    addPrimaryForSchema(localeSchema, 0);
    // English is the mandatory fallback pack. Always collect its exact/prefix
    // candidates before applying the final global limit; otherwise a dense
    // current-locale prefix result can fill `limit` and starve a higher-ranked
    // English exact match for an entity whose localized name is absent.
    if (localeSchema != 'en') addPrimaryForSchema('en', 25);

    void addEntityIds(
      String entityType,
      List<int> ids,
      int score,
      String matchKind,
    ) {
      if (ids.isEmpty) return;
      final uniqueIds = ids.toSet().toList(growable: false);
      final marks = List.filled(uniqueIds.length, '?').join(',');
      if (entityType == 'country') {
        addRows(
          'country',
          '''SELECT c.stable_id,COALESCE(loc.name,en.country_names.name) display_name,
          NULL parent_stable_id,c.iso2 country_iso2,c.center_lat lat,c.center_lon lon,NULL category_key
          FROM countries c LEFT JOIN en.country_names ON en.country_names.country_id=c.id
          LEFT JOIN $localeSchema.country_names loc ON loc.country_id=c.id
          WHERE c.id IN ($marks) ORDER BY c.display_rank,c.id''',
          uniqueIds,
          score,
          matchKind,
        );
      } else if (entityType == 'destination') {
        addRows(
          'destination',
          '''SELECT d.stable_id,COALESCE(loc.name,en.destination_names.name,d.stable_id) display_name,
          NULL parent_stable_id,c.iso2 country_iso2,d.center_lat lat,d.center_lon lon,NULL category_key
          FROM destinations d JOIN countries c ON c.id=d.country_id
          LEFT JOIN destination_surface_facts f ON f.destination_id=d.id
          LEFT JOIN en.destination_names ON en.destination_names.destination_id=d.id
          LEFT JOIN $localeSchema.destination_names loc ON loc.destination_id=d.id
          WHERE COALESCE(f.override_action,0)<>3 AND d.id IN ($marks) ORDER BY d.display_rank,d.id''',
          uniqueIds,
          score,
          matchKind,
        );
      } else if (entityType == 'poi') {
        addRows(
          'poi',
          '''SELECT p.stable_id,COALESCE(loc.name,en.poi_names.name,p.stable_id) display_name,
          d.stable_id parent_stable_id,c.iso2 country_iso2,p.lat,p.lon,cat.stable_key category_key
          FROM pois p JOIN destinations d ON d.id=p.destination_id JOIN countries c ON c.id=d.country_id
          JOIN categories cat ON cat.id=p.category_id LEFT JOIN en.poi_names ON en.poi_names.poi_id=p.id
          LEFT JOIN $localeSchema.poi_names loc ON loc.poi_id=p.id
          WHERE p.id IN ($marks) ORDER BY p.display_rank,p.id''',
          uniqueIds,
          score,
          matchKind,
        );
      }
    }

    void addAliases(String schema, int score) {
      void project(
        Iterable<Row> aliases,
        int candidateScore,
        String matchKind,
      ) {
        final countryIds = <int>[];
        final destinationIds = <int>[];
        final poiIds = <int>[];
        for (final alias in aliases) {
          final type = (alias['entity_type'] as num).toInt();
          final entityId = (alias['entity_id'] as num).toInt();
          if (type == 1) {
            countryIds.add(entityId);
          } else if (type == 2) {
            destinationIds.add(entityId);
          } else if (type == 3) {
            poiIds.add(entityId);
          }
        }
        addEntityIds('country', countryIds, candidateScore + 100, matchKind);
        addEntityIds(
          'destination',
          destinationIds,
          candidateScore + 50,
          matchKind,
        );
        addEntityIds('poi', poiIds, candidateScore, matchKind);
      }

      final exactAliases = db.select(
        '''SELECT entity_type,entity_id FROM $schema.entity_aliases
           WHERE search_key=? ORDER BY entity_id,entity_type LIMIT ?''',
        [q, limit * 2],
      );
      project(exactAliases, score, 'exact');

      final prefixAliases = db.select(
        '''SELECT entity_type,entity_id FROM $schema.entity_aliases
           WHERE search_key GLOB ? AND search_key<>?
           ORDER BY search_key,entity_id,entity_type LIMIT ?''',
        [prefix, q, limit * 2],
      );
      project(prefixAliases, score - 80, 'prefix');
    }

    addAliases(localeSchema, 900);
    // Alias candidates can outrank lower-tier prefix candidates, so English
    // aliases must also participate in the same final ranking pass.
    if (localeSchema != 'en') addAliases('en', 875);

    final fts = _ftsExpression(q);
    if (fts != null && out.length < limit) {
      void addFts(String schema, int penalty) {
        final specs = <(String, String, int)>[
          ('country', 'country_search_fts', 650 - penalty),
          ('destination', 'destination_search_fts', 600 - penalty),
          ('poi', 'poi_search_fts', 550 - penalty),
        ];
        for (final spec in specs) {
          if (out.length >= limit) break;
          final candidates = db.select(
            'SELECT rowid FROM $schema.${spec.$2} WHERE ${spec.$2} MATCH ? LIMIT ?',
            [fts, limit * 4],
          );
          addEntityIds(
            spec.$1,
            candidates
                .map((row) => (row['rowid'] as num).toInt())
                .toList(growable: false),
            spec.$3,
            'fuzzy',
          );
        }
      }

      addFts(localeSchema, 0);
      if (localeSchema != 'en' && out.length < limit) addFts('en', 25);
    }

    final result = out.values.toList(growable: false)
      ..sort((a, b) {
        final score = (b['score'] as int).compareTo(a['score'] as int);
        if (score != 0) return score;
        final type = (a['entity_type'] as String).compareTo(
          b['entity_type'] as String,
        );
        if (type != 0) return type;
        return (a['stable_id'] as String).compareTo(b['stable_id'] as String);
      });
    return result.take(limit).toList(growable: false);
  }

  static String? _ftsExpression(String q) {
    final grams = <String>{};
    for (final word in q.split(' ')) {
      final chars = word.runes.map(String.fromCharCode).toList(growable: false);
      if (chars.length < 3) continue;
      for (var i = 0; i <= chars.length - 3 && grams.length < 16; i++) {
        grams.add(chars.sublist(i, i + 3).join());
      }
    }
    if (grams.isEmpty) return null;
    // detail=none trigram FTS rejects phrase queries. Boolean OR over literal
    // trigrams is typo-tolerant candidate retrieval; exact/prefix ranking is
    // handled above by indexed search_key queries.
    return grams.join(' OR ');
  }

  static String _key(String v) => v.toLowerCase().trim().replaceAll(
    RegExp(r'[^\p{L}\p{N}]+', unicode: true),
    ' ',
  );

  static List<Map<String, Object?>> _nearby(
    Database db,
    String ls,
    double lat,
    double lon,
    double radius,
    int limit,
    List<Map<String, Object?>> Function(String, List<Object?>) rows,
  ) {
    final bounds = GeoMath.conservativeBounds(lat, lon, radius);
    final minLat = bounds.minLat,
        maxLat = bounds.maxLat,
        minLon = bounds.minLon,
        maxLon = bounds.maxLon;
    String lonSql;
    List<Object?> vars = [minLat, maxLat];
    if (minLon < -180) {
      lonSql = '(p.lon>=? OR p.lon<=?)';
      vars.addAll([minLon + 360, maxLon]);
    } else if (maxLon > 180) {
      lonSql = '(p.lon>=? OR p.lon<=?)';
      vars.addAll([minLon, maxLon - 360]);
    } else {
      lonSql = 'p.lon BETWEEN ? AND ?';
      vars.addAll([minLon, maxLon]);
    }
    final candidates = rows(
      '''SELECT p.stable_id,d.stable_id destination_stable_id,COALESCE(n.name,en.poi_names.name,p.stable_id) display_name,p.lat,p.lon,c.stable_key category_key,p.render_class,p.display_rank,p.wikidata_qid FROM pois p JOIN destinations d ON d.id=p.destination_id JOIN categories c ON c.id=p.category_id LEFT JOIN en.poi_names ON en.poi_names.poi_id=p.id LEFT JOIN $ls.poi_names n ON n.poi_id=p.id WHERE p.lat BETWEEN ? AND ? AND $lonSql''',
      vars,
    );
    final out = <Map<String, Object?>>[];
    for (final m in candidates) {
      final d = GeoMath.distanceMeters(
        lat,
        lon,
        (m['lat'] as num).toDouble(),
        (m['lon'] as num).toDouble(),
      );
      if (d <= radius) out.add({...m, 'distance_m': d});
    }
    out.sort((a, b) {
      final distance = (a['distance_m'] as double).compareTo(
        b['distance_m'] as double,
      );
      if (distance != 0) return distance;
      final rank = (a['display_rank'] as int).compareTo(
        b['display_rank'] as int,
      );
      if (rank != 0) return rank;
      return (a['stable_id'] as String).compareTo(b['stable_id'] as String);
    });
    return out.take(limit).toList(growable: false);
  }
}
