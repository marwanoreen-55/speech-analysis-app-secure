class AnalysisResult {
  final VoiceAnalysis voiceAnalysis;
  final BodyLanguageAnalysis bodyLanguageAnalysis;
  final String overallSummary;
  final int overallConfidenceScore;

  AnalysisResult({
    required this.voiceAnalysis,
    required this.bodyLanguageAnalysis,
    required this.overallSummary,
    required this.overallConfidenceScore,
  });

  factory AnalysisResult.fromJson(Map<String, dynamic> json) {
    return AnalysisResult(
      voiceAnalysis: VoiceAnalysis.fromJson(json['voice_analysis'] ?? {}),
      bodyLanguageAnalysis:
          BodyLanguageAnalysis.fromJson(json['body_language_analysis'] ?? {}),
      overallSummary: json['overall_summary'] ?? 'No summary available.',
      overallConfidenceScore: json['overall_confidence_score'] is int
          ? json['overall_confidence_score']
          : int.tryParse('${json['overall_confidence_score']}') ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'voice_analysis': voiceAnalysis.toJson(),
      'body_language_analysis': bodyLanguageAnalysis.toJson(),
      'overall_summary': overallSummary,
      'overall_confidence_score': overallConfidenceScore,
    };
  }
}

class VoiceAnalysis {
  final String transcriptSummary;
  final String tone;
  final String pace;
  final int clarityScore;
  final List<String> fillerWordsDetected;
  final String sentiment;

  VoiceAnalysis({
    required this.transcriptSummary,
    required this.tone,
    required this.pace,
    required this.clarityScore,
    required this.fillerWordsDetected,
    required this.sentiment,
  });

  factory VoiceAnalysis.fromJson(Map<String, dynamic> json) {
    return VoiceAnalysis(
      transcriptSummary: json['transcript_summary'] ?? '',
      tone: json['tone'] ?? 'Unknown',
      pace: json['pace'] ?? 'Unknown',
      clarityScore: json['clarity_score'] is int
          ? json['clarity_score']
          : int.tryParse('${json['clarity_score']}') ?? 0,
      fillerWordsDetected: (json['filler_words_detected'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      sentiment: json['sentiment'] ?? 'Neutral',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'transcript_summary': transcriptSummary,
      'tone': tone,
      'pace': pace,
      'clarity_score': clarityScore,
      'filler_words_detected': fillerWordsDetected,
      'sentiment': sentiment,
    };
  }
}

class BodyLanguageAnalysis {
  final String posture;
  final String eyeContact;
  final String gestures;
  final String facialExpression;
  final int engagementScore;

  BodyLanguageAnalysis({
    required this.posture,
    required this.eyeContact,
    required this.gestures,
    required this.facialExpression,
    required this.engagementScore,
  });

  factory BodyLanguageAnalysis.fromJson(Map<String, dynamic> json) {
    return BodyLanguageAnalysis(
      posture: json['posture'] ?? 'Unknown',
      eyeContact: json['eye_contact'] ?? 'Unknown',
      gestures: json['gestures'] ?? 'Unknown',
      facialExpression: json['facial_expression'] ?? 'Unknown',
      engagementScore: json['engagement_score'] is int
          ? json['engagement_score']
          : int.tryParse('${json['engagement_score']}') ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'posture': posture,
      'eye_contact': eyeContact,
      'gestures': gestures,
      'facial_expression': facialExpression,
      'engagement_score': engagementScore,
    };
  }
}
