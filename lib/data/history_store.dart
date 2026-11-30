import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class HistoryStore {
  HistoryStore(this.prefs);
  final SharedPreferences prefs;
  List<Map<String, dynamic>> read(String key) {
    final raw = prefs.getString(key);
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> append(String key, Map<String, dynamic> row) async {
    final rows = [row, ...read(key)].take(100).toList();
    if (!await prefs.setString(key, jsonEncode(rows))) {
      throw StateError('Не удалось сохранить историю.');
    }
  }
}
