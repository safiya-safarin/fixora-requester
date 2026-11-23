import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:easy_localization/src/localization.dart';
import 'package:easy_localization/src/translations.dart';

import 'package:fixora_requester/shared/models/login_response.dart';
import 'package:fixora_requester/shared/providers/auth_provider.dart';
import 'package:fixora_requester/shared/providers/notification_provider.dart';
import 'package:fixora_requester/shared/repositories/auth_repository.dart';
import 'package:fixora_requester/shared/repositories/notification_repository.dart';
import 'package:fixora_requester/requester/screens/auth/login_screen.dart';
import 'package:fixora_requester/requester/screens/auth/signup_screen.dart';
import 'package:fixora_requester/requester/screens/auth/login_success_screen.dart';
import 'package:fixora_requester/shared/utils/shared_preferences_helper.dart';

class MockAuthRepository implements AuthRepository {
  LoginResponse? loginResponseToReturn;
  Exception? loginErrorToThrow;
  int loginCallCount = 0;
  dynamic lastLoginRequest;
  String? resolvedAccountTypeToReturn;
  int resolveAccountTypeCallCount = 0;

  @override
  Future<LoginResponse> login(
    dynamic request, {
    bool isProvider = false,
  }) async {
    loginCallCount++;
    lastLoginRequest = request;
    if (loginErrorToThrow != null) {
      throw loginErrorToThrow!;
    }
    return loginResponseToReturn ??
        LoginResponse(
          success: true,
          message: 'Login successful',
          token: 'mock-jwt-token-default',
          user: {'accountType': 'Home', 'email': 'test@example.com'},
          accountType: 'Home',
        );
  }

  @override
  Future<String?> resolveAccountType(String token) async {
    resolveAccountTypeCallCount++;
    return resolvedAccountTypeToReturn ?? 'Home';
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockNotificationRepository implements NotificationRepository {
  @override
  Future<void> registerFcmToken(String token) async {}

  @override
  Future<void> unregisterFcmToken() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget buildTestApp({
  Key? key,
  required Widget child,
  AuthProvider? authProvider,
}) {
  final notifRepo = MockNotificationRepository();
  final effectiveAuth =
      authProvider ?? AuthProvider(MockAuthRepository(), notifRepo);
  return MultiProvider(
    key: key,
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: effectiveAuth),
      ChangeNotifierProvider<NotificationProvider>(
        create: (_) => NotificationProvider(notifRepo),
      ),
    ],
    child: MaterialApp(
      key: key != null ? ValueKey('mat_${key.toString()}') : null,
      home: child,
    ),
  );
}

void initTestLocalization(String langCode) {
  try {
    final file = File('assets/translations/$langCode.json');
    if (file.existsSync()) {
      final map = json.decode(file.readAsStringSync()) as Map<String, dynamic>;
      final stringMap = map.map((k, v) => MapEntry(k, v.toString()));
      Localization.load(Locale(langCode), translations: Translations(stringMap));
    }
  } catch (_) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    initTestLocalization('en');
  });

  group('Fixora — Shared Requester Login Screen Tests', () {
    test('1. Domestic account login succeeds and stores Home account type and token', () async {
      final mockRepo = MockAuthRepository();
      mockRepo.loginResponseToReturn = LoginResponse(
        success: true,
        message: 'Login successful',
        token: 'domestic-jwt-token-111',
        user: {
          '_id': 'home-user-1',
          'fullName': 'Jamie Home',
          'email': 'jamie.home@example.com',
          'accountType': 'Home',
        },
        accountType: 'Home',
      );
      final mockNotifRepo = MockNotificationRepository();
      final authProvider = AuthProvider(mockRepo, mockNotifRepo);

      final success = await authProvider.login(
        'jamie.home@example.com',
        'Password123!',
        isProvider: false,
      );

      expect(success, isTrue);
      expect(authProvider.errorMessage, isNull);
      expect(await SharedPreferencesHelper.getToken(), 'domestic-jwt-token-111');
      expect(await SharedPreferencesHelper.getUserRole(), 'requester');
      expect(await SharedPreferencesHelper.getAccountType(), 'Home');
      expect(await SharedPreferencesHelper.isDomesticUser(), isTrue);
    });

    test('2. Commercial account login succeeds and stores Commercial account type and token', () async {
      final mockRepo = MockAuthRepository();
      mockRepo.loginResponseToReturn = LoginResponse(
        success: true,
        message: 'Login successful',
        token: 'commercial-jwt-token-222',
        user: {
          '_id': 'comm-user-1',
          'companyName': 'Acme Services Ltd',
          'email': 'acme@example.com',
          'accountType': 'Commercial',
        },
        accountType: 'Commercial',
      );
      final mockNotifRepo = MockNotificationRepository();
      final authProvider = AuthProvider(mockRepo, mockNotifRepo);

      final success = await authProvider.login(
        'acme@example.com',
        'Password123!',
        isProvider: false,
      );

      expect(success, isTrue);
      expect(authProvider.errorMessage, isNull);
      expect(await SharedPreferencesHelper.getToken(), 'commercial-jwt-token-222');
      expect(await SharedPreferencesHelper.getUserRole(), 'requester');
      expect(await SharedPreferencesHelper.getAccountType(), 'Commercial');
      expect(await SharedPreferencesHelper.isDomesticUser(), isFalse);
    });

    testWidgets('3. Shared LoginScreen renders header, fields, buttons, and sign up link', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final mockRepo = MockAuthRepository();
      final mockNotifRepo = MockNotificationRepository();
      final authProvider = AuthProvider(mockRepo, mockNotifRepo);

      await tester.pumpWidget(
        buildTestApp(
          child: const LoginScreen(isProvider: false),
          authProvider: authProvider,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('fixora'), findsOneWidget);
      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.text('Log in to continue to your account.'), findsOneWidget);
      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Forgot password?'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.text('Continue with Apple'), findsOneWidget);
      expect(find.text('Sign up'), findsOneWidget);
    });

    testWidgets('4. Shared LoginScreen displays validation errors for empty/invalid inputs', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final mockRepo = MockAuthRepository();
      final mockNotifRepo = MockNotificationRepository();
      final authProvider = AuthProvider(mockRepo, mockNotifRepo);

      await tester.pumpWidget(
        buildTestApp(
          child: const LoginScreen(isProvider: false),
          authProvider: authProvider,
        ),
      );
      await tester.pumpAndSettle();

      // Tap Continue with empty inputs
      final continueBtn = find.text('Continue');
      await tester.ensureVisible(continueBtn);
      await tester.tap(continueBtn);
      await tester.pumpAndSettle();

      // Email and password required
      expect(find.text('Email is required'), findsOneWidget);
      expect(find.text('Password is required'), findsOneWidget);
      expect(mockRepo.loginCallCount, 0);

      // Enter invalid email
      final emailField = find.widgetWithText(TextField, 'you@example.com');
      await tester.enterText(emailField, 'notanemail');
      await tester.tap(continueBtn);
      await tester.pumpAndSettle();

      expect(find.text('Please enter a valid email address'), findsOneWidget);
      expect(mockRepo.loginCallCount, 0);
    });

    testWidgets('5. Tapping Sign up in shared LoginScreen navigates directly to SignupScreen', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final mockRepo = MockAuthRepository();
      final mockNotifRepo = MockNotificationRepository();
      final authProvider = AuthProvider(mockRepo, mockNotifRepo);

      await tester.pumpWidget(
        buildTestApp(
          child: const LoginScreen(
            isProvider: false,
            onboardingId: 'test-session-123',
            isHome: true,
          ),
          authProvider: authProvider,
        ),
      );
      await tester.pumpAndSettle();

      final signUpLink = find.text('Sign up');
      await tester.ensureVisible(signUpLink);
      await tester.tap(signUpLink);
      await tester.pumpAndSettle();

      expect(find.byType(SignupScreen), findsOneWidget);
      final signupScreen = tester.widget<SignupScreen>(find.byType(SignupScreen));
      expect(signupScreen.onboardingId, 'test-session-123');
      expect(signupScreen.initialOccupation, 'Home');
    });

    testWidgets('6. Shared LoginScreen logs in Domestic user and navigates to LoginSuccessScreen(isDomestic: true)', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final mockRepo = MockAuthRepository();
      mockRepo.loginResponseToReturn = LoginResponse(
        success: true,
        message: 'Login successful',
        token: 'domestic-jwt-token-333',
        user: {
          '_id': 'home-user-3',
          'fullName': 'Alice Domestic',
          'email': 'alice.home@example.com',
          'accountType': 'Home',
        },
        accountType: 'Home',
      );
      final mockNotifRepo = MockNotificationRepository();
      final authProvider = AuthProvider(mockRepo, mockNotifRepo);

      await tester.pumpWidget(
        buildTestApp(
          child: const LoginScreen(isProvider: false),
          authProvider: authProvider,
        ),
      );
      await tester.pumpAndSettle();

      final emailField = find.widgetWithText(TextField, 'you@example.com');
      final passField = find.widgetWithText(TextField, 'Enter your password');

      await tester.enterText(emailField, 'alice.home@example.com');
      await tester.enterText(passField, 'Password123!');

      final continueBtn = find.text('Continue');
      await tester.ensureVisible(continueBtn);
      await tester.tap(continueBtn);
      await tester.pumpAndSettle();

      expect(mockRepo.loginCallCount, 1);
      expect(find.byType(LoginSuccessScreen), findsOneWidget);
      final loginSuccess = tester.widget<LoginSuccessScreen>(find.byType(LoginSuccessScreen));
      expect(loginSuccess.isDomestic, isTrue);
    });

    testWidgets('7. Shared LoginScreen logs in Commercial user and navigates to LoginSuccessScreen(isDomestic: false)', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final mockRepo = MockAuthRepository();
      mockRepo.loginResponseToReturn = LoginResponse(
        success: true,
        message: 'Login successful',
        token: 'commercial-jwt-token-444',
        user: {
          '_id': 'comm-user-4',
          'companyName': 'MegaCorp UK',
          'email': 'admin@megacorp.co.uk',
          'accountType': 'Commercial',
        },
        accountType: 'Commercial',
      );
      final mockNotifRepo = MockNotificationRepository();
      final authProvider = AuthProvider(mockRepo, mockNotifRepo);

      await tester.pumpWidget(
        buildTestApp(
          child: const LoginScreen(isProvider: false),
          authProvider: authProvider,
        ),
      );
      await tester.pumpAndSettle();

      final emailField = find.widgetWithText(TextField, 'you@example.com');
      final passField = find.widgetWithText(TextField, 'Enter your password');

      await tester.enterText(emailField, 'admin@megacorp.co.uk');
      await tester.enterText(passField, 'Password123!');

      final continueBtn = find.text('Continue');
      await tester.ensureVisible(continueBtn);
      await tester.tap(continueBtn);
      await tester.pumpAndSettle();

      expect(mockRepo.loginCallCount, 1);
      expect(find.byType(LoginSuccessScreen), findsOneWidget);
      final loginSuccess = tester.widget<LoginSuccessScreen>(find.byType(LoginSuccessScreen));
      expect(loginSuccess.isDomestic, isFalse);
    });
  });
}
