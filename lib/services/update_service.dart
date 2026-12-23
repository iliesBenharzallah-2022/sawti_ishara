import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

import '../core/app_constants.dart';
import '../models/app_version_info.dart';

/// حالة فحص تحديث التطبيق من ملف `version.json`.
enum AppUpdateStatus { updateAvailable, upToDate, failed }

/// نتيجة فحص إصدار التطبيق الجديد.
class AppUpdateCheckResult {
  final AppUpdateStatus status;
  final String installedVersion;
  final int installedBuildNumber;
  final AppVersionInfo? remoteInfo;
  final String messageAr;

  const AppUpdateCheckResult({
    required this.status,
    required this.installedVersion,
    required this.installedBuildNumber,
    required this.messageAr,
    this.remoteInfo,
  });
}

/// معلومات الإصدار المثبت حالياً.
class InstalledAppVersion {
  final String version;
  final int buildNumber;

  const InstalledAppVersion({
    required this.version,
    required this.buildNumber,
  });
}

/// خدمة فحص تحديثات التطبيق وتحميل ملف APK الجديد وتثبيته مباشرة.
class UpdateService {
  UpdateService({
    String? remoteVersionUrl,
    http.Client? httpClient,
    this._versionProvider,
  }) : _remoteVersionUrl = remoteVersionUrl ?? AppConstants.remoteVersionUrl,
       _httpClient = httpClient ?? http.Client();

  final String _remoteVersionUrl;
  final http.Client _httpClient;
  final Future<InstalledAppVersion> Function()? _versionProvider;

  Future<InstalledAppVersion> getInstalledVersion() async {
    if (_versionProvider != null) return _versionProvider();
    try {
      final info = await PackageInfo.fromPlatform();
      final build = int.tryParse(info.buildNumber) ?? 1;
      return InstalledAppVersion(version: info.version, buildNumber: build);
    } catch (_) {
      return const InstalledAppVersion(version: '1.0.0', buildNumber: 1);
    }
  }

  /// يفحص ملف `version.json` في جذر المستودع لمقارنته بالإصدار المثبت.
  Future<AppUpdateCheckResult> checkForUpdates({
    Duration timeout = const Duration(seconds: 10),
  }) async {
    final installed = await getInstalledVersion();

    try {
      final response = await _httpClient
          .get(Uri.parse(_remoteVersionUrl))
          .timeout(timeout);

      if (response.statusCode != 200) {
        return AppUpdateCheckResult(
          status: AppUpdateStatus.failed,
          installedVersion: installed.version,
          installedBuildNumber: installed.buildNumber,
          messageAr:
              'تعذر التحقق من التحديثات حالياً (رمز ${response.statusCode}).',
        );
      }

      final decoded =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      final remoteInfo = AppVersionInfo.fromJson(decoded);

      final isNewer = remoteInfo.isNewerThan(
        installedVersion: installed.version,
        installedBuildNumber: installed.buildNumber,
      );

      if (isNewer) {
        return AppUpdateCheckResult(
          status: AppUpdateStatus.updateAvailable,
          installedVersion: installed.version,
          installedBuildNumber: installed.buildNumber,
          remoteInfo: remoteInfo,
          messageAr:
              'يتوفر إصدار جديد (${remoteInfo.latestVersion}) من تطبيق صوتي إشارة!',
        );
      }

      return AppUpdateCheckResult(
        status: AppUpdateStatus.upToDate,
        installedVersion: installed.version,
        installedBuildNumber: installed.buildNumber,
        remoteInfo: remoteInfo,
        messageAr:
            'أنت تستخدم أحدث إصدار من التطبيق (${installed.version}).',
      );
    } on SocketException {
      return AppUpdateCheckResult(
        status: AppUpdateStatus.failed,
        installedVersion: installed.version,
        installedBuildNumber: installed.buildNumber,
        messageAr: 'لا يوجد اتصال بالإنترنت للتحقق من التحديثات.',
      );
    } catch (_) {
      return AppUpdateCheckResult(
        status: AppUpdateStatus.failed,
        installedVersion: installed.version,
        installedBuildNumber: installed.buildNumber,
        messageAr: 'تعذر قراءة معلومات التحديث الآن. يرجى المحاولة لاحقاً.',
      );
    }
  }

  /// يحمّل ملف APK الجديد مع تحديث نسبة التقدم، ثم يفتح مثبّت أندرويد مباشرة.
  Future<String?> downloadAndInstallApk(
    String apkUrl, {
    void Function(double progress)? onProgress,
  }) async {
    if (apkUrl.trim().isEmpty || !apkUrl.startsWith('http')) {
      return 'رابط ملف التحديث غير صالح حالياً.';
    }

    try {
      final request = http.Request('GET', Uri.parse(apkUrl));
      final streamed = await _httpClient.send(request);

      if (streamed.statusCode != 200) {
        return 'تعذر تحميل ملف التحديث (رمز ${streamed.statusCode}).';
      }

      final tempDir = await getTemporaryDirectory();
      final apkFile = File('${tempDir.path}/sawti_ishara_update.apk');
      final sink = apkFile.openWrite();

      final totalBytes = streamed.contentLength ?? 0;
      var receivedBytes = 0;

      await for (final chunk in streamed.stream) {
        sink.add(chunk);
        receivedBytes += chunk.length;
        if (totalBytes > 0 && onProgress != null) {
          onProgress((receivedBytes / totalBytes).clamp(0.0, 1.0));
        }
      }
      await sink.flush();
      await sink.close();

      if (!await apkFile.exists() || await apkFile.length() == 0) {
        return 'ملف التحديث المحمّل غير مكتمل.';
      }

      final result = await OpenFilex.open(
        apkFile.path,
        type: 'application/vnd.android.package-archive',
      );
      if (result.type != ResultType.done) {
        return 'تم تحميل التحديث، يمكنك تثبيته يدوياً من مجلد الملفات.';
      }
      return null;
    } on SocketException {
      return 'انقطع الاتصال بالإنترنت أثناء تحميل التحديث.';
    } catch (_) {
      return 'تعذر تحميل أو فتح ملف التحديث حالياً.';
    }
  }
}
