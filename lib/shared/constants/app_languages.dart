import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';

class AppLanguage {
  final String code;
  final String nativeName;
  final String englishName;
  final String flag;
  final String badge;
  final Locale locale;
  final bool isRtl;

  const AppLanguage({
    required this.code,
    required this.nativeName,
    required this.englishName,
    required this.flag,
    required this.badge,
    required this.locale,
    this.isRtl = false,
  });
}

class AppLanguages {
  static const List<AppLanguage> supportedLanguages = [
    AppLanguage(
      code: 'en',
      nativeName: 'English',
      englishName: 'English',
      flag: '🇬🇧',
      badge: 'EN',
      locale: Locale('en'),
    ),
    AppLanguage(
      code: 'ml',
      nativeName: 'മലയാളം',
      englishName: 'Malayalam',
      flag: '🇮🇳',
      badge: 'ML',
      locale: Locale('ml'),
    ),
    AppLanguage(
      code: 'hi',
      nativeName: 'हिन्दी',
      englishName: 'Hindi',
      flag: '🇮🇳',
      badge: 'HI',
      locale: Locale('hi'),
    ),
    AppLanguage(
      code: 'ta',
      nativeName: 'தமிழ்',
      englishName: 'Tamil',
      flag: '🇮🇳',
      badge: 'TA',
      locale: Locale('ta'),
    ),
    AppLanguage(
      code: 'kn',
      nativeName: 'ಕನ್ನಡ',
      englishName: 'Kannada',
      flag: '🇮🇳',
      badge: 'KN',
      locale: Locale('kn'),
    ),
  ];

  static const Locale defaultLocale = Locale('en');

  static Locale getLocale(BuildContext context) {
    try {
      return EasyLocalization.of(context)?.locale ?? defaultLocale;
    } catch (_) {
      return defaultLocale;
    }
  }

  static List<Locale> get supportedLocales {
    final seen = <String>{};
    final list = <Locale>[];
    for (final lang in supportedLanguages) {
      if (seen.add(lang.locale.languageCode)) {
        list.add(lang.locale);
      }
    }
    return list;
  }

  static AppLanguage getLanguage(Locale locale) {
    return supportedLanguages.firstWhere(
      (lang) => lang.locale.languageCode == locale.languageCode,
      orElse: () => supportedLanguages.first,
    );
  }

  static AppLanguage getLanguageByCode(String code) {
    final lower = code.toLowerCase().trim();
    return supportedLanguages.firstWhere(
      (lang) =>
          lang.code.toLowerCase() == lower ||
          lang.badge.toLowerCase() == lower ||
          lang.englishName.toLowerCase() == lower ||
          (lower.contains('en') && lang.code == 'en') ||
          (lower.contains('malayalam') && lang.code == 'ml') ||
          (lower.contains('hindi') && lang.code == 'hi') ||
          (lower.contains('tamil') && lang.code == 'ta') ||
          (lower.contains('kannada') && lang.code == 'kn'),
      orElse: () => supportedLanguages.first,
    );
  }
}
