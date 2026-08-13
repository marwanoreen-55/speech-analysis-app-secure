import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/analysis_result.dart';

/// This service sends the video to a LOCAL Python server running on the
/// laptop (see the `local_server/` folder). That server loads Hugging Face
/// models (Whisper for speech-to-text, an emotion classifier for tone/
/// sentiment, and a facial-expression model for body language) and runs
/// them locally -- NO cloud AI API is called from this app.
///
/// SECURITY (MAESTRO-inspired hardening):
/// Every request includes a shared API key header (X-API-Key). The local
/// server rejects any request that doesn't present the correct key, which
/// prevents other devices on the same network from calling the analysis
/// server without authorization.
///
/// SETUP REQUIRED:
/// 1. Run the Python server on your laptop (see local_server/README.md)
/// 2. Find laptop's local IP address (e.g. 192.168.1.7) using
///    `ipconfig` (Windows)
/// 3. Make sure  phone and laptop are on the SAME WiFi network
/// 4. Replace the IP address below with laptop's actual IP
/// 5. Make sure `apiKey` below matches the API_KEY value in local_server/server.py
class SpeechAnalysisService {
  // TODO: Replacing with my laptop's local IP address + port 8000
  // Example: 'http://192.168.1.7:8000/analyze'
  static const String baseUrl = 'http://192.168.1.7:8000/analyze';

  // TODO: Must match API_KEY in local_server/server.py exactly.
  static const String apiKey = 'myapp2026secret';

  Future<AnalysisResult> analyzeVideo(File videoFile) async {
    final uri = Uri.parse(baseUrl);
    final request = http.MultipartRequest('POST', uri);

    // Shared-secret authentication header (see server.py verify_api_key)
    request.headers['X-API-Key'] = apiKey;

    request.files.add(
      await http.MultipartFile.fromPath('video', videoFile.path),
    );

    final streamedResponse = await request.send().timeout(
          const Duration(minutes: 5), // local model inference can take time
        );
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 401) {
      throw Exception(
          'Authentication failed. Check that the API key in this app matches the server.');
    }
    if (response.statusCode == 429) {
      throw Exception('Too many requests. Please wait a moment and try again.');
    }
    if (response.statusCode == 413) {
      throw Exception('Video file is too large. Please use a shorter clip.');
    }
    if (response.statusCode != 200) {
      throw Exception(
          'Local server request failed (${response.statusCode}): ${response.body}');
    }

    final Map<String, dynamic> resultJson = jsonDecode(response.body);
    return AnalysisResult.fromJson(resultJson);
  }
}
