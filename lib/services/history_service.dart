import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/history_entry.dart';
import '../models/analysis_result.dart';

/// Demonstrates local storage using SharedPreferences (course Phase 10.1).
/// Every completed analysis is saved here so the user can revisit past
/// results without re-running the (slow, local-model-based) analysis.
class HistoryService {
  static const String _key = 'analysis_history';

  Future<void> saveEntry(AnalysisResult result, String videoName) async {
    final prefs = await SharedPreferences.getInstance();
    final entry = HistoryEntry(
      result: result,
      timestamp: DateTime.now(),
      videoName: videoName,
    );

    final existing = await getHistory();
    existing.insert(0, entry); // newest first

    final encoded = jsonEncode(existing.map((e) => e.toJson()).toList());
    await prefs.setString(_key, encoded);
  }

  Future<List<HistoryEntry>> getHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];

    final List<dynamic> decoded = jsonDecode(raw);
    return decoded
        .map((e) => HistoryEntry.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
