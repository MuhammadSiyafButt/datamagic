import 'dart:convert';

import 'package:http/http.dart' as http;

/// Gemini API client (optional).
///
/// API key is injected at build/run time via:
///   flutter run --dart-define=GEMINI_API_KEY=YOUR_KEY
/// Never hardcode the key in source.
class GeminiService {
  GeminiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const String _apiKey = String.fromEnvironment('GEMINI_API_KEY');
  static const String _model = String.fromEnvironment(
    'GEMINI_MODEL',
    defaultValue: 'gemini-2.0-flash',
  );

  bool get isConfigured => _apiKey.trim().isNotEmpty;

  /// Sends a question with dataset context and conversation history.
  /// Returns the model's text, or null on failure.
  Future<String?> ask({
    required String question,
    required String datasetSummary,
    required List<Map<String, String>> history, // {role: 'user'|'model', text: '...'}
  }) async {
    if (!isConfigured) return null;

    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent?key=$_apiKey',
    );

    final systemText =
        'You are DataMagic AI, a data analyst assistant inside a Flutter app. '
        'You answer questions about the user\'s currently uploaded CSV/Excel dataset. '
        'Rules:\n'
        '- Use ONLY the dataset summary and computed statistics provided. Do NOT invent numbers.\n'
        '- If a value is not available in the summary, say so clearly and suggest what to check.\n'
        '- Be clear, concise, and helpful. You may answer in English or Urdu based on the user\'s language.\n'
        '- You can explain trends, comparisons, quality issues, and recommendations, but base them on the provided facts.\n'
        '- When giving numbers, use the computed values from the summary.\n'
        '- Keep answers readable (short paragraphs or bullet points).';

    final contents = <Map<String, dynamic>>[
      {
        'role': 'user',
        'parts': [
          {'text': 'Dataset context (computed, authoritative):\n$datasetSummary'}
        ]
      },
      {
        'role': 'model',
        'parts': [
          {'text': 'I understand the dataset context. Ask me anything about it.'}
        ]
      },
      // include recent history (limit to last 10 turns)
      ...history.take(10).map((m) => {
            'role': m['role'] == 'model' ? 'model' : 'user',
            'parts': [
              {'text': m['text'] ?? ''}
            ]
          }),
      {
        'role': 'user',
        'parts': [
          {'text': question}
        ]
      },
    ];

    final body = {
      'systemInstruction': {
        'parts': [
          {'text': systemText}
        ]
      },
      'contents': contents,
      'generationConfig': {
        'temperature': 0.2,
        'maxOutputTokens': 800,
      }
    };

    try {
      final resp = await _client
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 25));

      if (resp.statusCode != 200) {
        return null;
      }
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      final candidates = data['candidates'] as List?;
      if (candidates == null || candidates.isEmpty) return null;
      final content = (candidates.first as Map)['content'] as Map?;
      final parts = content?['parts'] as List?;
      if (parts == null || parts.isEmpty) return null;
      final text = (parts.first as Map)['text']?.toString();
      if (text == null || text.trim().isEmpty) return null;
      return text.trim();
    } catch (_) {
      return null;
    }
  }
}
