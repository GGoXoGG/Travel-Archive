import 'package:shared_preferences/shared_preferences.dart';

/// Stores only the most recent search terms explicitly submitted by the user.
/// Results, locations, identities, and provider responses stay out of history.
class SearchHistoryService {
  static const _key = 'patch8_search_history_v1';
  static const maxEntries = 3;

  final SharedPreferences? _preferences;
  List<String> _volatileEntries = const <String>[];

  SearchHistoryService(SharedPreferences preferences)
    : _preferences = preferences;

  /// Session-only storage for isolated widget tests and other callers without
  /// application preferences. The main app supplies persistent storage.
  SearchHistoryService.inMemory() : _preferences = null;

  List<String> load() {
    final stored = _preferences?.getStringList(_key) ?? _volatileEntries;
    final seen = <String>{};
    final normalized = <String>[];

    for (final value in stored) {
      final query = _normalize(value);
      if (query == null || !seen.add(query.toLowerCase())) continue;
      normalized.add(query);
      if (normalized.length == maxEntries) break;
    }
    return List<String>.unmodifiable(normalized);
  }

  Future<List<String>> remember(String value) async {
    final query = _normalize(value);
    if (query == null) return load();

    final updated = <String>[query];
    for (final existing in load()) {
      if (existing.toLowerCase() != query.toLowerCase()) {
        updated.add(existing);
      }
      if (updated.length == maxEntries) break;
    }
    await _persist(updated);
    return List<String>.unmodifiable(updated);
  }

  Future<List<String>> remove(String value) async {
    final query = _normalize(value);
    if (query == null) return load();

    final updated = load()
        .where((item) => item.toLowerCase() != query.toLowerCase())
        .toList(growable: false);
    await _persist(updated);
    return List<String>.unmodifiable(updated);
  }

  Future<void> _persist(List<String> values) async {
    final preferences = _preferences;
    if (preferences == null) {
      _volatileEntries = List<String>.unmodifiable(values);
      return;
    }
    await preferences.setStringList(_key, values);
  }

  String? _normalize(String value) {
    final query = value.trim().replaceAll(RegExp(r'\s+'), ' ');
    return query.length < 2 ? null : query;
  }
}
