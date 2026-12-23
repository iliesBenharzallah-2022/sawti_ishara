/// اختيار شخصية الأفاتار التي تؤدي لغة الإشارة.
enum AvatarGender { male, female }

extension AvatarGenderLabel on AvatarGender {
  String get labelAr => switch (this) {
    AvatarGender.male => 'رجل بالغ',
    AvatarGender.female => 'امرأة',
  };

  String get shortLabelAr => switch (this) {
    AvatarGender.male => 'رجل',
    AvatarGender.female => 'امرأة',
  };
}
