import 'package:intl/intl.dart';

import '../domain/travel_book_editorial_copy.dart';
import 'travel_book_source_service.dart';

class EditorialTextAssessment {
  final String displayTitle;
  final String? displayNote;
  final bool weakTitle;
  final bool weakNote;
  final double titleStrength;
  final double noteStrength;

  const EditorialTextAssessment({
    required this.displayTitle,
    required this.displayNote,
    required this.weakTitle,
    required this.weakNote,
    required this.titleStrength,
    required this.noteStrength,
  });

  bool get prefersMinimalCaption => weakTitle && weakNote;
}

class TravelBookEditorialFilterService {
  const TravelBookEditorialFilterService();

  EditorialTextAssessment assessMemory(
    SourceMemory memory, {
    String localeTag = 'en',
  }) {
    final rawTitle = _normalizeTitle(memory.title);
    final rawNote = _normalizeNote(memory.note);

    final weakTitle = _isWeakTitle(rawTitle);
    final weakNote = _isWeakNote(rawNote);

    return EditorialTextAssessment(
      displayTitle: weakTitle
          ? _fallbackTitle(memory, rawTitle: rawTitle, localeTag: localeTag)
          : rawTitle!,
      displayNote: weakNote ? null : rawNote,
      weakTitle: weakTitle,
      weakNote: weakNote,
      titleStrength: _titleStrength(rawTitle),
      noteStrength: _noteStrength(rawNote),
    );
  }

  String buildChapterSummary({
    required List<SourceMemory> memories,
    required String localeTag,
  }) {
    if (memories.isEmpty) return '';
    final places = memories
        .map((memory) => memory.poiName ?? memory.placeName)
        .whereType<String>()
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toSet()
        .take(3)
        .toList(growable: false);
    final copy = TravelBookEditorialCopy.forLocale(localeTag);
    final parts = <String>[
      '${memories.length} ${copy.summaryMemoryCountLabel(memories.length)}',
      if (places.isNotEmpty) places.join(' - '),
    ];
    return parts.join(' - ');
  }

  String _fallbackTitle(
    SourceMemory memory, {
    required String? rawTitle,
    required String localeTag,
  }) {
    final poiName = memory.poiName?.trim();
    if (poiName != null && poiName.isNotEmpty) {
      return poiName;
    }
    final placeName = memory.placeName?.trim();
    if (placeName != null && placeName.isNotEmpty) {
      return '$placeName - ${_formatFallbackDate(memory.date, localeTag)}';
    }
    if (memory.countryName != null && memory.countryName!.trim().isNotEmpty) {
      return _memoryFromCountry(memory.countryName!.trim(), localeTag);
    }
    return _travelMemoryLabel(localeTag);
  }

  String _memoryFromCountry(String country, String localeTag) {
    return switch (_languageCode(localeTag)) {
      'tr' => '$country anısı',
      'es' => 'Recuerdo de $country',
      'fr' => 'Souvenir de $country',
      'de' => 'Erinnerung aus $country',
      'pt' => 'Memória de $country',
      'zh' => '来自$country的回忆',
      'ja' => '$countryの思い出',
      'ko' => '$country에서의 추억',
      _ => 'Memory from $country',
    };
  }

  String _travelMemoryLabel(String localeTag) {
    return switch (_languageCode(localeTag)) {
      'tr' => 'Seyahat Anısı',
      'es' => 'Recuerdo de viaje',
      'fr' => 'Souvenir de voyage',
      'de' => 'Reiseerinnerung',
      'pt' => 'Memória de viagem',
      'zh' => '旅行回忆',
      'ja' => '旅の思い出',
      'ko' => '여행 추억',
      _ => 'Travel Memory',
    };
  }

  String _languageCode(String localeTag) =>
      localeTag.toLowerCase().replaceAll('_', '-').split('-').first;

  bool _isWeakTitle(String? value) {
    if (value == null || value.isEmpty) return true;
    final runeLength = value.runes.length;
    if (runeLength < 4 && !_supportsCompactTitle(value)) return true;
    if (_isNumericLike(value)) return true;
    if (_looksLikeGibberish(value)) return true;
    if (_hasRepeatedTokens(value)) return true;
    if (_isLowInformationTitle(value)) return true;
    if (_noiseRatio(value) > 0.35) return true;
    return false;
  }

  bool _isWeakNote(String? value) {
    if (value == null || value.isEmpty) return true;
    if (value.length < 12) return true;
    if (_isNumericLike(value)) return true;
    if (_looksLikeGibberish(value)) return true;
    if (_noiseRatio(value) > 0.42) return true;
    if (!_looksSentenceLike(value) && value.length < 28) return true;
    return false;
  }

  double _titleStrength(String? value) {
    if (value == null || value.isEmpty) return 0;
    var score = 100.0;
    if (value.runes.length < 6 && !_supportsCompactTitle(value)) score -= 28;
    if (_isNumericLike(value)) score -= 45;
    if (_looksLikeGibberish(value)) score -= 35;
    if (_hasRepeatedTokens(value)) score -= 28;
    if (_isLowInformationTitle(value)) score -= 24;
    score -= _noiseRatio(value) * 35;
    return score.clamp(0, 100).toDouble();
  }

  double _noteStrength(String? value) {
    if (value == null || value.isEmpty) return 0;
    var score = 100.0;
    if (value.length < 20) score -= 25;
    if (value.length < 12) score -= 25;
    if (_isNumericLike(value)) score -= 45;
    if (_looksLikeGibberish(value)) score -= 35;
    if (!_looksSentenceLike(value)) score -= 20;
    score -= _noiseRatio(value) * 30;
    return score.clamp(0, 100).toDouble();
  }

  bool _isNumericLike(String value) {
    final normalized = value.replaceAll(RegExp(r'\s+'), '');
    return normalized.isNotEmpty &&
        normalized.replaceAll(RegExp(r'[0-9\-_/.:]'), '').isEmpty;
  }

  bool _looksLikeGibberish(String value) {
    final normalized = value.toLowerCase().replaceAll(RegExp(r'\s+'), '');
    if (normalized.isEmpty) return true;
    if (_uniqueCharRatio(normalized) < 0.28) return true;
    if (RegExp(r'(.)\1{3,}').hasMatch(normalized)) return true;
    if (RegExp(r'([a-z0-9]{2,})\1{2,}').hasMatch(normalized)) return true;
    return false;
  }

  bool _looksSentenceLike(String value) {
    if (RegExp(r'[.!?]').hasMatch(value)) return true;
    if (value.contains(' ') && value.length >= 18) return true;
    if (_containsCompactScript(value) && value.runes.length >= 10) return true;
    return _uniqueCharRatio(value) > 0.4 && value.length >= 24;
  }

  bool _hasRepeatedTokens(String value) {
    final tokens = value
        .toLowerCase()
        .split(RegExp(r'[\s\-_]+'))
        .where((token) => token.isNotEmpty)
        .toList(growable: false);
    if (tokens.length < 2) return false;
    final unique = tokens.toSet();
    if (unique.length == 1) return true;
    if (tokens.length <= 3 &&
        unique.length == 2 &&
        tokens.where((token) => token.length <= 3).length >= 2) {
      return true;
    }
    return false;
  }

  bool _isLowInformationTitle(String value) {
    final normalized = value
        .replaceAll(
          RegExp(
            r'[^0-9A-Za-z\u00C0-\u024F\u0400-\u04FF\u0590-\u05FF\u0600-\u06FF\u3040-\u30FF\u3400-\u9FFF\uAC00-\uD7AF]',
          ),
          '',
        )
        .toLowerCase();
    if (normalized.isEmpty) return true;
    final digitCount = normalized.runes
        .where((rune) => rune >= 0x30 && rune <= 0x39)
        .length;
    final digitRatio = digitCount / normalized.runes.length;
    if (digitRatio >= 0.2 && normalized.runes.length <= 12) {
      return true;
    }
    if (normalized.runes.length <= 12 &&
        _uniqueCharRatio(normalized) < 0.55 &&
        !_supportsCompactTitle(value)) {
      return true;
    }
    return false;
  }

  bool _supportsCompactTitle(String value) {
    return _containsCompactScript(value) && value.runes.length >= 2;
  }

  bool _containsCompactScript(String value) {
    return RegExp(r'[\u3040-\u30FF\u3400-\u9FFF\uAC00-\uD7AF]').hasMatch(value);
  }

  double _uniqueCharRatio(String value) {
    if (value.isEmpty) return 0;
    final chars = value.runes.toSet();
    return chars.length / value.runes.length;
  }

  double _noiseRatio(String value) {
    if (value.isEmpty) return 1;
    final noiseCount = value.runes.where((rune) {
      final char = String.fromCharCode(rune);
      return RegExp(
        r'[^0-9A-Za-z\u00C0-\u024F\u0400-\u04FF\u0590-\u05FF\u0600-\u06FF\u3040-\u30FF\u3400-\u9FFF\s]',
      ).hasMatch(char);
    }).length;
    return noiseCount / value.runes.length;
  }

  String? _normalizeTitle(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed.replaceAll(RegExp(r'\s+'), ' ');
  }

  String? _normalizeNote(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'([!?.,])\1{1,}'), r'$1')
        .trim();
  }

  String _formatFallbackDate(DateTime date, String localeTag) {
    try {
      return DateFormat.yMMMd(localeTag).format(date);
    } catch (_) {
      return DateFormat.yMMMd().format(date);
    }
  }
}
