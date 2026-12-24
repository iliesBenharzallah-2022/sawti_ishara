import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sawti_ishara/models/app_version_info.dart';
import 'package:sawti_ishara/services/dictionary_service.dart';

void main() {
  group('Dictionary JSON & DictionaryService', () {
    late String rawDictionary;
    late DictionaryService service;

    setUpAll(() {
      rawDictionary = File('assets/dictionary/dictionary_dz_ar.json')
          .readAsStringSync();
      service = DictionaryService()..loadFromJsonString(rawDictionary);
    });

    test('contains exactly 50 unique entries across all 8 categories', () {
      expect(service.entries.length, 50);

      final ids = service.entries.map((e) => e.id).toSet();
      expect(ids.length, 50);

      const expectedCategories = {
        'تحية',
        'تواصل',
        'احتياجات',
        'طوارئ وصحة',
        'أسئلة',
        'أشخاص',
        'أماكن',
        'وقت وأرقام',
      };
      final actualCategories = service.entries.map((e) => e.category).toSet();
      expect(actualCategories, expectedCategories);

      for (final entry in service.entries) {
        expect(entry.word.trim(), isNotEmpty);
        expect(entry.keywords, isNotEmpty);
        expect(entry.arslDescription.trim(), isNotEmpty);
        expect(entry.gesture.code.trim(), isNotEmpty);
      }
    });

    test('matches simple Arabic and Algerian Darija keywords', () {
      expect(service.findBestMatch('واش راك')?.entry.id, 'kayfa_halak');
      expect(service.findBestMatch('سبيطار')?.entry.id, 'mustashfa');
      expect(service.findBestMatch('صحا')?.entry.id, 'naam');
      expect(service.findBestMatch('الما')?.entry.id, 'ma');
      expect(service.findBestMatch('يعيشك')?.entry.id, 'shukran');
      expect(service.findBestMatch('فرماسي')?.entry.id, 'saydaliya');
      expect(service.findBestMatch('غدوة')?.entry.id, 'ghadan');
    });

    test('supports fuzzy matching for minor typos', () {
      expect(service.findBestMatch('شكرن')?.entry.id, 'shukran');
      expect(service.findBestMatch('مستشف')?.entry.id, 'mustashfa');
    });

    test('translates multi-word sentence with longest phrase priority', () {
      final signs = service.translateSentenceToSigns('صباح الخير يا خويا');
      final ids = signs.map((m) => m.entry.id).toList();
      expect(ids, ['sabah_khair', 'akh']);
    });

    test('filters entries by category', () {
      final health = service.entriesByCategory('طوارئ وصحة');
      expect(health.length, 7);
      expect(service.entriesByCategory('الكل').length, 50);
    });
  });

  group('version.json & AppVersionInfo', () {
    test('parses root version.json and compares semver correctly', () {
      final raw = File('version.json').readAsStringSync();
      final info = AppVersionInfo.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );

      expect(info.latestVersion, '1.0.1');
      expect(info.buildNumber, 2);
      expect(info.releaseNotes, isNotEmpty);
      expect(info.apkUrl, startsWith('https://'));

      final newer = AppVersionInfo(
        latestVersion: '1.1.0',
        buildNumber: 3,
        dictionaryVersion: '1.1.0',
        releaseNotes: 'تحديث تجريبي',
        apkUrl: info.apkUrl,
      );
      expect(
        newer.isNewerThan(installedVersion: '1.0.1', installedBuildNumber: 2),
        isTrue,
      );
      expect(
        info.isNewerThan(installedVersion: '1.0.1', installedBuildNumber: 2),
        isFalse,
      );
      expect(AppVersionInfo.compareSemver('1.10.0', '1.2.0'), greaterThan(0));
    });
  });
}
