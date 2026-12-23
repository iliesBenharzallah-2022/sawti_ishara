/// بيانات وصف حركة الأفاتار لإشارة معينة في القاموس.
class AvatarGestureCue {
  final String code;
  final bool twoHands;
  final String motion;
  final String location;
  final String handShape;
  final String expression;
  final int repeat;

  const AvatarGestureCue({
    required this.code,
    required this.twoHands,
    required this.motion,
    required this.location,
    required this.handShape,
    required this.expression,
    required this.repeat,
  });

  factory AvatarGestureCue.fromJson(Map<String, dynamic> json) {
    return AvatarGestureCue(
      code: json['code'] as String? ?? 'wave_head',
      twoHands: json['two_hands'] as bool? ?? false,
      motion: json['motion'] as String? ?? 'wave',
      location: json['location'] as String? ?? 'chest',
      handShape: json['hand_shape'] as String? ?? 'open',
      expression: json['expression'] as String? ?? 'neutral',
      repeat: (json['repeat'] as num?)?.toInt() ?? 1,
    );
  }

  Map<String, dynamic> toJson() => {
    'code': code,
    'two_hands': twoHands,
    'motion': motion,
    'location': location,
    'hand_shape': handShape,
    'expression': expression,
    'repeat': repeat,
  };
}

/// مدخل واحد داخل قاموس لغة الإشارة.
class SignEntry {
  final String id;
  final String word;
  final String category;
  final List<String> keywords;
  final String arslDescription;
  final AvatarGestureCue gesture;

  const SignEntry({
    required this.id,
    required this.word,
    required this.category,
    required this.keywords,
    required this.arslDescription,
    required this.gesture,
  });

  factory SignEntry.fromJson(Map<String, dynamic> json) {
    final rawKeywords = json['keywords'] as List<dynamic>? ?? const [];
    final rawGesture = json['gesture'] as Map<String, dynamic>? ?? const {};

    return SignEntry(
      id: json['id'] as String? ?? '',
      word: json['word'] as String? ?? '',
      category: json['category'] as String? ?? '',
      keywords: rawKeywords.map((item) => item.toString()).toList(),
      arslDescription: json['arsl_description'] as String? ?? '',
      gesture: AvatarGestureCue.fromJson(rawGesture),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'word': word,
    'category': category,
    'keywords': keywords,
    'arsl_description': arslDescription,
    'gesture': gesture.toJson(),
  };
}

/// حاوية القاموس الكامل مع رقم الإصدار واللغة والفئات.
class SignDictionary {
  final int schemaVersion;
  final String version;
  final String locale;
  final String languageName;
  final String updatedAt;
  final List<String> categories;
  final List<SignEntry> entries;

  const SignDictionary({
    required this.schemaVersion,
    required this.version,
    required this.locale,
    required this.languageName,
    required this.updatedAt,
    required this.categories,
    required this.entries,
  });

  factory SignDictionary.fromJson(Map<String, dynamic> json) {
    final rawCategories = json['categories'] as List<dynamic>? ?? const [];
    final rawEntries = json['entries'] as List<dynamic>? ?? const [];

    return SignDictionary(
      schemaVersion: (json['schema_version'] as num?)?.toInt() ?? 1,
      version: json['version'] as String? ?? '1.0.0',
      locale: json['locale'] as String? ?? 'dz_ar',
      languageName: json['language_name'] as String? ?? '',
      updatedAt: json['updated_at'] as String? ?? '',
      categories: rawCategories.map((item) => item.toString()).toList(),
      entries: rawEntries
          .whereType<Map<String, dynamic>>()
          .map(SignEntry.fromJson)
          .where((entry) => entry.id.isNotEmpty && entry.word.isNotEmpty)
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'schema_version': schemaVersion,
    'version': version,
    'locale': locale,
    'language_name': languageName,
    'updated_at': updatedAt,
    'categories': categories,
    'entries': entries.map((e) => e.toJson()).toList(),
  };
}

/// نتيجة مطابقة كلمة أو عبارة مع مدخل في القاموس.
class SignMatchResult {
  final SignEntry entry;
  final double score;
  final String matchedPhrase;

  const SignMatchResult({
    required this.entry,
    required this.score,
    required this.matchedPhrase,
  });
}

/// حالة مزامنة القاموس مع النسخة السحابية.
enum DictionarySyncStatus { updated, upToDate, failed }

/// تقرير نتيجة فحص وتحديث القاموس عن بُعد.
class DictionarySyncResult {
  final DictionarySyncStatus status;
  final String currentVersion;
  final String? remoteVersion;
  final int entryCount;
  final String messageAr;

  const DictionarySyncResult({
    required this.status,
    required this.currentVersion,
    required this.entryCount,
    required this.messageAr,
    this.remoteVersion,
  });
}
