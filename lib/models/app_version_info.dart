/// نموذج معلومات إصدار التطبيق المسترجع من ملف `version.json`.
class AppVersionInfo {
  final String latestVersion;
  final int buildNumber;
  final String dictionaryVersion;
  final String releaseNotes;
  final String apkUrl;

  const AppVersionInfo({
    required this.latestVersion,
    required this.buildNumber,
    required this.dictionaryVersion,
    required this.releaseNotes,
    required this.apkUrl,
  });

  factory AppVersionInfo.fromJson(Map<String, dynamic> json) {
    return AppVersionInfo(
      latestVersion: json['latest_version'] as String? ?? '1.0.0',
      buildNumber: (json['build_number'] as num?)?.toInt() ?? 1,
      dictionaryVersion: json['dictionary_version'] as String? ?? '1.0.0',
      releaseNotes: json['release_notes'] as String? ?? '',
      apkUrl: json['apk_url'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'latest_version': latestVersion,
    'build_number': buildNumber,
    'dictionary_version': dictionaryVersion,
    'release_notes': releaseNotes,
    'apk_url': apkUrl,
  };

  /// يقارن هذا الإصدار بالإصدار المثبت حالياً لمعرفة إن كان أحدث.
  bool isNewerThan({
    required String installedVersion,
    required int installedBuildNumber,
  }) {
    if (buildNumber > installedBuildNumber) return true;
    if (buildNumber < installedBuildNumber) return false;
    return compareSemver(latestVersion, installedVersion) > 0;
  }

  /// مقارنة دلالية لرقمي إصدار مثل `1.2.0` مقابل `1.10.0`.
  static int compareSemver(String a, String b) {
    final partsA = a
        .split('.')
        .map((p) => int.tryParse(p.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0)
        .toList();
    final partsB = b
        .split('.')
        .map((p) => int.tryParse(p.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0)
        .toList();

    final maxLen = partsA.length > partsB.length
        ? partsA.length
        : partsB.length;
    for (var i = 0; i < maxLen; i++) {
      final vA = i < partsA.length ? partsA[i] : 0;
      final vB = i < partsB.length ? partsB[i] : 0;
      if (vA != vB) return vA.compareTo(vB);
    }
    return 0;
  }
}
