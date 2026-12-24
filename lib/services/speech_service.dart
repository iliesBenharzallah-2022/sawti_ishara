import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// خدمة تحويل الكلام العربي عبر الميكروفون إلى نص (Speech-to-Text).
/// تدعم:
/// - اختيار أفضل لهجة عربية متاحة على الجهاز (ar-DZ ثم ar-SA ثم ar-EG ثم أي لهجة عربية)
/// - إعادة المحاولة التلقائية بلهجة عربية قياسية (ar-SA) عند عدم دعم ar-DZ على الجهاز
/// - رسائل عربية دقيقة توضّح السبب الحقيقي لأي خطأ
class SpeechService {
  SpeechService({SpeechToText? speech}) : _speech = speech ?? SpeechToText();

  final SpeechToText _speech;
  bool _initialized = false;
  String _activeLocaleId = 'ar-SA';
  List<String> _fallbackLocales = const ['ar-SA'];
  int _fallbackIndex = 0;
  String? _lastError;

  bool get isListening => _speech.isListening;
  bool get isAvailable => _initialized;
  String get activeLocaleId => _activeLocaleId;
  String? get lastError => _lastError;

  /// ترتيب الأولوية للهجات العربية المدعومة على أندرويد.
  static const List<String> preferredArabicLocales = [
    'ar-DZ',
    'ar-SA',
    'ar-EG',
    'ar-AE',
    'ar-MA',
    'ar-TN',
    'ar',
  ];

  Future<bool> initialize({
    void Function(String status)? onStatus,
    void Function(String errorMessage)? onError,
  }) async {
    _lastError = null;
    if (_initialized) return true;

    try {
      final available = await _speech.initialize(
        onStatus: (status) => onStatus?.call(status),
        onError: (SpeechRecognitionError error) {
          final localized = localizeError(error.errorMsg);
          _lastError = localized;
          onError?.call(localized);
        },
        finalTimeout: const Duration(seconds: 5),
      );

      if (!available) {
        _lastError =
            'خدمة التعرف على الصوت (Google Speech) غير مفعّلة على هذا الهاتف.';
        return false;
      }

      try {
        final locales = await _speech.locales();
        _fallbackLocales = buildArabicCandidateLocales(locales);
      } catch (_) {
        _fallbackLocales = List<String>.from(preferredArabicLocales);
      }

      _fallbackIndex = 0;
      _activeLocaleId = _fallbackLocales.isNotEmpty
          ? _fallbackLocales.first
          : 'ar-SA';
      _initialized = true;
      return true;
    } catch (e) {
      _lastError =
          'تعذر تهيئة الميكروفون. تأكد من تفعيل خدمة Google للتعرف على الكلام.';
      return false;
    }
  }

  /// يبني قائمة مرتّبة من اللهجات العربية المتاحة على الجهاز مع بدائل احتياطية آمنة.
  static List<String> buildArabicCandidateLocales(List<LocaleName> locales) {
    final normalizedAvailable = <String>[];
    for (final loc in locales) {
      final tag = loc.localeId.replaceAll('_', '-');
      if (tag.toLowerCase().startsWith('ar') &&
          !normalizedAvailable.any(
            (x) => x.toLowerCase() == tag.toLowerCase(),
          )) {
        normalizedAvailable.add(tag);
      }
    }

    final ordered = <String>[];
    for (final pref in preferredArabicLocales) {
      final exact = normalizedAvailable.firstWhere(
        (id) => id.toLowerCase() == pref.toLowerCase(),
        orElse: () => '',
      );
      if (exact.isNotEmpty && !ordered.contains(exact)) {
        ordered.add(exact);
      }
    }

    for (final extra in normalizedAvailable) {
      if (!ordered.contains(extra)) ordered.add(extra);
    }

    // نضيف بدائل عربية شائعة احتياطياً حتى لو أعاد الجهاز قائمة فارغة
    for (final fallback in const ['ar-SA', 'ar-DZ', 'ar-EG']) {
      if (!ordered.any((x) => x.toLowerCase() == fallback.toLowerCase())) {
        ordered.add(fallback);
      }
    }

    return ordered;
  }

  Future<bool> startListening({
    required void Function(String words, bool isFinal) onResult,
    void Function(String status)? onStatus,
    void Function(String errorMessage)? onError,
    void Function(double level)? onSoundLevelChange,
  }) async {
    _lastError = null;
    final ok = await initialize(
      onStatus: onStatus,
      onError: (err) {
        // إذا لم تكن اللهجة المختارة مدعومة على الجهاز، جرّب اللهجة العربية التالية تلقائياً
        if ((err.contains('اللغة العربية') || err.contains('غير مدعومة')) &&
            _fallbackIndex + 1 < _fallbackLocales.length) {
          _fallbackIndex++;
          _activeLocaleId = _fallbackLocales[_fallbackIndex];
        }
        onError?.call(err);
      },
    );

    if (!ok) {
      final msg =
          _lastError ?? 'خدمة التعرف على الصوت غير متاحة حالياً على هذا الجهاز.';
      onError?.call(msg);
      return false;
    }

    try {
      // إيقاف أي جلسة استماع قديمة عالقة قبل بدء جلسة جديدة
      if (_speech.isListening) {
        await _speech.stop();
      }

      await _speech.listen(
        listenOptions: SpeechListenOptions(
          localeId: _activeLocaleId,
          listenFor: const Duration(seconds: 25),
          pauseFor: const Duration(seconds: 5),
          partialResults: true,
          cancelOnError: false,
          listenMode: ListenMode.confirmation,
        ),
        onSoundLevelChange: onSoundLevelChange,
        onResult: (SpeechRecognitionResult result) {
          onResult(result.recognizedWords, result.finalResult);
        },
      );
      return true;
    } catch (_) {
      // محاولة أخيرة باستخدام لهجة عربية قياسية (ar-SA)
      if (_activeLocaleId.toLowerCase() != 'ar-sa') {
        _activeLocaleId = 'ar-SA';
        try {
          await _speech.listen(
            listenOptions: SpeechListenOptions(
              localeId: _activeLocaleId,
              listenFor: const Duration(seconds: 25),
              pauseFor: const Duration(seconds: 5),
              partialResults: true,
              cancelOnError: false,
              listenMode: ListenMode.confirmation,
            ),
            onSoundLevelChange: onSoundLevelChange,
            onResult: (SpeechRecognitionResult result) {
              onResult(result.recognizedWords, result.finalResult);
            },
          );
          return true;
        } catch (_) {}
      }

      const msg =
          'تعذر بدء الاستماع عبر الميكروفون. تأكد من تفعيل الميكروفون وخدمة Google الصوتية.';
      _lastError = msg;
      onError?.call(msg);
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

  /// تحويل رموز أخطاء أندرويد إلى رسائل عربية واضحة ومفيدة للمستخدم.
  static String localizeError(String errorMsg) {
    final lower = errorMsg.toLowerCase();
    if (lower.contains('permission')) {
      return 'يرجى منح إذن الميكروفون للاستماع إلى كلامك.';
    }
    if (lower.contains('network')) {
      return 'التعرف على الكلام يحتاج اتصالاً بالإنترنت (أو تنزيل حزمة اللغة العربية).';
    }
    if (lower.contains('language_not_supported') ||
        lower.contains('language_unavailable')) {
      return 'حزمة اللغة العربية غير متوفرة حالياً؛ جارٍ التبديل إلى اللهجة العربية القياسية...';
    }
    if (lower.contains('no_match') || lower.contains('speech_timeout')) {
      return 'لم نسمع كلاماً واضحاً. اقترب من الميكروفون وتحدث بصوت أوضح.';
    }
    if (lower.contains('busy')) {
      return 'الميكروفون مشغول حالياً. انتظر ثانية ثم أعد المحاولة.';
    }
    if (lower.contains('audio')) {
      return 'مشكلة في تسجيل الصوت من الميكروفون. تأكد من عدم استخدامه بتطبيق آخر.';
    }
    return 'تعذر الاستماع الآن ($errorMsg). يمكنك إعادة المحاولة أو كتابة الجملة.';
  }
}
