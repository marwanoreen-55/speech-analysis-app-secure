import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/speech_analysis_service.dart';
import '../services/history_service.dart';
import '../theme/app_theme.dart';
import '../widgets/custom_upload_button.dart';
import 'results_screen.dart';
import 'history_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  File? _selectedVideo;
  bool _isAnalyzing = false;
  String? _errorMessage;

  final _picker = ImagePicker();
  final _service = SpeechAnalysisService();
  final _historyService = HistoryService();

  Future<void> _pickVideo() async {
    final XFile? picked = await _picker.pickVideo(source: ImageSource.gallery);
    if (picked != null) {
      setState(() {
        _selectedVideo = File(picked.path);
        _errorMessage = null;
      });

      // SnackBar feedback (course Phase 8.1)
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Video selected: ${picked.name}'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _confirmAndAnalyze() async {
    if (_selectedVideo == null) return;

    // AlertDialog confirmation before starting analysis (course Phase 8.2)
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Start Analysis?'),
        content: const Text(
            'This video will be sent to the local analysis server on your '
            'network. Processing may take a minute since it runs on local '
            'AI models. Continue?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Analyze'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      _analyze();
    }
  }

  Future<void> _analyze() async {
    if (_selectedVideo == null) return;

    setState(() {
      _isAnalyzing = true;
      _errorMessage = null;
    });

    try {
      final result = await _service.analyzeVideo(_selectedVideo!);

      // Save to local history (SharedPreferences - course Phase 10.1)
      await _historyService.saveEntry(
        result,
        _selectedVideo!.path.split('/').last,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Analysis complete - saved to history')),
      );

      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ResultsScreen(result: result)),
      );
    } catch (e) {
      setState(() => _errorMessage = 'Analysis failed: $e');
    } finally {
      if (mounted) setState(() => _isAnalyzing = false);
    }
  }

  void _showAboutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('About this App'),
        content: const Text(
            'Speech & Body Language Analyzer\n\n'
            'Built with Flutter & Dart. Voice and body language are '
            'analyzed using AI models running locally on a Python server '
            '(Hugging Face models) rather than a cloud API.\n\n'
            'Developed as a university mobile application development project.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Speech & Body Language Analyzer')),
      // Drawer navigation (course Phase 7.8)
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(color: AppTheme.primaryColor),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: const [
                  Icon(Icons.record_voice_over_rounded,
                      color: Colors.white, size: 40),
                  SizedBox(height: 10),
                  Text('Speech Analyzer',
                      style: TextStyle(color: Colors.white, fontSize: 18)),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.home_outlined),
              title: const Text('Home'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.history),
              title: const Text('History'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const HistoryScreen()),
                );
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('About'),
              onTap: () {
                Navigator.pop(context);
                _showAboutDialog();
              },
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Upload a video', style: AppTheme.heading),
              const SizedBox(height: 6),
              const Text(
                'We\'ll analyze the speaker\'s voice, speech content, '
                'and body language using locally-run AI models.',
                style: AppTheme.subheading,
              ),
              const SizedBox(height: 24),
              CustomUploadButton(
                onTap: _isAnalyzing ? () {} : _pickVideo,
                fileName: _selectedVideo?.path.split('/').last,
              ),
              const SizedBox(height: 20),
              if (_errorMessage != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.errorColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(color: AppTheme.errorColor),
                  ),
                ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: (_selectedVideo == null || _isAnalyzing)
                      ? null
                      : _confirmAndAnalyze,
                  child: _isAnalyzing
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Analyze Video'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
