import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_adaptive_memory_surface_contract.dart';
import 'package:travel_archive/features/travel_book_v2/application/travel_book_narrative_layout_service.dart';

void main() {
  const service = TravelBookNarrativeLayoutService();

  test('short prose stays on a photo-bearing story page', () {
    const text =
        'A quiet afternoon in Konya with a short walk through the old city.';
    final plan = service.paginate(
      text,
      firstSlot: TravelBookNarrativeSlot.storyWithPhoto,
      localeTag: 'tr',
    );
    expect(plan.firstChunk, text);
    expect(plan.continuationChunks, isEmpty);
  });

  test('long prose splits without losing or duplicating words', () {
    final text = List.generate(
      90,
      (index) =>
          'Sentence $index remembers a different detail from the journey.',
    ).join(' ');
    final plan = service.paginate(
      text,
      firstSlot: TravelBookNarrativeSlot.duoCaption,
      localeTag: 'en',
    );
    expect(plan.continuationChunks, isNotEmpty);
    final sourceWords = text.split(RegExp(r'\s+'));
    final resultWords = [
      plan.firstChunk,
      ...plan.continuationChunks,
    ].join(' ').split(RegExp(r'\s+'));
    expect(resultWords, sourceWords);
  });

  test(
    'pathological unbroken token is losslessly paginated and every chunk fits',
    () {
      final token = List.filled(1800, 'A').join();
      final plan = service.paginate(
        token,
        firstSlot: TravelBookNarrativeSlot.duoCaption,
        localeTag: 'en',
      );
      final chunks = <String>[plan.firstChunk, ...plan.continuationChunks];

      expect(chunks.length, greaterThan(1));
      expect(chunks.join(), token);
      expect(chunks.every((chunk) => chunk.isNotEmpty), isTrue);
      expect(
        service.fits(
          chunks.first,
          slot: TravelBookNarrativeSlot.duoCaption,
          localeTag: 'en',
        ),
        isTrue,
      );
      for (final chunk in chunks.skip(1)) {
        expect(
          service.fits(
            chunk,
            slot: TravelBookNarrativeSlot.continuation,
            localeTag: 'en',
          ),
          isTrue,
        );
      }
    },
  );

  test(
    'paginator never appends knowingly overflowing remainder as a continuation',
    () {
      final source = File(
        'lib/features/travel_book_v2/application/travel_book_narrative_layout_service.dart',
      ).readAsStringSync();

      expect(source, isNot(contains('continuation.add(remaining)')));
      expect(
        source,
        contains('narrative cannot fit any continuation text without clipping'),
      );
      expect(
        source,
        contains(
          "return best > 0 ? String.fromCharCodes(runes.take(best)) : '';",
        ),
      );
    },
  );

  test('RTL locales are measured through the same deterministic contract', () {
    const text = 'هذه جملة اختبارية قصيرة لصفحة كتاب السفر.';
    expect(
      service.fits(
        text,
        slot: TravelBookNarrativeSlot.storyWithPhoto,
        localeTag: 'ar',
      ),
      isTrue,
    );
  });

  test(
    'long title and location reduce story note capacity instead of clipping prose',
    () {
      final text = List.generate(
        48,
        (index) =>
            'Detail $index belongs to the same carefully preserved memory.',
      ).join(' ');
      final compact = service.paginate(
        text,
        firstSlot: TravelBookNarrativeSlot.storyWithPhoto,
        localeTag: 'en',
        context: const TravelBookNarrativeContext(title: 'Konya'),
      );
      final crowded = service.paginate(
        text,
        firstSlot: TravelBookNarrativeSlot.storyWithPhoto,
        localeTag: 'en',
        context: const TravelBookNarrativeContext(
          title:
              'A Very Long Memory Title That Wraps Across Several Editorial Lines',
          locationLabel:
              'A similarly long location label in the old city centre',
          hasCountryLabel: true,
        ),
      );

      expect(crowded.firstChunk.length, lessThan(compact.firstChunk.length));
      expect(
        [
          crowded.firstChunk,
          ...crowded.continuationChunks,
        ].where((chunk) => chunk.isNotEmpty).join(' ').split(RegExp(r'\s+')),
        text.split(RegExp(r'\s+')),
      );
    },
  );

  test(
    'continuation capacity is prose-only and independent of opener metadata',
    () {
      final prose = List<String>.generate(
        180,
        (index) => 'Continuation detail $index stays on the prose surface.',
      ).join(' ');
      const compactContext = TravelBookNarrativeContext(title: 'Konya');
      final crowdedContext = TravelBookNarrativeContext(
        title: List<String>.filled(
          20,
          'Extremely Long Localized Memory Title',
        ).join(' '),
        locationLabel: List<String>.filled(
          20,
          'very long historic district location',
        ).join(' '),
        countryLabel: List<String>.filled(12, 'Long Country Label').join(' '),
        hasSupplementalMetadata: true,
        tripDayLabel: 'Day 123456',
        temperatureLabel: '123 °C',
        rating: 5,
      );

      final compact = service.paginate(
        prose,
        firstSlot: TravelBookNarrativeSlot.continuation,
        localeTag: 'en',
        context: compactContext,
      );
      final crowded = service.paginate(
        prose,
        firstSlot: TravelBookNarrativeSlot.continuation,
        localeTag: 'en',
        context: crowdedContext,
      );

      expect(crowded.firstChunk, compact.firstChunk);
      expect(crowded.continuationChunks, compact.continuationChunks);
      expect(
        service.metadataFits(
          slot: TravelBookNarrativeSlot.continuation,
          localeTag: 'en',
          context: crowdedContext,
        ),
        isTrue,
      );
    },
  );

  test(
    'single-photo compact metadata is measured against the actual narrow side card',
    () {
      expect(
        TravelBookAdaptiveMemorySurfaceContract.heroCompactTextWidth,
        lessThan(
          TravelBookAdaptiveMemorySurfaceContract.captionTextBaseWidth * 0.68,
        ),
      );

      String? differentialTitle;
      for (var words = 4; words <= 40; words++) {
        final title = List<String>.filled(words, 'Heritage').join(' ');
        final context = TravelBookNarrativeContext(title: title);
        final openStoryFits = service.metadataFits(
          slot: TravelBookNarrativeSlot.heroCaptionStory,
          localeTag: 'en',
          context: context,
        );
        final compactFits = service.metadataFits(
          slot: TravelBookNarrativeSlot.heroCaptionCompactMetadata,
          localeTag: 'en',
          context: context,
        );
        if (openStoryFits && !compactFits) {
          differentialTitle = title;
          break;
        }
      }

      expect(
        differentialTitle,
        isNotNull,
        reason:
            'fixture must prove the compact side card is stricter than the open-story caption',
      );
    },
  );

  test(
    'landscape hero caption uses a conservative preview-safe text budget',
    () {
      final text = List.generate(
        30,
        (index) => 'Landscape sentence $index keeps the image uncropped.',
      ).join(' ');
      final plan = service.paginate(
        text,
        firstSlot: TravelBookNarrativeSlot.heroCaptionStory,
        localeTag: 'en',
        context: const TravelBookNarrativeContext(
          title: 'Wide Bosphorus Evening',
          locationLabel: 'Istanbul · Türkiye',
          hasCountryLabel: true,
        ),
      );

      expect(plan.firstChunk, isNotEmpty);
      expect(plan.continuationChunks, isNotEmpty);
      expect(
        [
          plan.firstChunk,
          ...plan.continuationChunks,
        ].join(' ').split(RegExp(r'\s+')),
        text.split(RegExp(r'\s+')),
      );
    },
  );

  test('grid narrative budget includes title, location and metadata footprint', () {
    const note =
        'Kısa bir akşam notu iki fotoğrafın yanında rahatça okunabilmeli.';
    expect(
      service.fits(
        note,
        slot: TravelBookNarrativeSlot.duoCaption,
        localeTag: 'tr-TR',
        context: const TravelBookNarrativeContext(
          title: 'Konya Akşamı',
          locationLabel: 'Alaaddin Tepesi',
        ),
      ),
      isTrue,
    );

    expect(
      service.fits(
        note,
        slot: TravelBookNarrativeSlot.duoCaption,
        localeTag: 'tr-TR',
        context: const TravelBookNarrativeContext(
          title:
              'Çok Uzun Bir Anı Başlığı Çok Uzun Bir Anı Başlığı Çok Uzun Bir Anı Başlığı Çok Uzun Bir Anı Başlığı Çok Uzun Bir Anı Başlığı Çok Uzun Bir Anı Başlığı Çok Uzun Bir Anı Başlığı Çok Uzun Bir Anı Başlığı',
          locationLabel:
              'Çok uzun bir konum açıklaması eski şehir merkezinin tamamını ayrıntılı biçimde tarif ediyor',
          dateLabel: '7 Ağustos 2026',
          hasCountryLabel: true,
          hasSupplementalMetadata: true,
        ),
      ),
      isFalse,
    );
  });

  test('hero caption metadata reduces body capacity without losing prose', () {
    final text = List.generate(
      18,
      (index) => 'Wide-photo detail $index remains part of the same memory.',
    ).join(' ');
    final simple = service.paginate(
      text,
      firstSlot: TravelBookNarrativeSlot.heroCaptionStory,
      localeTag: 'en',
      context: const TravelBookNarrativeContext(title: 'Evening'),
    );
    final crowded = service.paginate(
      text,
      firstSlot: TravelBookNarrativeSlot.heroCaptionStory,
      localeTag: 'en',
      context: const TravelBookNarrativeContext(
        title: 'A Long Evening Across the Historic Waterfront',
        locationLabel: 'Historic waterfront district',
        dateLabel: 'August 7, 2026',
        hasCountryLabel: true,
        hasSupplementalMetadata: true,
      ),
    );

    expect(
      crowded.firstChunk.length,
      lessThanOrEqualTo(simple.firstChunk.length),
    );
    expect(
      [
        crowded.firstChunk,
        ...crowded.continuationChunks,
      ].where((chunk) => chunk.isNotEmpty).join(' ').split(RegExp(r'\s+')),
      text.split(RegExp(r'\s+')),
    );
  });

  test('metadata fit is validated even when the narrative body is empty', () {
    const safe = TravelBookNarrativeContext(
      title: 'Konya Akşamı',
      locationLabel: 'Alaaddin Tepesi',
    );
    const unsafe = TravelBookNarrativeContext(
      title:
          'Çok Uzun Bir Anı Başlığı Çok Uzun Bir Anı Başlığı Çok Uzun Bir Anı Başlığı Çok Uzun Bir Anı Başlığı Çok Uzun Bir Anı Başlığı Çok Uzun Bir Anı Başlığı Çok Uzun Bir Anı Başlığı Çok Uzun Bir Anı Başlığı',
      locationLabel:
          'Eski şehir merkezindeki çok uzun ve ayrıntılı konum açıklaması bütün mahalleyi tarif etmeye devam ediyor',
      dateLabel: '7 Ağustos 2026',
      hasCountryLabel: true,
      hasSupplementalMetadata: true,
    );

    expect(
      service.metadataFits(
        slot: TravelBookNarrativeSlot.duoCaption,
        localeTag: 'tr-TR',
        context: safe,
      ),
      isTrue,
    );
    expect(
      service.fits(
        '',
        slot: TravelBookNarrativeSlot.duoCaption,
        localeTag: 'tr-TR',
        context: unsafe,
      ),
      isFalse,
    );
    expect(
      service.metadataFits(
        slot: TravelBookNarrativeSlot.duoCaption,
        localeTag: 'tr-TR',
        context: unsafe,
      ),
      isFalse,
    );
  });

  test(
    'adaptive footer wrapping consumes real narrative height instead of clipping',
    () {
      final text = List.generate(
        80,
        (index) =>
            'Footer-aware detail $index must remain lossless across pages.',
      ).join(' ');
      final simple = service.paginate(
        text,
        firstSlot: TravelBookNarrativeSlot.heroCaptionStory,
        localeTag: 'tr-TR',
        context: const TravelBookNarrativeContext(title: 'Akşam Yolculuğu'),
      );
      final richFooter = service.paginate(
        text,
        firstSlot: TravelBookNarrativeSlot.heroCaptionStory,
        localeTag: 'tr-TR',
        context: const TravelBookNarrativeContext(
          title: 'Akşam Yolculuğu',
          dateLabel: '27 Temmuz 2026 Pazartesi',
          temperatureLabel: '24 °C',
          weatherIconKey: 'clear_day',
          rating: 5,
          tripDayLabel: 'Yolculuğun 12. günü',
          hasSupplementalMetadata: true,
        ),
      );

      expect(richFooter.firstChunk.length, lessThan(simple.firstChunk.length));
      expect(
        [
          richFooter.firstChunk,
          ...richFooter.continuationChunks,
        ].join(' ').split(RegExp(r'\s+')),
        text.split(RegExp(r'\s+')),
      );
    },
  );

  test('adaptive footer fails closed when a semantic chip cannot fit', () {
    final context = TravelBookNarrativeContext(
      title: 'Konya',
      tripDayLabel: List.filled(30, 'çok-uzun-gün-etiketi').join(' '),
      hasSupplementalMetadata: true,
    );

    expect(
      service.metadataFits(
        slot: TravelBookNarrativeSlot.duoCaption,
        localeTag: 'tr-TR',
        context: context,
      ),
      isFalse,
    );
  });

  test(
    'story metadata grows beyond the old fixed title strip without clipping',
    () {
      const context = TravelBookNarrativeContext(
        title:
            'A title that keeps going beyond the old fixed editorial heading strip while remaining physically valid on the page',
        locationLabel: 'A normal location with a second descriptive phrase',
        countryLabel: 'Türkiye',
        hasCountryLabel: true,
        photoAspectRatio: 0.5,
      );

      expect(
        service.metadataFits(
          slot: TravelBookNarrativeSlot.storyTextOnly,
          localeTag: 'en',
          context: context,
        ),
        isTrue,
      );
    },
  );

  test('story metadata resolver returns the largest readable bounded scale', () {
    ({TravelBookNarrativeContext context, double scale})? fixture;
    for (var count = 4; count <= 180; count += 2) {
      final context = TravelBookNarrativeContext(
        title: List<String>.filled(count, 'Extraordinary').join(' '),
        locationLabel: 'Tirana · Albania',
        countryLabel: 'Albania',
        hasCountryLabel: true,
      );
      final scale = service.resolveStoryMetadataScale(
        slot: TravelBookNarrativeSlot.storyTextOnly,
        localeTag: 'en',
        context: context,
      );
      if (scale != null && scale < 1.0) {
        fixture = (context: context, scale: scale);
        break;
      }
    }
    expect(fixture, isNotNull);
    final resolved = fixture!;
    expect(
      service.metadataFits(
        slot: TravelBookNarrativeSlot.storyTextOnly,
        localeTag: 'en',
        context: resolved.context,
        metadataScale: resolved.scale,
      ),
      isTrue,
    );
    expect(
      resolved.scale,
      greaterThanOrEqualTo(
        TravelBookNarrativeLayoutService.minimumStoryMetadataScale,
      ),
    );

    const candidates = <double>[1.0, 0.94, 0.88, 0.82, 0.76, 0.70, 0.66];
    final selectedIndex = candidates.indexOf(resolved.scale);
    expect(selectedIndex, greaterThan(0));
    for (final larger in candidates.take(selectedIndex)) {
      expect(
        service.metadataFits(
          slot: TravelBookNarrativeSlot.storyTextOnly,
          localeTag: 'en',
          context: resolved.context,
          metadataScale: larger,
        ),
        isFalse,
        reason:
            'resolver must choose the first/largest scale that physically fits',
      );
    }
  });

  test(
    'requiring body capacity never returns a scale that leaves prose with zero lines',
    () {
      for (var count = 4; count <= 180; count += 2) {
        final context = TravelBookNarrativeContext(
          title: List<String>.filled(count, 'Detailed Heading').join(' '),
          locationLabel: 'Historic centre · Türkiye',
          countryLabel: 'Türkiye',
          hasCountryLabel: true,
        );
        final scale = service.resolveStoryMetadataScale(
          slot: TravelBookNarrativeSlot.storyTextOnly,
          localeTag: 'en',
          context: context,
          requireBodyCapacity: true,
        );
        if (scale == null) continue;
        expect(
          service.hasBodyCapacity(
            slot: TravelBookNarrativeSlot.storyTextOnly,
            localeTag: 'en',
            context: context,
            metadataScale: scale,
          ),
          isTrue,
        );
      }
    },
  );

  test(
    'story metadata still fails closed when it consumes the physical page',
    () {
      final context = TravelBookNarrativeContext(
        title: List.filled(90, 'Overflowing editorial heading').join(' '),
        locationLabel: List.filled(30, 'very long location').join(' '),
        countryLabel: 'Türkiye',
        hasCountryLabel: true,
      );

      expect(
        service.metadataFits(
          slot: TravelBookNarrativeSlot.storyTextOnly,
          localeTag: 'en',
          context: context,
        ),
        isFalse,
      );
    },
  );
}
