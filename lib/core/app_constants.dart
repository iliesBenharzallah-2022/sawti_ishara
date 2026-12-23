/// ثوابت التطبيق العامة وإعدادات المزامنة والتحديث عن بُعد.
abstract final class AppConstants {
  static const String appName = 'صوتي إشارة';
  static const String appNameEn = 'Sawti Ishara';
  static const String defaultLocaleCode = 'dz_ar';

  /// مسار ملف القاموس المحلي المضمّن داخل التطبيق.
  static const String localDictionaryAssetPath =
      'assets/dictionary/dictionary_dz_ar.json';

  /// رابط GitHub Raw الأساسي للمزامنة وفحص التحديثات.
  static const String githubRawBaseUrl =
      'https://raw.githubusercontent.com/iliesBenharzallah-2022/sawti_ishara/main';

  static const String remoteDictionaryUrl =
      '$githubRawBaseUrl/assets/dictionary/dictionary_dz_ar.json';

  static const String remoteVersionUrl = '$githubRawBaseUrl/version.json';

  /// مفاتيح التخزين المحلي (SharedPreferences).
  static const String prefDictionaryVersion = 'dictionary_version';
  static const String prefAvatarGender = 'avatar_gender';
  static const String prefAnimationSpeed = 'animation_speed';
  static const String prefAutoCheckUpdates = 'auto_check_updates';

  /// سرعات عرض الإشارة المدعومة.
  static const List<double> supportedSpeeds = [0.5, 0.75, 1.0];
}
