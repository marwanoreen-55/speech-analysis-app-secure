import 'package:flutter/material.dart';
import 'theme/app_theme.dart';
import 'screens/splash_screen.dart';
import 'screens/home_screen.dart';
import 'screens/history_screen.dart';

void main() {
  runApp(const SpeechAnalysisApp());
}

class SpeechAnalysisApp extends StatelessWidget {
  const SpeechAnalysisApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Speech & Body Language Analyzer',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.themeData,
      // Named routes (course Phase 7.5). ResultsScreen is excluded here
      // since it requires an AnalysisResult argument passed directly via
      // Navigator.push, which is simpler for object-carrying navigation.
      initialRoute: '/',
      routes: {
        '/': (context) => const SplashScreen(),
        '/home': (context) => const HomeScreen(),
        '/history': (context) => const HistoryScreen(),
      },
    );
  }
}
