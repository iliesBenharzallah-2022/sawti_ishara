import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_constants.dart';
import '../models/app_version_info.dart';
import '../models/sign_entry.dart';

/// خدمة إدارة قاموس لغة الإشارة:
/// - التحميل من النسخة المحلية أو التخزين المحدّث عن بُعد
/// - دعم إضافة لغات ولهجات أخرى مستقبلاً دون إعادة بناء التطبيق
/// - البحث الفوري والمطابقة الذكية (Keyword / Fuzzy Matching)
/// - المزامنة التلقائية عبر رابط GitHub Raw
class DictionaryService {
  DictionaryService({
    this._localeCode = AppConstants.defaultLocaleCode,
    String? remoteUrl,
    http.Client? httpClient,
  }) : _remoteUrl = remoteUrl ?? AppConstants.remoteDictionaryUrl,
       _httpClient = httpClient ?? http.Client();

  String _localeCode;
  String _remoteUrl;
  final http.Client _httpClient;

  SignDictionary? _dictionary;
  bool _loadedFromCache = false;

  /// خريطة بحث مُفهرسة بعد التطبيع لتسريع المطابقة الفورية.
  final List<_NormalizedPhraseIndex> _phraseIndex = [];

  SignDictionary? get dictionary => _dictionary;
  List<SignEntry> get entries => _dictionary?.entries ?? const [];
  List<String> get categories => _dictionary?.categories ?? const [];
  String get version => _dictionary?.version ?? '0.0.0';
  String get localeCode => _localeCode;
  bool get loadedFromCache => _loadedFromCache;

  /// يتيح تبديل اللغة أو اللهجة مستقبلاً (مثل `dz_ar` أو `fr` أو `en`).
  Future<void> switchLocale({
    required String newLocaleCode,
    required String remoteUrl,
  }) async {
    _localeCode = newLocaleCode;
    _remoteUrl = remoteUrl;
    await loadDictionary();
  }

  /// تحميل القاموس مع تفضيل النسخة المخزّنة محلياً إن كانت أحدث من المدمجة.
  Future<SignDictionary> loadDictionary() async {
    final assetPath = 'assets/dictionary/dictionary_$_localeCode.json';
    SignDictionary? assetDict;

    try {
      final rawAsset = await rootBundle.loadString(assetPath);
      assetDict = _parseDictionary(rawAsset);
    } catch (_) {
      // في حال لغة مضافة عن بُعد فقط وغير مدمجة داخل التطبيق
      assetDict = null;
    }

    SignDictionary? cachedDict;
    try {
      final cacheFile = await _getCacheFile();
      if (await cacheFile.exists()) {
        final rawCache = await cacheFile.readAsString();
        cachedDict = _parseDictionary(rawCache);
      }
    } catch (_) {
      cachedDict = null;
    }

    if (cachedDict != null &&
        (assetDict == null ||
            AppVersionInfo.compareSemver(
                  cachedDict.version,
                  assetDict.version,
                ) >=
                0)) {
      _setActiveDictionary(cachedDict, fromCache: true);
      return cachedDict;
    }

    if (assetDict != null) {
      _setActiveDictionary(assetDict, fromCache: false);
      return assetDict;
    }

    throw StateError('تعذر تحميل القاموس للغة $_localeCode');
  }

  /// تحميل القاموس مباشرة من نص JSON (مفيد للاختبارات أو الاستيراد المباشر).
  SignDictionary loadFromJsonString(String rawJson) {
    final parsed = _parseDictionary(rawJson);
    _setActiveDictionary(parsed, fromCache: false);
    return parsed;
  }

  /// مزامنة القاموس مع رابط GitHub Raw عند توفر الإنترنت.
  Future<DictionarySyncResult> syncWithRemote({
    Duration timeout = const Duration(seconds: 10),
  }) async {
    final currentVersion = version;

    try {
      final uri = Uri.parse(_remoteUrl);
      final response = await _httpClient.get(uri).timeout(timeout);

      if (response.statusCode != 200) {
        return DictionarySyncResult(
          status: DictionarySyncStatus.failed,
          currentVersion: currentVersion,
          entryCount: entries.length,
          messageAr: 'تعذر الوصول إلى القاموس السحابي (رمز ${response.statusCode}).',
        );
      }

      final remoteJson = utf8.decode(response.bodyBytes);
      final remoteDict = _parseDictionary(remoteJson);

      if (remoteDict.entries.isEmpty) {
        return DictionarySyncResult(
          status: DictionarySyncStatus.failed,
          currentVersion: currentVersion,
          entryCount: entries.length,
          messageAr: 'ملف القاموس السحابي فارغ أو غير صالح.',
        );
      }

      final comparison = AppVersionInfo.compareSemver(
        remoteDict.version,
        currentVersion,
      );

      if (comparison <= 0) {
        return DictionarySyncResult(
          status: DictionarySyncStatus.upToDate,
          currentVersion: currentVersion,
          remoteVersion: remoteDict.version,
          entryCount: entries.length,
          messageAr: 'القاموس محدّث بالفعل إلى آخر إصدار ($currentVersion).',
        );
      }

      final cacheFile = await _getCacheFile();
      await cacheFile.parent.create(recursive: true);
      final tempFile = File('${cacheFile.path}.tmp');
      await tempFile.writeAsString(remoteJson, flush: true);
      await tempFile.rename(cacheFile.path);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        '${AppConstants.prefDictionaryVersion}_$_localeCode',
        remoteDict.version,
      );

      _setActiveDictionary(remoteDict, fromCache: true);

      return DictionarySyncResult(
        status: DictionarySyncStatus.updated,
        currentVersion: remoteDict.version,
        remoteVersion: remoteDict.version,
        entryCount: remoteDict.entries.length,
        messageAr:
            'تم تحديث القاموس بنجاح إلى الإصدار ${remoteDict.version} (${remoteDict.entries.length} إشارة).',
      );
    } on SocketException {
      return DictionarySyncResult(
        status: DictionarySyncStatus.failed,
        currentVersion: currentVersion,
        entryCount: entries.length,
        messageAr: 'لا يوجد اتصال بالإنترنت حالياً؛ يتم استخدام القاموس المحلي.',
      );
    } catch (_) {
      return DictionarySyncResult(
        status: DictionarySyncStatus.failed,
        currentVersion: currentVersion,
        entryCount: entries.length,
        messageAr: 'تعذر التحقق من تحديث القاموس الآن؛ يرجى المحاولة لاحقاً.',
      );
    }
  }

  /// إرجاع جميع الإشارات ضمن فئة محددة (أو الكل إذا كانت الفئة فارغة).
  List<SignEntry> entriesByCategory(String? category) {
    if (category == null || category.trim().isEmpty || category == 'الكل') {
      return entries;
    }
    return entries.where((e) => e.category == category).toList();
  }

  /// بحث فوري وذكي في القاموس (يشمل الكلمة، الكلمات المفتاحية بالدارجة، والوصف).
  List<SignMatchResult> search(String query, {int limit = 20}) {
    final normalizedQuery = normalizeArabic(query);
    if (normalizedQuery.isEmpty) {
      return entries
          .take(limit)
          .map(
            (e) => SignMatchResult(entry: e, score: 1.0, matchedPhrase: e.word),
          )
          .toList();
    }

    final bestById = <String, SignMatchResult>{};

    for (final item in _phraseIndex) {
      final score = _scorePhrase(normalizedQuery, item.normalizedPhrase);
      if (score >= 0.55) {
        final existing = bestById[item.entry.id];
        if (existing == null || score > existing.score) {
          bestById[item.entry.id] = SignMatchResult(
            entry: item.entry,
            score: score,
            matchedPhrase: item.originalPhrase,
          );
        }
      }
    }

    // بحث ثانوي داخل وصف الإشارة عند قلة النتائج
    for (final entry in entries) {
      if (bestById.containsKey(entry.id)) continue;
      final normalizedDesc = normalizeArabic(entry.arslDescription);
      if (normalizedDesc.contains(normalizedQuery)) {
        bestById[entry.id] = SignMatchResult(
          entry: entry,
          score: 0.58,
          matchedPhrase: entry.word,
        );
      }
    }

    final results = bestById.values.toList()
      ..sort((a, b) => b.score.compareTo(a.score));
    return results.take(limit).toList();
  }

  /// مطابقة أفضل إشارة مفردة لنص منطوق قصير.
  SignMatchResult? findBestMatch(String spokenText) {
    final matches = search(spokenText, limit: 1);
    if (matches.isEmpty || matches.first.score < 0.72) return null;
    return matches.first;
  }

  /// تحويل جملة منطوقة كاملة إلى تسلسل مرتب من الإشارات.
  /// يعتمد على مطابقة أطول عبارة ممكنة أولاً (مثل "صباح الخير") قبل الكلمات المفردة.
  List<SignMatchResult> translateSentenceToSigns(String spokenText) {
    final normalized = normalizeArabic(spokenText);
    if (normalized.isEmpty || _phraseIndex.isEmpty) return const [];

    final tokens = normalized.split(' ').where((t) => t.isNotEmpty).toList();
    final results = <SignMatchResult>[];
    var i = 0;

    while (i < tokens.length) {
      SignMatchResult? bestMatch;
      var consumedTokens = 1;

      final maxWindow = math.min(4, tokens.length - i);
      for (var window = maxWindow; window >= 1; window--) {
        final candidate = tokens.sublist(i, i + window).join(' ');
        final candidateStripped = _stripDefiniteArticle(candidate);

        // 1. بحث مطابق تماماً (أولوية قصوى للعبارات الأطول)
        for (final item in _phraseIndex) {
          if (item.normalizedPhrase == candidate ||
              item.strippedPhrase == candidate ||
              item.normalizedPhrase == candidateStripped ||
              item.strippedPhrase == candidateStripped) {
            bestMatch = SignMatchResult(
              entry: item.entry,
              score: 1.0,
              matchedPhrase: item.originalPhrase,
            );
            consumedTokens = window;
            break;
          }
        }

        if (bestMatch != null) break;

        // 2. مطابقة تقريبية (Fuzzy) للكلمة المفردة فقط لتجنب التداخل الخاطئ
        if (window == 1 && candidate.length >= 3) {
          double topScore = 0.0;
          _NormalizedPhraseIndex? topItem;
          for (final item in _phraseIndex) {
            if (item.tokenCount != 1) continue;
            final sim = _similarity(candidateStripped, item.strippedPhrase);
            if (sim > topScore) {
              topScore = sim;
              topItem = item;
            }
          }
          if (topItem != null && topScore >= 0.74) {
            bestMatch = SignMatchResult(
              entry: topItem.entry,
              score: topScore,
              matchedPhrase: topItem.originalPhrase,
            );
            consumedTokens = 1;
          }
        }
      }

      if (bestMatch != null) {
        results.add(bestMatch);
      }
      i += consumedTokens;
    }

    return results;
  }

  /// تطبيع النص العربي لتسهيل المطابقة مع الفصحى والدارجة الجزائرية.
  static String normalizeArabic(String input) {
    var text = input.trim().toLowerCase();
    // إزالة التشكيل والتطويل
    text = text.replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640]'), '');
    // توحيد الألف والياء والتاء المربوطة والهمزات
    text = text
        .replaceAll(RegExp(r'[أإآٱ]'), 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي');
    // إزالة علامات الترقيم
    text = text.replaceAll(
      RegExp(r'[^\u0600-\u06FFa-z0-9\s]'),
      ' ',
    );
    // إزالة علامات الاستفهام والفاصلة العربية
    text = text.replaceAll(RegExp(r'[؟،؛:!?.]'), ' ');
    // توحيد المسافات
    text = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    return text;
  }

  static String _stripDefiniteArticle(String word) {
    if (word.startsWith('ال') && word.length > 3) {
      return word.substring(2);
    }
    return word;
  }

  double _scorePhrase(String query, String target) {
    if (query == target) return 1.0;

    final queryStripped = _stripDefiniteArticle(query);
    final targetStripped = _stripDefiniteArticle(target);
    if (queryStripped == targetStripped) return 0.98;

    if (target.startsWith(query) || targetStripped.startsWith(queryStripped)) {
      return 0.92;
    }
    if (target.contains(query) || targetStripped.contains(queryStripped)) {
      return 0.86;
    }
    if (query.contains(target) && target.length >= 2) {
      return 0.80;
    }

    return _similarity(queryStripped, targetStripped);
  }

  /// حساب نسبة التشابه (0.0 إلى 1.0) عبر مسافة ليفنشتاين (Levenshtein Distance).
  static double _similarity(String a, String b) {
    if (a == b) return 1.0;
    if (a.isEmpty || b.isEmpty) return 0.0;

    final distance = _levenshtein(a, b);
    final maxLen = math.max(a.length, b.length);
    return 1.0 - (distance / maxLen);
  }

  static int _levenshtein(String a, String b) {
    final lenA = a.length;
    final lenB = b.length;
    final prev = List<int>.generate(lenB + 1, (i) => i);
    final curr = List<int>.filled(lenB + 1, 0);

    for (var i = 1; i <= lenA; i++) {
      curr[0] = i;
      for (var j = 1; j <= lenB; j++) {
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        curr[j] = math.min(
          math.min(curr[j - 1] + 1, prev[j] + 1),
          prev[j - 1] + cost,
        );
      }
      for (var j = 0; j <= lenB; j++) {
        prev[j] = curr[j];
      }
    }
    return prev[lenB];
  }

  SignDictionary _parseDictionary(String rawJson) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    return SignDictionary.fromJson(decoded);
  }

  void _setActiveDictionary(SignDictionary dict, {required bool fromCache}) {
    _dictionary = dict;
    _loadedFromCache = fromCache;
    _phraseIndex.clear();

    for (final entry in dict.entries) {
      final phrases = <String>{entry.word, ...entry.keywords};
      for (final phrase in phrases) {
        final norm = normalizeArabic(phrase);
        if (norm.isEmpty) continue;
        _phraseIndex.add(
          _NormalizedPhraseIndex(
            entry: entry,
            originalPhrase: phrase,
            normalizedPhrase: norm,
            strippedPhrase: _stripDefiniteArticle(norm),
            tokenCount: norm.split(' ').length,
          ),
        );
      }
    }
  }

  Future<File> _getCacheFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/dictionaries/dictionary_$_localeCode.json');
  }
}

class _NormalizedPhraseIndex {
  final SignEntry entry;
  final String originalPhrase;
  final String normalizedPhrase;
  final String strippedPhrase;
  final int tokenCount;

  const _NormalizedPhraseIndex({
    required this.entry,
    required this.originalPhrase,
    required this.normalizedPhrase,
    required this.strippedPhrase,
    required this.tokenCount,
  });
}
