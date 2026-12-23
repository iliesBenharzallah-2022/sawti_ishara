import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';

/// شاشة الاتجاه الثاني (قراءة الإشارة بالكاميرا ← نص عربي + نطق صوتي).
/// تحتوي على طبقة معاينة قابلة للربط الفوري بالكاميرا الحقيقية وMediaPipe في المرحلة 4.
class SignToSpeechScreen extends StatelessWidget {
  final String detectedSentence;
  final bool isSpeaking;
  final Widget? cameraPreview;
  final String? cameraStatusMessage;
  final VoidCallback onSpeakPressed;
  final VoidCallback onClearPressed;
  final VoidCallback? onSwitchCamera;
  final VoidCallback? onEnableCamera;

  const SignToSpeechScreen({
    super.key,
    required this.detectedSentence,
    required this.isSpeaking,
    required this.onSpeakPressed,
    required this.onClearPressed,
    this.cameraPreview,
    this.cameraStatusMessage,
    this.onSwitchCamera,
    this.onEnableCamera,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        // إطار معاينة الكاميرا مع طبقة توجيه تتبع اليدين
        Container(
          height: 360,
          decoration: BoxDecoration(
            color: const Color(0xFF0D1E36),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: AppTheme.tealPrimary.withValues(alpha: 0.45),
              width: 1.5,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              fit: StackFit.expand,
              children: [
                cameraPreview ??
                    Center(
                      child: Container(
                        width: 240,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(26),
                          border: Border.all(
                            color: AppTheme.aquaAccent.withValues(alpha: 0.7),
                            width: 2,
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.front_hand_outlined,
                              size: 56,
                              color: AppTheme.aquaAccent.withValues(alpha: 0.85),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'ضع اليدين داخل الإطار',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              cameraStatusMessage ??
                                  'اضغط لتفعيل الكاميرا وبدء المعاينة',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.72),
                                fontSize: 12,
                              ),
                            ),
                            if (onEnableCamera != null) ...[
                              const SizedBox(height: 12),
                              FilledButton.icon(
                                onPressed: onEnableCamera,
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppTheme.aquaAccent,
                                  foregroundColor: AppTheme.navyDark,
                                ),
                                icon: const Icon(
                                  Icons.videocam_rounded,
                                  size: 18,
                                ),
                                label: const Text(
                                  'تشغيل الكاميرا',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                Positioned(
                  top: 12,
                  right: 12,
                  left: 12,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          '● طبقة تتبع اليد جاهزة (MediaPipe)',
                          style: TextStyle(
                            color: AppTheme.aquaAccent,
                            fontSize: 11,
                          ),
                        ),
                      ),
                      if (onSwitchCamera != null)
                        IconButton.filled(
                          onPressed: onSwitchCamera,
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.black.withValues(alpha: 0.55),
                          ),
                          icon: const Icon(
                            Icons.flip_camera_android_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // بطاقة النص الناتج + النطق الصوتي عبر السماعة
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'الجملة المكتشفة من الإشارة:',
                  style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 8),
                Text(
                  detectedSentence.isEmpty
                      ? 'بانتظار قراءة إشارة عبر الكاميرا...'
                      : '«$detectedSentence»',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: onSpeakPressed,
                        icon: Icon(
                          isSpeaking
                              ? Icons.volume_up_rounded
                              : Icons.record_voice_over_rounded,
                        ),
                        label: Text(
                          isSpeaking
                              ? 'جارٍ النطق...'
                              : 'انطق الجملة عبر السماعة',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: onClearPressed,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text('مسح'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
