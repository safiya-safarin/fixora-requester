import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:easy_localization/src/localization.dart';
import 'package:easy_localization/src/translations.dart';
import 'package:fixora_requester/shared/constants/app_languages.dart';
import 'package:fixora_requester/shared/utils/shared_preferences_helper.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/settings/language_selection_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    EasyLocalization.logger.enableBuildModes = [];
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'app_language': 'English',
      'is_domestic': false,
    });
    initTestLocalization('en');
  });

  group('1. AppLanguages Model & Constants Tests', () {
    test('contains exactly the five agreed supported languages', () {
      final codes = AppLanguages.supportedLanguages.map((l) => l.code).toList();
      expect(codes.length, 5);
      expect(codes, equals(['en', 'ml', 'hi', 'ta', 'kn']));
    });

    test('defaultLocale is English', () {
      expect(AppLanguages.defaultLocale, const Locale('en'));
    });

    test(
      'supportedLocales returns all 5 supported Locales without duplicates',
      () {
        final locales = AppLanguages.supportedLocales;
        final languageCodes = locales.map((l) => l.languageCode).toList();
        expect(languageCodes.length, 5);
        expect(languageCodes, equals(['en', 'ml', 'hi', 'ta', 'kn']));
      },
    );

    test('getLanguage returns correct AppLanguage and falls back cleanly', () {
      final en = AppLanguages.getLanguage(const Locale('en'));
      expect(en.englishName, 'English');
      expect(en.nativeName, 'English');
      expect(en.badge, 'EN');

      final ml = AppLanguages.getLanguage(const Locale('ml'));
      expect(ml.nativeName, 'മലയാളം');
      expect(ml.englishName, 'Malayalam');
      expect(ml.badge, 'ML');

      final hi = AppLanguages.getLanguage(const Locale('hi'));
      expect(hi.nativeName, 'हिन्दी');
      expect(hi.englishName, 'Hindi');
      expect(hi.badge, 'HI');

      final ta = AppLanguages.getLanguage(const Locale('ta'));
      expect(ta.nativeName, 'தமிழ்');
      expect(ta.englishName, 'Tamil');
      expect(ta.badge, 'TA');

      final kn = AppLanguages.getLanguage(const Locale('kn'));
      expect(kn.nativeName, 'ಕನ್ನಡ');
      expect(kn.englishName, 'Kannada');
      expect(kn.badge, 'KN');

      // Unknown fallback
      final unknown = AppLanguages.getLanguage(const Locale('zz'));
      expect(unknown.code, 'en');
    });

    test('getLanguageByCode is case-insensitive and backward compatible', () {
      expect(AppLanguages.getLanguageByCode('ML').nativeName, 'മലയാളം');
      expect(AppLanguages.getLanguageByCode('Hi').nativeName, 'हिन्दी');
      expect(AppLanguages.getLanguageByCode('tA').nativeName, 'தமிழ்');
      expect(AppLanguages.getLanguageByCode('KN').nativeName, 'ಕನ್ನಡ');
      expect(AppLanguages.getLanguageByCode('EN').englishName, 'English');
      expect(AppLanguages.getLanguageByCode('English (US)').code, 'en');
      expect(AppLanguages.getLanguageByCode('English (UK)').code, 'en');
      expect(AppLanguages.getLanguageByCode('xx').code, 'en');
    });
  });

  group('2. Translation Files Integrity & Coverage Tests', () {
    late Map<String, Map<String, dynamic>> translations;

    setUpAll(() {
      translations = {};
      final langs = ['en', 'ml', 'hi', 'ta', 'kn'];
      for (final lang in langs) {
        final file = File('assets/translations/$lang.json');
        expect(
          file.existsSync(),
          isTrue,
          reason: 'Missing translation file $lang.json',
        );
        final jsonStr = file.readAsStringSync();
        final Map<String, dynamic> data = jsonDecode(jsonStr);
        translations[lang] = data;
      }
    });

    test('all 5 supported translation files have identical key sets', () {
      final enKeys = translations['en']!.keys.toSet();
      expect(enKeys.isNotEmpty, isTrue);

      for (final entry in translations.entries) {
        if (entry.key == 'en') continue;
        final currentKeys = entry.value.keys.toSet();
        final missingInTarget = enKeys.difference(currentKeys);
        final extraInTarget = currentKeys.difference(enKeys);

        expect(
          missingInTarget,
          isEmpty,
          reason: '${entry.key}.json is missing keys: $missingInTarget',
        );
        expect(
          extraInTarget,
          isEmpty,
          reason: '${entry.key}.json has extra keys: $extraInTarget',
        );
      }
    });

    test('non-English files contain authentic native translations', () {
      final en = translations['en']!;
      final ml = translations['ml']!;
      final hi = translations['hi']!;
      final ta = translations['ta']!;
      final kn = translations['kn']!;

      // Home
      expect(en['nav_home'], 'Home');
      expect(ml['nav_home'], 'ഹോം');
      expect(hi['nav_home'], 'होम');
      expect(ta['nav_home'], 'முகப்பு');
      expect(kn['nav_home'], 'ಮುಖಪುಟ');

      // App Settings
      expect(en['app_settings'], 'App Settings');
      expect(ml['app_settings'], 'ആപ്പ് ക്രമീകരണങ്ങൾ');
      expect(hi['app_settings'], 'ऐप सेटिंग्स');
      expect(ta['app_settings'], 'ஆப் அமைப்புகள்');
      expect(kn['app_settings'], 'ಆಪ್ ಸೆಟ್ಟಿಂಗ್‌ಗಳು');

      // Language
      expect(en['language'], 'Language');
      expect(ml['language'], 'ഭാഷ');
      expect(hi['language'], 'भाषा');
      expect(ta['language'], 'மொழி');
      expect(kn['language'], 'ಭಾಷೆ');

      // Role selection
      expect(en['how_will_you_use_fixora'], 'How will you use Fixora?');
      expect(
        ml['how_will_you_use_fixora'],
        'നിങ്ങൾ ഫിക്സോറ എങ്ങനെ ഉപയോഗിക്കും?',
      );
      expect(
        hi['how_will_you_use_fixora'],
        'आप फिक्सोरा का उपयोग कैसे करेंगे?',
      );
      expect(
        ta['how_will_you_use_fixora'],
        'ஃபிக்சோராவை எவ்வாறு பயன்படுத்துவீர்கள்?',
      );
      expect(
        kn['how_will_you_use_fixora'],
        'ನೀವು ಫಿಕ್ಸೋರಾವನ್ನು ಹೇಗೆ ಬಳಸುತ್ತೀರಿ?',
      );

      // Help & Support
      expect(en['help_and_support'], 'Help & Support');
      expect(ml['help_and_support'], 'സഹായവും പിന്തുണയും');
      expect(hi['help_and_support'], 'सहायता और समर्थन');
      expect(ta['help_and_support'], 'உதவி & ஆதரவு');
      expect(kn['help_and_support'], 'ಸಹಾಯ ಮತ್ತು ಬೆಂಬಲ');
    });

    test('common buttons and actions are fully translated', () {
      final actions = ['save_changes', 'cancel', 'submit', 'delete', 'close'];
      for (final act in actions) {
        for (final entry in translations.entries) {
          final val = entry.value[act]?.toString();
          expect(val, isNotNull);
          expect(val!.trim().isNotEmpty, isTrue);
        }
      }
    });
  });

  group('3. LanguageSelectionScreen Widget Tests', () {
    Widget buildTestScreen() {
      return const MaterialApp(home: LanguageSelectionScreen());
    }

    testWidgets('renders curved arch header, title, and Save Changes button', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(buildTestScreen());
      await tester.pumpAndSettle();

      expect(find.text('Language'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_ios_new), findsOneWidget);
      expect(find.text('Save Changes'), findsOneWidget);
    });

    testWidgets(
      'renders exactly 5 selectable language cards with badges and native names',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(400, 1000));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(buildTestScreen());
        await tester.pumpAndSettle();

        // Badges
        expect(find.text('EN'), findsOneWidget);
        expect(find.text('ML'), findsOneWidget);
        expect(find.text('HI'), findsOneWidget);
        expect(find.text('TA'), findsOneWidget);
        expect(find.text('KN'), findsOneWidget);

        // Native Names
        expect(find.text('English'), findsOneWidget);
        expect(find.text('മലയാളം'), findsOneWidget);
        expect(find.text('हिन्दी'), findsOneWidget);
        expect(find.text('தமிழ்'), findsOneWidget);
        expect(find.text('ಕನ್ನಡ'), findsOneWidget);
      },
    );

    testWidgets(
      'selecting Malayalam and saving updates preference and shows banner',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(400, 1000));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(buildTestScreen());
        await tester.pumpAndSettle();

        // Tap Malayalam
        await tester.ensureVisible(find.text('മലയാളം'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('മലയാളം'));
        await tester.pumpAndSettle();

        // Tap Save Changes
        await tester.tap(find.text('Save Changes'));
        await tester.pumpAndSettle();

        expect(await SharedPreferencesHelper.getAppLanguage(), 'Malayalam');
        expect(find.text('Preference updated successfully!'), findsOneWidget);
        await tester.pump(const Duration(seconds: 5));
      },
    );

    testWidgets('selecting Hindi and saving updates preference', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(buildTestScreen());
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('हिन्दी'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('हिन्दी'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();

      expect(await SharedPreferencesHelper.getAppLanguage(), 'Hindi');
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('selecting Tamil and saving updates preference', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(buildTestScreen());
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('தமிழ்'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('தமிழ்'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();

      expect(await SharedPreferencesHelper.getAppLanguage(), 'Tamil');
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('selecting Kannada and saving updates preference', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(buildTestScreen());
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('ಕನ್ನಡ'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ಕನ್ನಡ'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();

      expect(await SharedPreferencesHelper.getAppLanguage(), 'Kannada');
      await tester.pump(const Duration(seconds: 5));
    });
  });

  group('4. Runtime Locale Switching & String Dynamic Resolution Tests', () {
    test(
      'switching between English and Malayalam changes .tr() output immediately',
      () {
        initTestLocalization('en');
        expect('app_settings'.tr(), 'App Settings');
        expect('nav_home'.tr(), 'Home');
        expect('common_faqs'.tr(), 'Common FAQs');
        expect('language'.tr(), 'Language');
        expect('how_will_you_use_fixora'.tr(), 'How will you use Fixora?');
        expect('service_requester'.tr(), 'Service Requester');

        initTestLocalization('ml');
        expect('app_settings'.tr(), 'ആപ്പ് ക്രമീകരണങ്ങൾ');
        expect('nav_home'.tr(), 'ഹോം');
        expect('common_faqs'.tr(), 'പൊതുവായ സംശയങ്ങൾ (FAQ)');
        expect('language'.tr(), 'ഭാഷ');
        expect(
          'how_will_you_use_fixora'.tr(),
          'നിങ്ങൾ ഫിക്സോറ എങ്ങനെ ഉപയോഗിക്കും?',
        );
        expect('service_requester'.tr(), 'സേവന അഭ്യർത്ഥകൻ');
      },
    );

    test('switching to Hindi changes .tr() output immediately', () {
      initTestLocalization('hi');
      expect('app_settings'.tr(), 'ऐप सेटिंग्स');
      expect('nav_home'.tr(), 'होम');
      expect('common_faqs'.tr(), 'सामान्य प्रश्न (FAQ)');
      expect('language'.tr(), 'भाषा');
      expect(
        'how_will_you_use_fixora'.tr(),
        'आप फिक्सोरा का उपयोग कैसे करेंगे?',
      );
      expect('service_requester'.tr(), 'सेवा अनुरोधकर्ता');
    });

    test('switching to Tamil changes .tr() output immediately', () {
      initTestLocalization('ta');
      expect('app_settings'.tr(), 'ஆப் அமைப்புகள்');
      expect('nav_home'.tr(), 'முகப்பு');
      expect('common_faqs'.tr(), 'பொதுவான கேள்விகள் (FAQ)');
      expect('language'.tr(), 'மொழி');
      expect(
        'how_will_you_use_fixora'.tr(),
        'ஃபிக்சோராவை எவ்வாறு பயன்படுத்துவீர்கள்?',
      );
      expect('service_requester'.tr(), 'சேவை கோருபவர்');
    });

    test('switching to Kannada changes .tr() output immediately', () {
      initTestLocalization('kn');
      expect('app_settings'.tr(), 'ಆಪ್ ಸೆಟ್ಟಿಂಗ್‌ಗಳು');
      expect('nav_home'.tr(), 'ಮುಖಪುಟ');
      expect('common_faqs'.tr(), 'ಸಾಮಾನ್ಯ ಪ್ರಶ್ನೆಗಳು (FAQ)');
      expect('language'.tr(), 'ಭಾಷೆ');
      expect(
        'how_will_you_use_fixora'.tr(),
        'ನೀವು ಫಿಕ್ಸೋರಾವನ್ನು ಹೇಗೆ ಬಳಸುತ್ತೀರಿ?',
      );
      expect('service_requester'.tr(), 'ಸೇವಾ ವಿನಂತಿದಾರ');
    });
  });

  group('5. Persistence & Account State Preservation Tests', () {
    test(
      'app language is preserved in SharedPreferences across logout',
      () async {
        await SharedPreferencesHelper.setAppLanguage('Malayalam');
        await SharedPreferencesHelper.saveToken('dummy_auth_token_xyz');
        expect(
          await SharedPreferencesHelper.getToken(),
          'dummy_auth_token_xyz',
        );

        // Logout cleans tokens and session, but preserves app language
        await SharedPreferencesHelper.removeToken();

        expect(await SharedPreferencesHelper.getToken(), isNull);
        expect(await SharedPreferencesHelper.getAppLanguage(), 'Malayalam');
      },
    );

    test(
      'app language persists across Domestic/Commercial role toggles',
      () async {
        await SharedPreferencesHelper.setAppLanguage('Hindi');

        await SharedPreferencesHelper.saveAccountType('home');
        expect(await SharedPreferencesHelper.isDomesticUser(), isTrue);
        expect(await SharedPreferencesHelper.getAppLanguage(), 'Hindi');

        await SharedPreferencesHelper.saveAccountType('commercial');
        expect(await SharedPreferencesHelper.isDomesticUser(), isFalse);
        expect(await SharedPreferencesHelper.getAppLanguage(), 'Hindi');
      },
    );
  });
}

void initTestLocalization(String code) {
  final file = File('assets/translations/$code.json');
  final map = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  final stringMap = map.map((k, v) => MapEntry(k, v.toString()));
  Localization.load(Locale(code), translations: Translations(stringMap));
}
