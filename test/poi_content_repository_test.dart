import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/core/database/app_database.dart';
import 'package:travel_archive/core/poi_content/poi_content_models.dart';
import 'package:travel_archive/core/poi_content/poi_content_repository.dart';
import 'package:travel_archive/core/poi_content/poi_content_store.dart';
import 'package:travel_archive/core/poi_content/wikimedia_commons_service.dart';

Poi _userPoi({String? description}) => Poi(
  id: 'user-poi-1',
  travelPlaceId: 'dest:ankara',
  name: 'My place',
  source: 'user',
  hydrationState: 'local',
  type: 'custom',
  status: 'default',
  lat: 39.9,
  lon: 32.8,
  isPredefined: false,
  isUserCreated: true,
  description: description,
);

void main() {
  late Directory temp;
  late PoiContentStore store;
  late WikimediaCommonsService commons;
  late PoiContentRepository repository;
  var activationCalls = 0;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('memory_map_content_repo');
    store = PoiContentStore(pathOverride: '${temp.path}/geo_cache.db');
    commons = WikimediaCommonsService();
    repository = PoiContentRepository(
      store: store,
      commons: commons,
      detailLoader: (stableId) async {
        activationCalls++;
        throw StateError('user POI path must not load reference detail');
      },
      clock: () => DateTime.fromMillisecondsSinceEpoch(1000),
    );
  });

  tearDown(() async {
    await store.close();
    commons.dispose();
    await temp.delete(recursive: true);
  });

  test(
    'user-created POI detail is local and never activates geography',
    () async {
      final result = await repository.load(
        _userPoi(description: 'Personal note'),
        locale: const Locale('tr'),
      );
      expect(result.status, PoiContentStatus.ready);
      expect(result.content?.body, 'Personal note');
      expect(result.content?.source, 'user');
      expect(activationCalls, 0);
    },
  );

  test('empty user-created POI detail remains local', () async {
    final result = await repository.load(
      _userPoi(),
      locale: const Locale('en'),
    );
    expect(result.status, PoiContentStatus.empty);
    expect(activationCalls, 0);
  });

  test(
    'readCached returns cached text without geographic activation',
    () async {
      const content = PoiContent(
        canonicalKey: 'poi:user-poi-1',
        requestedLanguage: 'tr',
        resolvedLanguage: 'tr',
        languageOrigin: PoiContentLanguageOrigin.exact,
        body: 'Cached body',
        source: 'wikipedia',
        fetchedAt: 1,
        expiresAt: 999999,
      );
      await store.writeContent(
        canonicalKey: content.canonicalKey,
        requestedLanguage: 'tr',
        status: PoiContentStatus.ready,
        content: content,
        expiresAt: content.expiresAt,
      );
      final result = await repository.readCached(
        _userPoi(),
        locale: const Locale('tr'),
      );
      expect(result?.content?.body, 'Cached body');
      expect(activationCalls, 0);
    },
  );
}
