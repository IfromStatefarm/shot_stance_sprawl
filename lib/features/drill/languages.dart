class AppLanguage {
  final String code;
  final String name;

  const AppLanguage({
    required this.code,
    required this.name,
  });
}

/// Languages supported by the interface. Voice packs use the same language
/// codes. Interface languages may be available before a matching voice pack;
/// in that case the selected training audio remains in use.
const supportedAppLanguages = <AppLanguage>[
  AppLanguage(code: 'en', name: 'English'),
  AppLanguage(code: 'es', name: 'Español'),
  AppLanguage(code: 'ru', name: 'Русский'),
];

bool isSupportedAppLanguage(String code) =>
    supportedAppLanguages.any((language) => language.code == code);
