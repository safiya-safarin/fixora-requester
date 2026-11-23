import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:easy_localization/src/localization.dart';
import 'package:easy_localization/src/translations.dart';
import 'package:fixora_requester/requester/providers/profile_provider.dart';
import 'package:fixora_requester/shared/providers/auth_provider.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/settings/app_settings_screen.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/settings/change_password_screen.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/settings/notification_settings_screen.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/settings/language_selection_screen.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/settings/delete_account_screen.dart';
import 'package:fixora_requester/shared/utils/shared_preferences_helper.dart';
import 'package:shared_preferences/shared_preferences.dart';

void initTestLocalization(String langCode) {
  final file = File('assets/translations/$langCode.json');
  final map = json.decode(file.readAsStringSync()) as Map<String, dynamic>;
  Localization.load(Locale(langCode), translations: Translations(map));
}

class MockAuthProvider extends ChangeNotifier implements AuthProvider {
  bool loggedOut = false;

  @override
  bool get isLoading => false;

  @override
  String? get errorMessage => null;

  @override
  Future<void> logout() async {
    loggedOut = true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    EasyLocalization.logger.enableBuildModes = [];
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'is_domestic': false,
      'app_language': 'English (US)',
      'biometric_enabled': false,
    });
    initTestLocalization('en');
  });

  Widget buildTestableWidget({
    ProfileProvider? profileProvider,
    MockAuthProvider? authProvider,
  }) {
    final profProvider = profileProvider ?? ProfileProvider();
    profProvider.setDomestic(false);

    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ProfileProvider>.value(value: profProvider),
        ChangeNotifierProvider<AuthProvider>.value(
          value: authProvider ?? MockAuthProvider(),
        ),
      ],
      child: const MaterialApp(home: AppSettingsScreen()),
    );
  }

  group('App Settings Screen Widget Tests', () {
    testWidgets(
      'Header renders with teal curved arch, title, and back button',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(400, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(buildTestableWidget());
        await tester.pumpAndSettle();

        expect(find.text('App Settings'), findsOneWidget);
        expect(find.byIcon(Icons.arrow_back_ios_new), findsOneWidget);
      },
    );

    testWidgets(
      'GENERAL section renders Language and Notification Preferences',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(400, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(buildTestableWidget());
        await tester.pumpAndSettle();

        expect(find.text('GENERAL'), findsOneWidget);
        expect(find.text('Language'), findsOneWidget);
        expect(find.text('English'), findsOneWidget);
        expect(find.text('Notification Preferences'), findsOneWidget);
        expect(find.byIcon(Icons.language), findsOneWidget);
        expect(find.byIcon(Icons.notifications_none), findsOneWidget);
      },
    );

    testWidgets(
      'Tapping Language opens language selector and updates language',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(400, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(buildTestableWidget());
        await tester.pumpAndSettle();

        // Tap language tile
        await tester.tap(find.text('Language'));
        await tester.pumpAndSettle();

        // LanguageSelectionScreen appears
        expect(find.byType(LanguageSelectionScreen), findsOneWidget);
        expect(find.text('English'), findsOneWidget);
        expect(find.text('മലയാളം'), findsOneWidget);
        expect(find.text('Save Changes'), findsOneWidget);

        // Select 'Malayalam' and save
        await tester.tap(find.text('മലയാളം'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Save Changes'));
        await tester.pumpAndSettle();

        expect(await SharedPreferencesHelper.getAppLanguage(), 'Malayalam');
        await tester.pump(const Duration(seconds: 5));
      },
    );

    testWidgets(
      'Tapping Notification Preferences navigates to NotificationSettingsScreen',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(400, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(buildTestableWidget());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Notification Preferences'));
        await tester.pumpAndSettle();

        expect(find.byType(NotificationSettingsScreen), findsOneWidget);
      },
    );

    testWidgets(
      'SECURITY section renders Change Password and Biometric Login toggle',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(400, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(buildTestableWidget());
        await tester.pumpAndSettle();

        expect(find.text('SECURITY'), findsOneWidget);
        expect(find.text('Change Password'), findsOneWidget);
        expect(find.text('Biometric Login'), findsOneWidget);
        expect(find.byIcon(Icons.lock_outline), findsOneWidget);
        expect(find.byIcon(Icons.fingerprint), findsOneWidget);
        expect(find.byType(Switch), findsOneWidget);
      },
    );

    testWidgets('Tapping Change Password navigates to ChangePasswordScreen', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(400, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(buildTestableWidget());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Change Password'));
      await tester.pumpAndSettle();

      expect(find.byType(ChangePasswordScreen), findsOneWidget);
    });

    testWidgets('ABOUT section renders Privacy Policy and Terms & Conditions', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(400, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(buildTestableWidget());
      await tester.pumpAndSettle();

      expect(find.text('ABOUT'), findsOneWidget);
      expect(find.text('Privacy Policy'), findsOneWidget);
      expect(find.text('Terms & Conditions'), findsOneWidget);
      expect(find.byIcon(Icons.shield_outlined), findsOneWidget);
      expect(find.byIcon(Icons.description_outlined), findsOneWidget);
    });

    testWidgets(
      'App version section renders logo and version text centered horizontally',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(400, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(buildTestableWidget());
        await tester.pumpAndSettle();

        expect(find.textContaining('v2.4.1'), findsOneWidget);
        expect(find.text('© 2024 ABC Facilities Ltd.'), findsOneWidget);
        expect(find.byType(Image), findsOneWidget);

        // Verify horizontal centering on screen (width 400 -> center is dx 200)
        final logoCenter = tester.getCenter(find.byType(Image));
        expect(logoCenter.dx, closeTo(200.0, 1.0));

        final versionCenter = tester.getCenter(find.textContaining('v2.4.1'));
        expect(versionCenter.dx, closeTo(200.0, 1.0));

        final copyrightCenter = tester.getCenter(
          find.text('© 2024 ABC Facilities Ltd.'),
        );
        expect(copyrightCenter.dx, closeTo(200.0, 1.0));
      },
    );

    testWidgets('Delete Account button navigates to DeleteAccountScreen', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(400, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(buildTestableWidget());
      await tester.pumpAndSettle();

      final deleteButton = find.widgetWithText(
        OutlinedButton,
        'Delete Account',
      );
      expect(deleteButton, findsOneWidget);

      // Tap Delete Account navigates to DeleteAccountScreen
      await tester.tap(deleteButton);
      await tester.pumpAndSettle();

      expect(find.byType(DeleteAccountScreen), findsOneWidget);
      expect(find.text('Delete Your Account'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);

      // Tap Continue shows final confirmation
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.text('Final Confirmation'), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, 'Cancel'), findsOneWidget);

      // Tap Cancel closes dialog
      await tester.tap(find.widgetWithText(OutlinedButton, 'Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Final Confirmation'), findsNothing);
      expect(find.byType(DeleteAccountScreen), findsOneWidget);
    });
  });
}
