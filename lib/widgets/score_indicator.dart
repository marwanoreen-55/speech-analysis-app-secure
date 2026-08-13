import 'package:flutter/material.dart';
import 'package:percent_indicator/percent_indicator.dart';
import '../theme/app_theme.dart';

class ScoreIndicator extends StatelessWidget {
  final String label;
  final int score;

  const ScoreIndicator({super.key, required this.label, required this.score});

  Color get _color {
    if (score >= 75) return AppTheme.secondaryColor;
    if (score >= 45) return Colors.orange;
    return AppTheme.errorColor;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CircularPercentIndicator(
          radius: 42,
          lineWidth: 8,
          percent: (score.clamp(0, 100)) / 100,
          center: Text(
            '$score',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          progressColor: _color,
          backgroundColor: _color.withOpacity(0.15),
          circularStrokeCap: CircularStrokeCap.round,
          animation: true,
          animationDuration: 900,
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: 90,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: AppTheme.subheading,
          ),
        ),
      ],
    );
  }
}
