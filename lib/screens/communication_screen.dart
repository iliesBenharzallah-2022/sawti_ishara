import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../models/app_settings.dart';
import '../models/sign_entry.dart';
import '../widgets/avatar_controls_bar.dart';
import '../widgets/sign_avatar.dart';

/// شاشة التواصل الرئيسية (الاتجاه الأول: الصوت / النص ← لغة الإشارة).
class CommunicationScreen extends StatefulWidget {
  final SignEntry? currentEntry;
  final List<SignEntry> quickEntries;
  final AvatarGender gender;
  final double speed;
  final String spokenText;
  final bool isListening;
  final List<SignEntry> sequence;
  final int sequenceIndex;
  final ValueChanged<AvatarGender> onGenderChanged;
  final ValueChanged<double> onSpeedChanged;
  final ValueChanged<SignEntry> onSelectEntry;
  final ValueChanged<String> onSubmitText;
  final VoidCallback onMicPressed;

  const CommunicationScreen({
    super.key,
    required this.currentEntry,
    required this.quickEntries,
    required this.gender,
    required this.speed,
    required this.spokenText,
    required this.isListening,
    required this.sequence,
    required this.sequenceIndex,
    required this.onGenderChanged,
    required this.onSpeedChanged,
    required this.onSelectEntry,
    required this.onSubmitText,
    required this.onMicPressed,
  });

  @override
  State<CommunicationScreen> createState() => _CommunicationScreenState();
}

class _CommunicationScreenState extends State<CommunicationScreen> {
  final TextEditingController _textController = TextEditingController();

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _sendTypedText() {
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    widget.onSubmitText(text);
    _textController.clear();
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      children: [
        // شريط التبديل (رجل / امرأة) + سرعة الحركة
        AvatarControlsBar(
          gender: widget.gender,
          speed: widget.speed,
          onGenderChanged: widget.onGenderChanged,
          onSpeedChanged: widget.onSpeedChanged,
        ),
        const SizedBox(height: 10),

        // منصة الأفاتار المتحرك بيدين واضحتين
        SignAvatar(
          entry: widget.currentEntry,
          gender: widget.gender,
          speed: widget.speed,
        ),
        const SizedBox(height: 10),

        // شريط تسلسل الجملة إن كانت هناك أكثر من إشارة
        if (widget.sequence.length > 1) ...[
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: widget.sequence.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (context, index) {
                final item = widget.sequence[index];
                final active = index == widget.sequenceIndex;
                return ChoiceChip(
                  label: Text(item.word),
                  selected: active,
                  selectedColor: AppTheme.aquaAccent.withValues(alpha: 0.35),
                  onSelected: (_) => widget.onSelectEntry(item),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
        ],

        // بطاقة النص المنطوق والأزرار السريعة
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'النص المنطوق أو المكتوب',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    Text(
                      widget.isListening ? '● يستمع الآن...' : 'جاهز',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: widget.isListening
                            ? const Color(0xFFC62828)
                            : AppTheme.tealPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  widget.spokenText.isEmpty
                      ? 'اضغط الميكروفون وتحدث بالعربية البسيطة أو الدارجة الجزائرية.'
                      : '«${widget.spokenText}»',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _textController,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _sendTypedText(),
                        decoration: InputDecoration(
                          hintText: 'أو اكتب جملة مثل: واش راك، الما...',
                          hintStyle: const TextStyle(fontSize: 12.5),
                          filled: true,
                          fillColor: AppTheme.surfaceLight,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: _sendTypedText,
                      style: IconButton.styleFrom(
                        backgroundColor: AppTheme.tealPrimary,
                      ),
                      icon: const Icon(Icons.send_rounded, color: Colors.white),
                      tooltip: 'تحويل إلى إشارة',
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: widget.quickEntries.map((entry) {
                    final isEmergency =
                        entry.category == 'طوارئ وصحة' ||
                        entry.id == 'musaada';
                    return ActionChip(
                      visualDensity: VisualDensity.compact,
                      label: Text(
                        entry.word,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: isEmergency
                              ? const Color(0xFFA4262C)
                              : AppTheme.navyDark,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      backgroundColor: isEmergency
                          ? const Color(0xFFFEE8E7)
                          : const Color(0xFFEAF2F7),
                      side: BorderSide.none,
                      onPressed: () => widget.onSelectEntry(entry),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),

        // زر الميكروفون الرئيسي
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton.icon(
            onPressed: widget.onMicPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: widget.isListening
                  ? const Color(0xFFB3261E)
                  : AppTheme.navyDark,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 3,
            ),
            icon: Icon(
              widget.isListening ? Icons.stop_rounded : Icons.mic_rounded,
              size: 24,
            ),
            label: Text(
              widget.isListening ? 'إيقاف الاستماع' : 'اضغط وتحدث بالعربية',
              style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }
}
