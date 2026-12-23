import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sawti_ishara/services/update_service.dart';

void main() {
  group('UpdateService', () {
    test('detects newer version from remote version.json', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'latest_version': '1.2.0',
            'build_number': 3,
            'dictionary_version': '1.1.0',
            'release_notes': 'إضافة إشارات جديدة وتحسين الأداء',
            'apk_url': 'https://example.com/app-release.apk',
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = UpdateService(
        remoteVersionUrl: 'https://example.com/version.json',
        httpClient: client,
        versionProvider: () async =>
            const InstalledAppVersion(version: '1.0.0', buildNumber: 1),
      );

      final result = await service.checkForUpdates();
      expect(result.status, AppUpdateStatus.updateAvailable);
      expect(result.remoteInfo?.latestVersion, '1.2.0');
      expect(result.remoteInfo?.buildNumber, 3);
    });

    test('reports up to date when versions match', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'latest_version': '1.0.0',
            'build_number': 1,
            'dictionary_version': '1.0.0',
            'release_notes': 'الإصدار الأول',
            'apk_url': 'https://example.com/app-release.apk',
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = UpdateService(
        remoteVersionUrl: 'https://example.com/version.json',
        httpClient: client,
        versionProvider: () async =>
            const InstalledAppVersion(version: '1.0.0', buildNumber: 1),
      );

      final result = await service.checkForUpdates();
      expect(result.status, AppUpdateStatus.upToDate);
    });

    test('handles HTTP failure gracefully', () async {
      final client = MockClient((request) async => http.Response('err', 500));

      final service = UpdateService(
        remoteVersionUrl: 'https://example.com/version.json',
        httpClient: client,
        versionProvider: () async =>
            const InstalledAppVersion(version: '1.0.0', buildNumber: 1),
      );

      final result = await service.checkForUpdates();
      expect(result.status, AppUpdateStatus.failed);
      expect(result.messageAr, isNotEmpty);
    });
  });
}
