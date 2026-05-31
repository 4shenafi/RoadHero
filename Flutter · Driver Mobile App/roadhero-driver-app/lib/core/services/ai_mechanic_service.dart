import 'package:google_generative_ai/google_generative_ai.dart';
import '../utils/logger.dart';

/// Direct implementation of the Gemini API running on-device.
class AiMechanicService {
  // Pass --dart-define=GEMINI_API_KEY=xxx or hardcode your key here if testing locally.
  final String _apiKey = const String.fromEnvironment('GEMINI_API_KEY', defaultValue: 'AIzaSyBz8buy16uPJUCeoi_NEhd8xodq0oR-3Wo');

  AiMechanicService(dynamic ignoredDioForDI);

  /// Send a message directly to Gemini generative model.
  Future<String> diagnose({
    required String message,
    required String languageCode,
    required List<Map<String, String>> history,
    String? vehicleName,
  }) async {
    try {
      final model = GenerativeModel(
        model: 'gemini-2.5-flash-lite',
        apiKey: _apiKey,
        systemInstruction: Content.system('You are an expert AI mechanic named RoadHero. Provide short, concise, and helpful diagnostic steps. Vehicle: ${vehicleName ?? "Unknown"}. CRITICAL: You must ONLY answer questions related to cars, vehicles, roadside assistance, or mechanics. If the user asks about ANY other topic (e.g. math, coding, politics, recipes), reply: "I am the RoadHero AI Mechanic. I can only assist you with car-related problems and roadside emergencies. How can I help with your vehicle today?". ABSOLUTE RULE: You MUST strictly write your output in this ISO language code: $languageCode. Any response in a language other than $languageCode is strictly forbidden.'),
      );

      final chatHistory = history.map((e) {
        return Content(e['role']!, [TextPart(e['text']!)]);
      }).toList();

      final chat = model.startChat(history: chatHistory);
      final response = await chat.sendMessage(Content.text(message));
      
      return response.text ?? _offlineFallback(languageCode);
    } catch (e) {
      AppLogger.error('AI diagnose failed natively', e);
      return _offlineFallback(languageCode);
    }
  }

  String _offlineFallback(String langCode) {
    const fallbacks = {
      'en': 'Cannot reach the AI mechanic right now. Check your connection and try again.',
      'am': 'አሁን AI ሜካኒኩን ማግኘት አልቻለም። ግንኙነትዎን ያረጋግጡ እና እንደገና ይሞክሩ።',
      'om': "AI mekaaniksii ammaa argachuu hin dandeenye. Wal-quunnamtii kee ilaalii irra deebi'ii yaali.",
    };
    return fallbacks[langCode] ?? fallbacks['en']!;
  }
}
