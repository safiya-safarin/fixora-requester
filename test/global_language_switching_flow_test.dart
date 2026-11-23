import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:easy_localization/src/localization.dart';
import 'package:easy_localization/src/translations.dart';
import 'package:fixora_requester/requester/screens/auth/login_screen.dart';
import 'package:fixora_requester/shared/providers/auth_provider.dart';
import 'package:fixora_requester/shared/repositories/auth_repository.dart';
import 'package:fixora_requester/shared/repositories/notification_repository.dart';

class MockAuthRepository implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockNotificationRepository implements NotificationRepository {
  @override
  Future<void> registerFcmToken(String token) async {}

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
      'app_language': 'English',
      'is_domestic': false,
    });
    setAppLocale('en');
  });

  group('Global Language Switching Flow Tests', () {
    testWidgets('LoginScreen validation errors update with language change', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(500, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final authRepo = MockAuthRepository();
      final notifRepo = MockNotificationRepository();

      // English
      setAppLocale('en');
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(
              create: (_) => AuthProvider(authRepo, notifRepo),
            ),
          ],
          child: const MaterialApp(home: LoginScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.text('Email is required'), findsOneWidget);

      // Malayalam
      setAppLocale('ml');
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(
              create: (_) => AuthProvider(authRepo, notifRepo),
            ),
          ],
          child: const MaterialApp(home: LoginScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.text('ഇമെയിൽ ആവശ്യമാണ്'), findsOneWidget);
    });
  });
}

void setAppLocale(String code) {
  final file = File('assets/translations/$code.json');
  final map = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  final stringMap = map.map((k, v) => MapEntry(k, v.toString()));
  Localization.load(Locale(code), translations: Translations(stringMap));
}
