import 'package:flutter_tts/flutter_tts.dart';

/// خدمة تحويل النص العربي إلى نطق صوتي واضح عبر سماعة الهاتف (Text-to-Speech).
/// تفحص محركات النطق المتوفرة وتتحقق من توفر اللغة العربية فعلياً قبل النطق.
class TtsService {
  TtsService({FlutterTts? flutterTts}) : _tts = flutterTts ?? FlutterTts();

  final FlutterTts _tts;
  bool _initialized = false;
  String? _activeLanguage;
  String? _lastError;

  String? get activeLanguage => _activeLanguage;
  String? get lastError => _lastError;

  static const List<String> preferredArabicLanguages = [
    'ar-DZ',
    'ar-SA',
    'ar-EG',
    'ar-AE',
    'ar-MA',
    'ar',
    'ar_DZ',
    'ar_SA',
  ];

  Future<bool> initialize({
    void Function()? onStart,
    void Function()? onComplete,
    void Function(String message)? onError,
  }) async {
    _lastError = null;
    if (onStart != null) _tts.setStartHandler(onStart);
    if (onComplete != null) {
      _tts.setCompletionHandler(onComplete);
      _tts.setCancelHandler(onComplete);
    }
    if (onError != null) {
      _tts.setErrorHandler((msg) {
        final text = msg.toString();
        _lastError = text;
        onError(text);
      });
    }

    if (_initialized && _activeLanguage != null) return true;

    try {
      // تفضيل محرك Google TTS على أجهزة Android (الأكثر دعماً للعربية)
      await _preferGoogleEngineIfAvailable();

      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      await _tts.setSpeechRate(0.48);
      // نترك awaitSpeakCompletion(false) لتجنّب تجمد الزر في بعض محركات أندرويد القديمة
      await _tts.awaitSpeakCompletion(false);

      final selected = await _selectBestWorkingArabicLanguage();
      if (selected == null) {
        _lastError =
            'لم يتم العثور على صوت عربي مثبت في الهاتف. ثبّت حزمة العربية في إعدادات تحويل النص إلى كلام.';
        _initialized = false;
        return false;
      }

      _activeLanguage = selected;
      _initialized = true;
      return true;
    } catch (_) {
      _lastError = 'تعذر تشغيل محرك النطق الصوتي على هذا الجهاز.';
      _initialized = false;
      return false;
    }
  }

  Future<void> _preferGoogleEngineIfAvailable() async {
    try {
      final engines = await _tts.getEngines;
      if (engines is List) {
        final hasGoogle = engines.any(
          (e) => e.toString().toLowerCase().contains('google.android.tts'),
        );
        if (hasGoogle) {
          await _tts.setEngine('com.google.android.tts');
        }
      }
    } catch (_) {}
  }

  Future<String?> _selectBestWorkingArabicLanguage() async {
    final candidates = <String>[...preferredArabicLanguages];

    try {
      final installed = await _tts.getLanguages;
      if (installed is List) {
        for (final item in installed) {
          final tag = item.toString();
          if (tag.toLowerCase().startsWith('ar') && !candidates.contains(tag)) {
            candidates.add(tag);
          }
        }
      }
    } catch (_) {}

    for (final lang in candidates) {
      try {
        final avail = await _tts.isLanguageAvailable(lang);
        if (avail == true || avail == 1) {
          final res = await _tts.setLanguage(lang);
          if (res == 1 || res == true) return lang;
        }
      } catch (_) {}
    }

    // محاولة أخيرة مباشرة دون isLanguageAvailable لبعض إصدارات Android 7.0
    for (final fallback in const ['ar-SA', 'ar-DZ', 'ar']) {
      try {
        final res = await _tts.setLanguage(fallback);
        if (res == 1 || res == true) return fallback;
      } catch (_) {}
    }

    return null;
  }

  Future<bool> speak(String text) async {
    final cleaned = text.trim();
    if (cleaned.isEmpty) return false;

    try {
      if (!_initialized) {
        final ok = await initialize();
        if (!ok) return false;
      }
      await _tts.stop();
      final result = await _tts.speak(cleaned);
      if (result == 0) {
        _lastError = 'تعذر بدء النطق الصوتي الآن.';
        return false;
      }
      return true;
    } catch (_) {
      _lastError = 'حدث خطأ أثناء تشغيل النطق الصوتي.';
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
