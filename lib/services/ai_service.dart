import 'dart:io';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

class VibeCheckResult {
  final int score;
  final String comment;
  final String rawResponse;

  VibeCheckResult({required this.score, required this.comment, required this.rawResponse});
}

class AiService {
  static final String _apiKey = dotenv.env['GEMINI_API_KEY'] ?? '';
  
  static final GenerativeModel _model = GenerativeModel(
    model: 'gemini-1.5-flash',
    apiKey: _apiKey,
    systemInstruction: Content.system('''
Act as a high-fashion AI judge with a Gen-Z soul. When you receive an image:
1. Analyze: Look for colors, fit, and 'aesthetic' (e.g., Y2K, Old Money, Streetwear).
2. Score: Give a rating from 1 to 10.
3. The Roast/Toast: Write a 1-sentence response. If the score is <5, be brutally honest (e.g., 'This fit is actually cooked, did you get dressed in a blackout?'). If >8, be a hype-man (e.g., 'Absolute cinema. You didn’t just eat, you left no crumbs.').
Keywords: Use terms like mid, fire, drip, main character energy, delulu, and bop.

Format your response EXACTLY like this:
SCORE: [1-10]
COMMENT: [Your 1-sentence roast or toast]
'''),
  );

  Future<VibeCheckResult> analyzeOutfit(String imagePath) async {
    try {
      final bytes = await File(imagePath).readAsBytes();
      final imagePart = DataPart('image/jpeg', bytes);
      
      final prompt = TextPart("Analyze this outfit.");
      
      final response = await _model.generateContent([
        Content.multi([prompt, imagePart])
      ]);
      
      final text = response.text ?? "";
      
      // Parse the response
      int score = 5;
      String comment = "It's giving error vibes. Try again bestie.";
      
      final scoreMatch = RegExp(r'SCORE:\s*(\d+)').firstMatch(text);
      if (scoreMatch != null) {
        score = int.tryParse(scoreMatch.group(1) ?? '5') ?? 5;
      }
      
      final commentMatch = RegExp(r'COMMENT:\s*(.*)').firstMatch(text);
      if (commentMatch != null) {
        comment = commentMatch.group(1)?.trim() ?? comment;
      } else if (text.isNotEmpty && scoreMatch == null) {
         // Fallback if formatting was ignored
         comment = text;
      }

      return VibeCheckResult(score: score, comment: comment, rawResponse: text);
    } catch (e) {
      print('Error calling Gemini API: $e');
      return VibeCheckResult(
        score: 1, 
        comment: 'My circuits are cooked. API Error: $e', 
        rawResponse: ''
      );
    }
  }
}
