/// Onboarding flow state.
enum OnboardingStep {
  intro,
  setupForm,
  pinSetup,
  biometricSetup,
  complete,
}

/// Teacher profile data collected during onboarding.
class TeacherProfileDraft {
  final String name;
  final String? instituteName;
  final String? phone;
  final String? logoPath;
  final String currency;
  final String language;
  final int defaultBillingDay;

  const TeacherProfileDraft({
    this.name = '',
    this.instituteName,
    this.phone,
    this.logoPath,
    this.currency = 'BDT',
    this.language = 'en',
    this.defaultBillingDay = 1,
  });

  TeacherProfileDraft copyWith({
    String? name,
    String? instituteName,
    String? phone,
    String? logoPath,
    String? currency,
    String? language,
    int? defaultBillingDay,
  }) {
    return TeacherProfileDraft(
      name: name ?? this.name,
      instituteName: instituteName ?? this.instituteName,
      phone: phone ?? this.phone,
      logoPath: logoPath ?? this.logoPath,
      currency: currency ?? this.currency,
      language: language ?? this.language,
      defaultBillingDay: defaultBillingDay ?? this.defaultBillingDay,
    );
  }
}
