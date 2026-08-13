import 'package:flutter/material.dart';
import '../models/analysis_result.dart';
import '../theme/app_theme.dart';
import '../widgets/score_indicator.dart';
import '../widgets/info_row_card.dart';

class ResultsScreen extends StatelessWidget {
  final AnalysisResult result;

  const ResultsScreen({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    final voice = result.voiceAnalysis;
    final body = result.bodyLanguageAnalysis;

    return Scaffold(
      appBar: AppBar(title: const Text('Analysis Results')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    ScoreIndicator(
                      label: 'Overall',
                      score: result.overallConfidenceScore,
                    ),
                    ScoreIndicator(
                      label: 'Voice Clarity',
                      score: voice.clarityScore,
                    ),
                    ScoreIndicator(
                      label: 'Engagement',
                      score: body.engagementScore,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(result.overallSummary, style: AppTheme.subheading),
            const SizedBox(height: 24),

            const Text('🎙️ Voice Analysis', style: AppTheme.heading),
            const SizedBox(height: 8),
            InfoRowCard(
              icon: Icons.record_voice_over,
              title: 'Tone',
              description: voice.tone,
            ),
            InfoRowCard(
              icon: Icons.speed,
              title: 'Pace',
              description: voice.pace,
            ),
            InfoRowCard(
              icon: Icons.sentiment_satisfied_alt,
              title: 'Sentiment',
              description: voice.sentiment,
            ),
            InfoRowCard(
              icon: Icons.summarize,
              title: 'Transcript Summary',
              description: voice.transcriptSummary,
            ),
            if (voice.fillerWordsDetected.isNotEmpty)
              InfoRowCard(
                icon: Icons.warning_amber_rounded,
                title: 'Filler Words Detected',
                description: voice.fillerWordsDetected.join(', '),
                iconColor: Colors.orange,
              ),

            const SizedBox(height: 24),
            const Text('🕺 Body Language Analysis', style: AppTheme.heading),
            const SizedBox(height: 8),
            InfoRowCard(
              icon: Icons.accessibility_new,
              title: 'Posture',
              description: body.posture,
            ),
            InfoRowCard(
              icon: Icons.remove_red_eye,
              title: 'Eye Contact',
              description: body.eyeContact,
            ),
            InfoRowCard(
              icon: Icons.back_hand,
              title: 'Gestures',
              description: body.gestures,
            ),
            InfoRowCard(
              icon: Icons.emoji_emotions,
              title: 'Facial Expression',
              description: body.facialExpression,
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}
