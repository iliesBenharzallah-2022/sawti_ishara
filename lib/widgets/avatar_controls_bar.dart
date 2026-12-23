import 'package:material_ui/material_ui.dart';

import '../core/app_constants.dart';
import '../core/app_theme.dart';
import '../models/app_settings.dart';

/// شريط التحكم المدمج فوق الأفاتار: التبديل بين (رجل / امرأة) + سرعة الحركة.
class AvatarControlsBar extends StatelessWidget {
  final AvatarGender gender;
  final double speed;
  final ValueChanged<AvatarGender> onGenderChanged;
  final ValueChanged<double> onSpeedChanged;

  const AvatarControlsBar({
    super.key,
    required this.gender,
    required this.speed,
    required this.onGenderChanged,
    required this.onSpeedChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppTheme.cardWhite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.navyDark.withValues(alpha: 0.08)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.navyDark.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // زر التبديل بين رجل وامرأة
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF2F7),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: AvatarGender.values.map((option) {
                final selected = option == gender;
                return InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => onGenderChanged(option),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: selected ? AppTheme.navyDark : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      option.shortLabelAr,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: selected ? Colors.white : AppTheme.navyDark,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          // أزرار سرعة الحركة (0.5x / 0.75x / 1.0x)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: AppConstants.supportedSpeeds.map((option) {
              final selected = (option - speed).abs() < 0.01;
              final label = option == 1.0 ? '1.0x' : '${option}x';
              return Padding(
                padding: const EdgeInsets.only(right: 4),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => onSpeedChanged(option),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppTheme.tealPrimary
                          : const Color(0xFFEAF2F7),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: selected ? Colors.white : AppTheme.navyDark,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
