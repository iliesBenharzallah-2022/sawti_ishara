import 'package:flutter_tts/flutter_tts.dart';

/// خدمة تحويل النص العربي إلى نطق صوتي واضح عبر سماعة الهاتف (Text-to-Speech).
class TtsService {
  TtsService({FlutterTts? flutterTts}) : _tts = flutterTts ?? FlutterTts();

  final FlutterTts _tts;
  bool _initialized = false;

  Future<void> initialize({
    void Function()? onStart,
    void Function()? onComplete,
    void Function(String message)? onError,
  }) async {
    if (_initialized) return;

    try {
      if (onStart != null) _tts.setStartHandler(onStart);
      if (onComplete != null) {
        _tts.setCompletionHandler(onComplete);
        _tts.setCancelHandler(onComplete);
      }
      if (onError != null) {
        _tts.setErrorHandler((msg) => onError(msg.toString()));
      }

      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      await _tts.setSpeechRate(0.48);
      await _tts.awaitSpeakCompletion(true);

      // اختيار أفضل لغة عربية متاحة على الجهاز (مع تفضيل الجزائر إن وُجدت)
      final languages = await _tts.getLanguages;
      final picked = _pickArabicLanguage(languages);
      await _tts.setLanguage(picked);

      _initialized = true;
    } catch (_) {
      // في حال لم تتوفر خدمة النطق على الجهاز تبقى الدالة آمنة بدون انهيار
      _initialized = false;
    }
  }

  String _pickArabicLanguage(dynamic languages) {
    if (languages is List) {
      final list = languages.map((e) => e.toString()).toList();
      for (final preferred in const ['ar-DZ', 'ar_DZ', 'ar-SA', 'ar_SA', 'ar']) {
        if (list.any((l) => l.toLowerCase() == preferred.toLowerCase())) {
          return preferred;
        }
      }
      final anyAr = list.firstWhere(
        (l) => l.toLowerCase().startsWith('ar'),
        orElse: () => 'ar-SA',
      );
      return anyAr;
    }
    return 'ar-SA';
  }

  Future<bool> speak(String text) async {
    final cleaned = text.trim();
    if (cleaned.isEmpty) return false;
    try {
      if (!_initialized) await initialize();
      await _tts.stop();
      await _tts.speak(cleaned);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }

  Future<void> dispose() async {
    await stop();
  }
}
