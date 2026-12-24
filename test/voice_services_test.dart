import 'package:flutter_test/flutter_test.dart';
import 'package:sawti_ishara/services/speech_service.dart';
import 'package:speech_to_text/speech_to_text.dart';

void main() {
  group('SpeechService helpers', () {
    test('orders Arabic candidate locales with ar-DZ and ar-SA priority', () {
      final locales = [
        LocaleName('en_US', 'English'),
        LocaleName('fr_FR', 'French'),
        LocaleName('ar_EG', 'Arabic (Egypt)'),
        LocaleName('ar_SA', 'Arabic (Saudi Arabia)'),
        LocaleName('ar_DZ', 'Arabic (Algeria)'),
      ];

      final candidates = SpeechService.buildArabicCandidateLocales(locales);
      expect(candidates.first, 'ar-DZ');
      expect(candidates[1], 'ar-SA');
      expect(candidates[2], 'ar-EG');
      expect(candidates.any((c) => c.startsWith('en')), isFalse);
    });

    test('provides safe Arabic fallbacks when device returns empty locales', () {
      final candidates = SpeechService.buildArabicCandidateLocales(const []);
      expect(candidates, containsAll(['ar-SA', 'ar-DZ', 'ar-EG']));
    });

    test('localizes Android speech errors into clear Arabic messages', () {
      expect(
        SpeechService.localizeError('error_language_not_supported'),
        contains('العربية'),
      );
      expect(
        SpeechService.localizeError('error_network'),
        contains('الإنترنت'),
      );
      expect(
        SpeechService.localizeError('error_permission'),
        contains('الميكروفون'),
      );
      expect(
        SpeechService.localizeError('error_no_match'),
        contains('واضحاً'),
      );
    });
  });
}
