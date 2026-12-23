import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../models/sign_entry.dart';
import '../services/dictionary_service.dart';
import '../widgets/sign_hand_painter.dart';

/// شاشة تصفح والبحث في القاموس المحلي (50 إشارة بالعربية والدارجة الجزائرية).
class DictionaryScreen extends StatefulWidget {
  final DictionaryService dictionaryService;
  final ValueChanged<SignEntry> onSelectEntry;

  const DictionaryScreen({
    super.key,
    required this.dictionaryService,
    required this.onSelectEntry,
  });

  @override
  State<DictionaryScreen> createState() => _DictionaryScreenState();
}

class _DictionaryScreenState extends State<DictionaryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'الكل';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<SignEntry> get _filteredEntries {
    final query = _searchController.text.trim();
    if (query.isEmpty) {
      return widget.dictionaryService.entriesByCategory(_selectedCategory);
    }
    final matches = widget.dictionaryService.search(query, limit: 50);
    final entries = matches.map((m) => m.entry).toList();
    if (_selectedCategory == 'الكل') return entries;
    return entries.where((e) => e.category == _selectedCategory).toList();
  }

  @override
  Widget build(BuildContext context) {
    final categories = ['الكل', ...widget.dictionaryService.categories];
    final items = _filteredEntries;

    return Column(
      children: [
        // شريط البحث الفوري
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
          child: TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'ابحث بالعربية أو الدارجة (مثلاً: سبيطار، يعيشك)...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                    )
                  : null,
              filled: true,
              fillColor: AppTheme.cardWhite,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: AppTheme.navyDark.withValues(alpha: 0.12),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: AppTheme.navyDark.withValues(alpha: 0.12),
                ),
              ),
            ),
          ),
        ),

        // أزرار الفئات الثماني
        SizedBox(
          height: 42,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            itemCount: categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (context, index) {
              final cat = categories[index];
              final active = cat == _selectedCategory;
              return ChoiceChip(
                label: Text(
                  cat,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: active ? Colors.white : AppTheme.navyDark,
                  ),
                ),
                selected: active,
                checkmarkColor: Colors.white,
                selectedColor: AppTheme.navyDark,
                backgroundColor: AppTheme.cardWhite,
                onSelected: (_) => setState(() => _selectedCategory = cat),
              );
            },
          ),
        ),
        const SizedBox(height: 8),

        // قائمة الإشارات مع صورة مصغّرة واضحة لشكل اليد
        Expanded(
          child: items.isEmpty
              ? const Center(
                  child: Text(
                    'لم نجد إشارة مطابقة لبحثك.',
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 16),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final entry = items[index];
                    final handShape = HandShapeHelper.fromCode(
                      entry.gesture.handShape,
                    );
                    return Card(
                      margin: EdgeInsets.zero,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => widget.onSelectEntry(entry),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              Container(
                                width: 54,
                                height: 60,
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: AppTheme.navyDark.withValues(
                                    alpha: 0.06,
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: SignHandWidget(
                                  shape: handShape,
                                  size: 46,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Flexible(
                                          child: Text(
                                            entry.word,
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.bold,
                                              color: AppTheme.navyDark,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFEAF2F7),
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                          child: Text(
                                            entry.category,
                                            style: const TextStyle(
                                              fontSize: 10.5,
                                              color: AppTheme.tealPrimary,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      entry.arslDescription,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.textSecondary,
                                        height: 1.35,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      entry.keywords.take(4).join(' • '),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppTheme.tealPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
