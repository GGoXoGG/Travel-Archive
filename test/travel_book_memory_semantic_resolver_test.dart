import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_memory_semantic_resolver.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_source_service.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_editor_state.dart';
import 'package:travel_archive/features/travel_book_v2/domain/travel_book_editorial_copy.dart';

void main() {
  const resolver = TravelBookMemorySemanticResolver();
  final copy = TravelBookEditorialCopy.forLocale('tr');

  TravelBookEditorStepState step({
    String title = '',
    String? poiName,
    String? placeName,
    String? locationLabel,
    bool locationLabelIsManual = false,
    String? countryId = 'TR',
    String? countryName = 'Türkiye',
    String dateLabel = '27 Tem 2025',
    bool dateLabelIsManual = false,
  }) {
    return TravelBookEditorStepState(
      memoryId: 'm1',
      title: title,
      poiName: poiName,
      placeName: placeName,
      locationLabel: locationLabel,
      locationLabelIsManual: locationLabelIsManual,
      countryId: countryId,
      countryName: countryName,
      dateLabel: dateLabel,
      dateLabelIsManual: dateLabelIsManual,
      allPhotoIds: const <String>[],
      pageGroups: const <TravelBookPhotoPageGroup>[],
    );
  }

  test(
    'uses authored title and builds location from POI then place then country',
    () {
      final labels = resolver.resolve(
        step: step(
          title: 'Akşam Yürüyüşü',
          poiName: 'Meclis Parkı',
          placeName: 'Tirana',
          countryId: 'AL',
          countryName: 'Arnavutluk',
        ),
        copy: copy,
        localeTag: 'tr-TR',
      );

      expect(labels.title, 'Akşam Yürüyüşü');
      expect(labels.locationLabel, 'Meclis Parkı · Tirana · Arnavutluk');
      expect(labels.countryId, 'AL');
      expect(labels.countryName, 'Arnavutluk');
    },
  );

  test('falls back to source title and preserves source semantic metadata', () {
    final memory = SourceMemory(
      id: 'm1',
      title: 'Kaynak Başlık',
      poiName: 'Alaaddin Tepesi',
      placeName: 'Konya',
      countryId: 'TR',
      countryName: 'Türkiye',
      date: DateTime(2025, 7, 27),
    );
    final labels = resolver.resolve(
      step: step(countryId: null, countryName: null),
      memory: memory,
      copy: copy,
      localeTag: 'tr-TR',
    );

    expect(labels.title, 'Kaynak Başlık');
    expect(labels.locationLabel, 'Alaaddin Tepesi · Konya · Türkiye');
    expect(labels.countryId, 'TR');
    expect(labels.countryName, 'Türkiye');
  });

  test('generic Memory title never beats meaningful POI and place labels', () {
    final labels = resolver.resolve(
      step: step(
        title: 'Memory',
        poiName: 'Hacı Bayram Camii',
        placeName: 'Ankara',
      ),
      copy: copy,
      localeTag: 'tr-TR',
    );

    expect(labels.title, 'Hacı Bayram Camii');
    // The title is not duplicated inside its own location hierarchy.
    expect(labels.locationLabel, 'Ankara · Türkiye');
  });

  test(
    'explicit printed location override wins over source POI and place exactly',
    () {
      final labels = resolver.resolve(
        step: step(
          title: 'Akşam Yürüyüşü',
          poiName: 'Alaaddin Tepesi',
          placeName: 'Konya',
          locationLabel: 'Kullanıcının Yazdığı Özel Konum',
          locationLabelIsManual: true,
          countryName: 'Türkiye',
        ),
        copy: copy,
        localeTag: 'tr-TR',
      );

      expect(labels.locationLabel, 'Kullanıcının Yazdığı Özel Konum');
      expect(labels.countryName, 'Türkiye');
    },
  );

  test(
    'explicitly cleared manual location stays cleared after source refresh',
    () {
      final memory = SourceMemory(
        id: 'm1',
        title: 'Kaynak Başlık',
        poiName: 'Meclis Parkı',
        placeName: 'Tirana',
        countryId: 'AL',
        countryName: 'Arnavutluk',
        date: DateTime(2025, 7, 27),
      );
      final labels = resolver.resolve(
        step: step(
          title: 'Kaynak Başlık',
          locationLabel: '',
          locationLabelIsManual: true,
          countryId: null,
          countryName: null,
        ),
        memory: memory,
        copy: copy,
        localeTag: 'tr-TR',
      );

      expect(labels.locationLabel, isNull);
      expect(labels.countryId, 'AL');
      expect(labels.countryName, 'Arnavutluk');
    },
  );

  test('legacy empty generated date recovers from the source memory date', () {
    final memory = SourceMemory(
      id: 'm1',
      title: 'Kaynak Başlık',
      date: DateTime(2025, 7, 27),
    );
    final labels = resolver.resolve(
      step: step(
        title: 'Kaynak Başlık',
        dateLabel: '',
        dateLabelIsManual: false,
      ),
      memory: memory,
      copy: copy,
      localeTag: 'tr-TR',
    );

    expect(labels.dateLabel, isNotNull);
    expect(labels.dateLabel!.trim(), isNotEmpty);
  });

  test('explicitly cleared manual date stays cleared after source refresh', () {
    final memory = SourceMemory(
      id: 'm1',
      title: 'Kaynak Başlık',
      date: DateTime(2025, 7, 27),
    );
    final labels = resolver.resolve(
      step: step(
        title: 'Kaynak Başlık',
        dateLabel: '',
        dateLabelIsManual: true,
      ),
      memory: memory,
      copy: copy,
      localeTag: 'tr-TR',
    );

    expect(labels.dateLabel, isNull);
  });

  test(
    'deduplicates title, place, fallback location and country case-insensitively',
    () {
      final labels = resolver.resolve(
        step: step(
          title: 'Konya',
          placeName: 'konya',
          locationLabel: 'KONYA',
          countryName: 'Türkiye',
        ),
        copy: copy,
        localeTag: 'tr-TR',
      );

      expect(labels.title, 'Konya');
      expect(labels.locationLabel, 'Türkiye');
    },
  );

  test(
    'uses localized semantic fallback instead of hard-coded English Memory',
    () {
      final labels = resolver.resolve(
        step: step(title: '', countryId: null, countryName: null),
        copy: copy,
        localeTag: 'tr-TR',
      );

      expect(labels.title, 'Anı');
      expect(labels.locationLabel, isNull);
    },
  );
}
