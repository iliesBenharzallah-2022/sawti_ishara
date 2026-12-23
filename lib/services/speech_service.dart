import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// خدمة تحويل الكلام العربي عبر الميكروفون إلى نص (Speech-to-Text).
class SpeechService {
  SpeechService({SpeechToText? speech}) : _speech = speech ?? SpeechToText();

  final SpeechToText _speech;
  bool _initialized = false;
  String _activeLocaleId = 'ar_DZ';

  bool get isListening => _speech.isListening;
  bool get isAvailable => _initialized;
  String get activeLocaleId => _activeLocaleId;

  Future<bool> initialize({
    void Function(String status)? onStatus,
    void Function(String errorMessage)? onError,
  }) async {
    if (_initialized) return true;

    try {
      final available = await _speech.initialize(
        onStatus: (status) {
          onStatus?.call(status);
        },
        onError: (SpeechRecognitionError error) {
          onError?.call(_localizeError(error.errorMsg));
        },
      );

      if (!available) return false;

      final locales = await _speech.locales();
      _activeLocaleId = _pickArabicLocale(locales);
      _initialized = true;
      return true;
    } catch (_) {
      return false;
    }
  }

  String _pickArabicLocale(List<LocaleName> locales) {
    final ids = locales.map((l) => l.localeId).toList();
    for (final preferred in const ['ar_DZ', 'ar-DZ', 'ar_SA', 'ar-SA', 'ar_EG', 'ar']) {
      final match = ids.firstWhere(
        (id) => id.toLowerCase() == preferred.toLowerCase(),
        orElse: () => '',
      );
      if (match.isNotEmpty) return match;
    }
    final anyAr = ids.firstWhere(
      (id) => id.toLowerCase().startsWith('ar'),
      orElse: () => 'ar_DZ',
    );
    return anyAr;
  }

  Future<bool> startListening({
    required void Function(String words, bool isFinal) onResult,
    void Function(String status)? onStatus,
    void Function(String errorMessage)? onError,
  }) async {
    final ok = await initialize(onStatus: onStatus, onError: onError);
    if (!ok) {
      onError?.call(
        'خدمة التعرف على الصوت غير متاحة حالياً على هذا الجهاز.',
      );
      return false;
    }

    try {
      await _speech.listen(
        listenOptions: SpeechListenOptions(
          localeId: _activeLocaleId,
          listenFor: const Duration(seconds: 25),
          pauseFor: const Duration(seconds: 4),
          partialResults: true,
          cancelOnError: true,
          listenMode: ListenMode.dictation,
        ),
        onResult: (SpeechRecognitionResult result) {
          onResult(result.recognizedWords, result.finalResult);
        },
      );
      return true;
    } catch (_) {
      onError?.call('تعذر بدء الاستماع عبر الميكروفون.');
      return false;
    }
  }

  Future<void> stopListening() async {
    try {
      if (_speech.isListening) {
        await _speech.stop();
      }
    } catch (_) {}
  }

  Future<void> cancel() async {
    try {
      await _speech.cancel();
    } catch (_) {}
  }

  String _localizeError(String errorMsg) {
    final lower = errorMsg.toLowerCase();
    if (lower.contains('permission')) {
      return 'يرجى منح إذن الميكروفون للاستماع إلى كلامك.';
    }
    if (lower.contains('network')) {
      return 'تعذر الاتصال بخدمة التعرف على الكلام. تحقق من الإنترنت.';
    }
    if (lower.contains('no_match') || lower.contains('timeout')) {
      return 'لم نسمع كلاماً واضحاً. حاول التحدث بصوت أقرب إلى الميكروفون.';
    }
    return 'حدث خطأ أثناء الاستماع، يمكنك المحاولة مجدداً أو كتابة الجملة.';
  }
}
