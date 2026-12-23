import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../models/app_version_info.dart';
import '../services/permission_service.dart';
import '../services/update_service.dart';

/// نافذة منبثقة أنيقة لعرض تفاصيل الإصدار الجديد وتحميل ملف APK وتثبيته مباشرة.
class UpdateDialog extends StatefulWidget {
  final AppVersionInfo versionInfo;
  final UpdateService updateService;
  final PermissionService permissionService;

  const UpdateDialog({
    super.key,
    required this.versionInfo,
    required this.updateService,
    required this.permissionService,
  });

  static Future<void> show(
    BuildContext context, {
    required AppVersionInfo versionInfo,
    required UpdateService updateService,
    required PermissionService permissionService,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => UpdateDialog(
        versionInfo: versionInfo,
        updateService: updateService,
        permissionService: permissionService,
      ),
    );
  }

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog> {
  bool _isDownloading = false;
  double _progress = 0.0;
  String? _errorMessage;

  Future<void> _startUpdate() async {
    final perm = await widget.permissionService.requestInstallPackages();
    if (!perm.granted) {
      if (!mounted) return;
      setState(() => _errorMessage = perm.messageAr);
      return;
    }

    setState(() {
      _isDownloading = true;
      _progress = 0.0;
      _errorMessage = null;
    });

    final error = await widget.updateService.downloadAndInstallApk(
      widget.versionInfo.apkUrl,
      onProgress: (value) {
        if (mounted) setState(() => _progress = value);
      },
    );

    if (!mounted) return;
    if (error != null) {
      setState(() {
        _isDownloading = false;
        _errorMessage = error;
      });
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final percent = (_progress * 100).round();

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.aquaAccent.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.system_update_rounded,
              color: AppTheme.tealPrimary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'تحديث جديد متاح!',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
                Text(
                  'الإصدار ${widget.versionInfo.latestVersion}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppTheme.tealPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'ما الجديد في هذا الإصدار:',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.surfaceLight,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              widget.versionInfo.releaseNotes.isEmpty
                  ? 'تحسينات عامة وإضافات جديدة للتطبيق.'
                  : widget.versionInfo.releaseNotes,
              style: const TextStyle(fontSize: 13, height: 1.5),
            ),
          ),
          if (_isDownloading) ...[
            const SizedBox(height: 14),
            LinearProgressIndicator(
              value: _progress > 0 ? _progress : null,
              borderRadius: BorderRadius.circular(8),
            ),
            const SizedBox(height: 6),
            Text(
              _progress > 0
                  ? 'جارٍ تحميل التحديث... $percent%'
                  : 'جارٍ بدء التحميل...',
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
          if (_errorMessage != null) ...[
            const SizedBox(height: 10),
            Text(
              _errorMessage!,
              style: const TextStyle(fontSize: 12, color: Color(0xFFB3261E)),
            ),
          ],
        ],
      ),
      actions: [
        if (!_isDownloading)
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('لاحقاً'),
          ),
        ElevatedButton.icon(
          onPressed: _isDownloading ? null : _startUpdate,
          icon: const Icon(Icons.download_rounded, size: 20),
          label: const Text('تحميل وتثبيت'),
        ),
      ],
    );
  }
}
