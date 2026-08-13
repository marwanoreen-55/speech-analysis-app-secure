import 'analysis_result.dart';

/// Wraps an AnalysisResult with a timestamp and video name so it can be
/// stored locally (via SharedPreferences) and shown in the History screen.
class HistoryEntry {
  final AnalysisResult result;
  final DateTime timestamp;
  final String videoName;

  HistoryEntry({
    required this.result,
    required this.timestamp,
    required this.videoName,
  });

  factory HistoryEntry.fromJson(Map<String, dynamic> json) {
    return HistoryEntry(
      result: AnalysisResult.fromJson(json['result']),
      timestamp: DateTime.parse(json['timestamp']),
      videoName: json['video_name'] ?? 'video',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'result': result.toJson(),
      'timestamp': timestamp.toIso8601String(),
      'video_name': videoName,
    };
  }
}
