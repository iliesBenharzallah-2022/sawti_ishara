import 'package:permission_handler/permission_handler.dart';

/// نتيجة طلب إذن في وقت التشغيل مع رسالة عربية واضحة.
class PermissionCheckResult {
  final bool granted;
  final bool permanentlyDenied;
  final String messageAr;

  const PermissionCheckResult({
    required this.granted,
    this.permanentlyDenied = false,
    this.messageAr = '',
  });
}

/// خدمة موحدة لإدارة أذونات الكاميرا والميكروفون وتثبيت التحديثات.
class PermissionService {
  const PermissionService();

  Future<PermissionCheckResult> requestMicrophone() {
    return _request(
      Permission.microphone,
      deniedMessage: 'يرجى السماح باستخدام الميكروفون لتحويل كلامك إلى لغة الإشارة.',
      permanentMessage:
          'إذن الميكروفون مرفوض بشكل دائم. يمكنك تفعيله من إعدادات الهاتف.',
    );
  }

  Future<PermissionCheckResult> requestCamera() {
    return _request(
      Permission.camera,
      deniedMessage: 'يرجى السماح باستخدام الكاميرا لقراءة حركات لغة الإشارة.',
      permanentMessage:
          'إذن الكاميرا مرفوض بشكل دائم. يمكنك تفعيله من إعدادات الهاتف.',
    );
  }

  Future<PermissionCheckResult> requestInstallPackages() {
    return _request(
      Permission.requestInstallPackages,
      deniedMessage:
          'يرجى السماح للتطبيق بتثبيت التحديثات لإكمال تثبيت الإصدار الجديد.',
      permanentMessage:
          'صلاحية تثبيت التطبيقات معطّلة. فعّلها من إعدادات الهاتف لإتمام التحديث.',
    );
  }

  Future<bool> openSettings() => openAppSettings();

  Future<PermissionCheckResult> _request(
    Permission permission, {
    required String deniedMessage,
    required String permanentMessage,
  }) async {
    try {
      final current = await permission.status;
      if (current.isGranted || current.isLimited) {
        return const PermissionCheckResult(granted: true);
      }

      final result = await permission.request();
      if (result.isGranted || result.isLimited) {
        return const PermissionCheckResult(granted: true);
      }

      if (result.isPermanentlyDenied) {
        return PermissionCheckResult(
          granted: false,
          permanentlyDenied: true,
          messageAr: permanentMessage,
        );
      }

      return PermissionCheckResult(granted: false, messageAr: deniedMessage);
    } catch (_) {
      return PermissionCheckResult(granted: false, messageAr: deniedMessage);
    }
  }
}
