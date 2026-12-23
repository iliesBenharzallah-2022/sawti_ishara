import 'package:material_ui/material_ui.dart';

import '../core/app_constants.dart';
import '../core/app_theme.dart';
import '../models/app_settings.dart';

/// صفحة الإعدادات: تفضيلات الأفاتار، مزامنة القاموس عن بُعد، وفحص تحديثات التطبيق.
class SettingsScreen extends StatelessWidget {
  final AvatarGender gender;
  final double speed;
  final bool autoCheckUpdates;
  final String appVersion;
  final String dictionaryVersion;
  final int dictionaryEntryCount;
  final bool isSyncingDictionary;
  final bool isCheckingUpdates;
  final String? statusMessage;
  final ValueChanged<AvatarGender> onGenderChanged;
  final ValueChanged<double> onSpeedChanged;
  final ValueChanged<bool> onAutoCheckChanged;
  final VoidCallback onSyncDictionary;
  final VoidCallback onCheckUpdates;

  const SettingsScreen({
    super.key,
    required this.gender,
    required this.speed,
    required this.autoCheckUpdates,
    required this.appVersion,
    required this.dictionaryVersion,
    required this.dictionaryEntryCount,
    required this.isSyncingDictionary,
    required this.isCheckingUpdates,
    required this.onGenderChanged,
    required this.onSpeedChanged,
    required this.onAutoCheckChanged,
    required this.onSyncDictionary,
    required this.onCheckUpdates,
    this.statusMessage,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        // تفضيلات الأفاتار والصوت
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'تفضيلات الأفاتار والحركة',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.navyDark,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'شخصية الأفاتار',
                  style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 8),
                SegmentedButton<AvatarGender>(
                  segments: const [
                    ButtonSegment(
                      value: AvatarGender.male,
                      label: Text('رجل بالغ'),
                      icon: Icon(Icons.person_rounded),
                    ),
                    ButtonSegment(
                      value: AvatarGender.female,
                      label: Text('امرأة'),
                      icon: Icon(Icons.face_3_rounded),
                    ),
                  ],
                  selected: {gender},
                  onSelectionChanged: (set) => onGenderChanged(set.first),
                ),
                const SizedBox(height: 16),
                const Text(
                  'سرعة عرض الإشارات',
                  style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: AppConstants.supportedSpeeds.map((option) {
                    final active = (option - speed).abs() < 0.01;
                    final label = option == 1.0 ? '1.0x (عادي)' : '${option}x';
                    return ChoiceChip(
                      label: Text(label),
                      selected: active,
                      selectedColor: AppTheme.aquaAccent.withValues(alpha: 0.35),
                      onSelected: (_) => onSpeedChanged(option),
                    );
                  }).toList(),
                ),
                const Divider(height: 24),
                const ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.translate_rounded,
                    color: AppTheme.tealPrimary,
                  ),
                  title: Text('لهجة القاموس النشطة'),
                  subtitle: Text('العربية البسيطة / الدارجة الجزائرية (ArSL)'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // بطاقة التحديثات والمزامنة التلقائية
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'التحديثات والمزامنة السحابية',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.navyDark,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'إصدار التطبيق: $appVersion',
                      style: const TextStyle(fontSize: 13),
                    ),
                    Text(
                      'القاموس: v$dictionaryVersion ($dictionaryEntryCount إشارة)',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.tealPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'فحص التحديثات تلقائياً عند التشغيل',
                    style: TextStyle(fontSize: 14),
                  ),
                  value: autoCheckUpdates,
                  onChanged: onAutoCheckChanged,
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: isSyncingDictionary ? null : onSyncDictionary,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: isSyncingDictionary
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.sync_rounded),
                    label: Text(
                      isSyncingDictionary
                          ? 'جارٍ مزامنة القاموس...'
                          : 'مزامنة القاموس الآن',
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: isCheckingUpdates ? null : onCheckUpdates,
                    icon: isCheckingUpdates
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.system_update_rounded),
                    label: Text(
                      isCheckingUpdates
                          ? 'جارٍ التحقق...'
                          : 'التحقق من التحديثات',
                    ),
                  ),
                ),
                if (statusMessage != null && statusMessage!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F6F8),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      statusMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.navyDark,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // حول التطبيق
        Card(
          child: ListTile(
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(
                'assets/icon/app_icon.png',
                width: 44,
                height: 44,
              ),
            ),
            title: const Text(
              AppConstants.appName,
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: const Text(
              'تواصل ثنائي الاتجاه مع الصم والبكم في الجزائر بالعربية البسيطة',
              style: TextStyle(fontSize: 12),
            ),
          ),
        ),
      ],
    );
  }
}
