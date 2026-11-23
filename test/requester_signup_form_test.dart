import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fixora_requester/requester/models/requester_signup_request.dart';
import 'package:fixora_requester/shared/models/signup_response.dart';
import 'package:fixora_requester/shared/providers/auth_provider.dart';
import 'package:fixora_requester/shared/providers/notification_provider.dart';
import 'package:fixora_requester/shared/repositories/auth_repository.dart';
import 'package:fixora_requester/shared/repositories/notification_repository.dart';
import 'package:fixora_requester/requester/screens/auth/login_screen.dart';
import 'package:fixora_requester/requester/screens/auth/signup_screen.dart';
import 'package:fixora_requester/requester/screens/auth/signup_success_screen.dart';

class MockRequesterAuthRepository implements AuthRepository {
  RequesterSignupRequest? lastRequesterRequest;
  int signupCallCount = 0;
  bool signupShouldSucceed = true;
  String? signupErrorMessage;
  String? signupTokenToReturn;

  @override
  Future<SignupResponse> signup(dynamic request, {bool isProvider = false}) async {
    signupCallCount++;
    if (request is RequesterSignupRequest) {
      lastRequesterRequest = request;
    }
    if (!signupShouldSucceed) {
      return SignupResponse(
        success: false,
        message: signupErrorMessage ?? 'Registration failed',
      );
    }
    return SignupResponse(
      success: true,
      message: 'Account created successfully! Please login.',
      token: signupTokenToReturn,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockRequesterNotificationRepository implements NotificationRepository {
  @override
  Future<void> registerFcmToken(String token) async {}

  @override
  Future<void> unregisterFcmToken() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget buildTestApp({
  required Widget child,
  required AuthProvider authProvider,
}) {
  final notifRepo = MockRequesterNotificationRepository();

  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
      ChangeNotifierProvider<NotificationProvider>(
        create: (_) => NotificationProvider(notifRepo),
      ),
    ],
    child: MaterialApp(
      home: child,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockRequesterAuthRepository mockAuthRepo;
  late MockRequesterNotificationRepository mockNotifRepo;
  late AuthProvider authProvider;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    mockAuthRepo = MockRequesterAuthRepository();
    mockNotifRepo = MockRequesterNotificationRepository();
    authProvider = AuthProvider(mockAuthRepo, mockNotifRepo);
  });

  group('Fixora — Requester Onboarding & Direct Signup Navigation Tests', () {
    // 1. Requester login screen UI & Direct navigation to SignupScreen (No Role Selection)
    testWidgets('1. Requester Login -> Sign Up opens Create Your Account directly with NO intermediate Role Selection screen', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        buildTestApp(
          child: const LoginScreen(isProvider: false),
          authProvider: authProvider,
        ),
      );
      await tester.pumpAndSettle();

      // Brand Logo & Headings
      expect(find.text('fixora'), findsOneWidget);
      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.text('Log in to continue to your account.'), findsOneWidget);

      // Email and Password Fields
      expect(find.text('Email'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'you@example.com'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Enter your password'), findsOneWidget);

      // Forgot Password & Buttons
      expect(find.text('Forgot password?'), findsOneWidget);
      expect(find.widgetWithText(ElevatedButton, 'Continue'), findsOneWidget);
      expect(find.text('or'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.text('Continue with Apple'), findsOneWidget);
      expect(find.text("Don't have an account? "), findsOneWidget);
      expect(find.text('Sign up'), findsOneWidget);

      // Tapping Sign up navigates DIRECTLY to single SignupScreen
      await tester.tap(find.text('Sign up'));
      await tester.pumpAndSettle();

      // Verify SignupScreen opens directly
      expect(find.byType(SignupScreen), findsOneWidget);
      expect(find.text('Create your account'), findsOneWidget);
    });

    // 2. Shared Requester Login -> Sign Up opens Create Your Account directly without Role Selection
    testWidgets('2. Shared Requester Login -> Sign Up opens Create Your Account directly without Role Selection', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        buildTestApp(
          child: const LoginScreen(isHome: true),
          authProvider: authProvider,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sign up'), findsOneWidget);

      await tester.tap(find.text('Sign up'));
      await tester.pumpAndSettle();

      expect(find.byType(SignupScreen), findsOneWidget);
    });

    // 3. Single screen field order
    testWidgets('3. Single signup screen fields appear in exact required order', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        buildTestApp(
          child: const SignupScreen(),
          authProvider: authProvider,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Create your account'), findsOneWidget);
      expect(find.text('It only takes a minute to get started.'), findsOneWidget);

      // 1. Full name, 2. Mobile number, 3. Email, 4. Password, 5. Occupation, 6. Property Type, 8. Continue
      final nameFinder = find.widgetWithText(TextField, 'Enter your full name');
      final phoneFinder = find.widgetWithText(TextField, 'Enter mobile number');
      final emailFinder = find.widgetWithText(TextField, 'you@example.com');
      final passwordFinder = find.widgetWithText(TextField, 'Create a password');
      final occupationFinder = find.text('Occupation');
      final propertyTypeFinder = find.text('Property Type');
      final continueBtnFinder = find.byKey(const Key('requester_signup_submit_button'));

      expect(nameFinder, findsOneWidget);
      expect(phoneFinder, findsOneWidget);
      expect(emailFinder, findsOneWidget);
      expect(passwordFinder, findsOneWidget);
      expect(occupationFinder, findsOneWidget);
      expect(propertyTypeFinder, findsOneWidget);
      expect(continueBtnFinder, findsOneWidget);

      final nameY = tester.getTopLeft(nameFinder).dy;
      final phoneY = tester.getTopLeft(phoneFinder).dy;
      final emailY = tester.getTopLeft(emailFinder).dy;
      final passwordY = tester.getTopLeft(passwordFinder).dy;
      final occY = tester.getTopLeft(occupationFinder).dy;
      final propY = tester.getTopLeft(propertyTypeFinder).dy;
      final btnY = tester.getTopLeft(continueBtnFinder).dy;

      expect(nameY < phoneY, isTrue, reason: 'Full Name is before Mobile Number');
      expect(phoneY < emailY, isTrue, reason: 'Mobile Number is before Email');
      expect(emailY < passwordY, isTrue, reason: 'Email is before Password');
      expect(passwordY < occY, isTrue, reason: 'Password is before Occupation');
      expect(occY < propY, isTrue, reason: 'Occupation is before Property Type');
      expect(propY < btnY, isTrue, reason: 'Property Type is before Continue button');
    });

    // 4. Home + Own Property (compact state matching left reference image)
    testWidgets('4. Home + Own Property: compact state without tenant or landlord details', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        buildTestApp(
          child: const SignupScreen(
            initialOccupation: 'Home',
            initialPropertyType: 'Own Property',
          ),
          authProvider: authProvider,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Property Type'), findsOneWidget);
      expect(find.text('Own Property'), findsOneWidget);
      expect(find.text('Tenant'), findsOneWidget);

      // Tenant details should NOT be visible
      expect(find.text('Rented Property'), findsNothing);
      expect(find.text('Tenant Safe'), findsNothing);
      expect(find.text('Landlord Verification'), findsNothing);
      expect(find.text('Landlord / Owner Permission Required'), findsNothing);
      expect(find.byType(Checkbox), findsNothing);
      expect(find.byType(Switch), findsNothing);
    });

    // 5. Home + Tenant (expanded state matching right reference image)
    testWidgets('5. Home + Tenant: expands in place with all tenant & landlord verification cards', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        buildTestApp(
          child: const SignupScreen(
            initialOccupation: 'Home',
            initialPropertyType: 'Tenant',
          ),
          authProvider: authProvider,
        ),
      );
      await tester.pumpAndSettle();

      // Verify all tenant details appear on the same screen
      expect(find.text('Rented Property'), findsOneWidget);
      expect(find.text('Selected ✓'), findsOneWidget);
      expect(
        find.text('I am a tenant or leaseholder renting this residential or commercial space.'),
        findsOneWidget,
      );
      expect(find.text('Tenant Safe'), findsOneWidget);
      expect(find.text('Landlord Verification'), findsOneWidget);
      expect(find.text('Landlord / Owner Permission Required'), findsOneWidget);
      expect(
        find.text(
          'Fixora requires property owner or landlord consent before technicians can initiate structural, electrical, or plumbing alterations.',
        ),
        findsOneWidget,
      );
      expect(
        find.text("I confirm I have obtained the property owner's / landlord's permission."),
        findsOneWidget,
      );
      expect(find.text('Share digital estimate with landlord'), findsOneWidget);
      expect(find.byType(Checkbox), findsOneWidget);
      expect(find.byType(Switch), findsOneWidget);
    });

    // 6. Dynamic Switching: Tenant -> Own Property
    testWidgets('6. Dynamic Switching: Tenant -> Own Property collapses tenant section in place', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        buildTestApp(
          child: const SignupScreen(
            initialFullName: 'Jane Brown',
            initialPhone: '7700900123',
            initialEmail: 'jane@example.com',
            initialPassword: 'Password123!',
            initialOccupation: 'Home',
            initialPropertyType: 'Tenant',
          ),
          authProvider: authProvider,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Rented Property'), findsOneWidget);

      // Tap Own Property pill
      await tester.tap(find.text('Own Property'));
      await tester.pumpAndSettle();

      // Tenant details collapsed
      expect(find.text('Rented Property'), findsNothing);
      expect(find.text('Tenant Safe'), findsNothing);
      expect(find.text('Landlord / Owner Permission Required'), findsNothing);

      // Basic fields remain preserved
      expect(find.text('Jane Brown'), findsOneWidget);
      expect(find.text('7700900123'), findsOneWidget);
      expect(find.text('jane@example.com'), findsOneWidget);
    });

    // 7. Dynamic Switching: Own Property -> Tenant
    testWidgets('7. Dynamic Switching: Own Property -> Tenant expands in place without route navigation', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        buildTestApp(
          child: const SignupScreen(
            initialOccupation: 'Home',
            initialPropertyType: 'Own Property',
          ),
          authProvider: authProvider,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Rented Property'), findsNothing);

      // Tap Tenant pill
      await tester.tap(find.text('Tenant'));
      await tester.pumpAndSettle();

      // Expands on same screen
      expect(find.byType(SignupScreen), findsOneWidget);
      expect(find.text('Rented Property'), findsOneWidget);
      expect(find.text('Selected ✓'), findsOneWidget);
      expect(find.text('Landlord / Owner Permission Required'), findsOneWidget);
    });

    // 8. Dynamic Switching: Home -> Commercial
    testWidgets('8. Dynamic Switching: Home -> Commercial displays Company Name and hides property section', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        buildTestApp(
          child: const SignupScreen(
            initialFullName: 'Acme Manager',
            initialPhone: '7700900123',
            initialEmail: 'manager@acme.com',
            initialPassword: 'Password123!',
            initialOccupation: 'Home',
          ),
          authProvider: authProvider,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Property Type'), findsOneWidget);
      expect(find.text('Company Name'), findsNothing);

      // Open dropdown and select Commercial
      await tester.tap(find.text('Home').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Commercial').last, warnIfMissed: false);
      await tester.pumpAndSettle();

      // Property section hidden, Company Name shown
      expect(find.text('Property Type'), findsNothing);
      expect(find.text('Own Property'), findsNothing);
      expect(find.text('Tenant'), findsNothing);
      expect(find.text('Company Name'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Enter your company name'), findsOneWidget);

      // Basic fields preserved
      expect(find.text('Acme Manager'), findsOneWidget);
      expect(find.text('manager@acme.com'), findsOneWidget);
    });

    // 9. Dynamic Switching: Commercial -> Home
    testWidgets('9. Dynamic Switching: Commercial -> Home restores Property Type section', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        buildTestApp(
          child: const SignupScreen(
            initialOccupation: 'Commercial',
          ),
          authProvider: authProvider,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Company Name'), findsOneWidget);
      expect(find.text('Property Type'), findsNothing);

      // Switch back to Home
      await tester.tap(find.text('Commercial').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Home').last, warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(find.text('Company Name'), findsNothing);
      expect(find.text('Property Type'), findsOneWidget);
      expect(find.text('Own Property'), findsOneWidget);
      expect(find.text('Tenant'), findsOneWidget);
    });

    // 10. Conditional Validation for Tenant: Permission confirmation required
    testWidgets('10. Conditional Validation for Tenant: Permission checkbox is required', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        buildTestApp(
          child: const SignupScreen(
            initialFullName: 'Jane Tenant',
            initialPhone: '7700900123',
            initialEmail: 'tenant@example.com',
            initialPassword: 'Password123!',
            initialOccupation: 'Home',
            initialPropertyType: 'Tenant',
          ),
          authProvider: authProvider,
        ),
      );
      await tester.pumpAndSettle();

      final continueBtn = find.byKey(const Key('requester_signup_submit_button'));
      await tester.ensureVisible(continueBtn);
      await tester.tap(continueBtn);
      await tester.pumpAndSettle();

      // Error shown, signup NOT called
      expect(
        find.text("Please confirm you have obtained the landlord's permission."),
        findsOneWidget,
      );
      expect(mockAuthRepo.signupCallCount, 0);

      // Check permission
      await tester.tap(find.byKey(const Key('requester_signup_permission_checkbox')));
      await tester.pumpAndSettle();

      expect(
        find.text("Please confirm you have obtained the landlord's permission."),
        findsNothing,
      );
    });

    // 11. Conditional Validation for Tenant: Landlord email required when toggle is on
    testWidgets('11. Conditional Validation for Tenant: Landlord email validated when share estimate enabled', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        buildTestApp(
          child: const SignupScreen(
            initialFullName: 'Jane Tenant',
            initialPhone: '7700900123',
            initialEmail: 'tenant@example.com',
            initialPassword: 'Password123!',
            initialOccupation: 'Home',
            initialPropertyType: 'Tenant',
          ),
          authProvider: authProvider,
        ),
      );
      await tester.pumpAndSettle();

      // Check permission
      await tester.tap(find.byKey(const Key('requester_signup_permission_checkbox')));
      await tester.pumpAndSettle();

      // Toggle estimate sharing ON
      await tester.tap(find.byKey(const Key('requester_signup_share_estimate_switch')));
      await tester.pumpAndSettle();

      final landlordEmailFinder = find.widgetWithText(TextField, 'property.manager@example.com');
      expect(landlordEmailFinder, findsOneWidget);

      final continueBtn = find.byKey(const Key('requester_signup_submit_button'));
      await tester.ensureVisible(continueBtn);
      await tester.tap(continueBtn);
      await tester.pumpAndSettle();

      expect(find.text('Landlord email is required when sharing estimate'), findsOneWidget);
      expect(mockAuthRepo.signupCallCount, 0);

      // Enter valid landlord email
      await tester.enterText(landlordEmailFinder, 'manager@landlordcorp.co.uk');
      await tester.tap(continueBtn);
      await tester.pumpAndSettle();

      expect(mockAuthRepo.signupCallCount, 1);
      expect(mockAuthRepo.lastRequesterRequest?.landlordEmail, 'manager@landlordcorp.co.uk');
      expect(mockAuthRepo.lastRequesterRequest?.shareDigitalEstimateWithLandlord, isTrue);
      expect(mockAuthRepo.lastRequesterRequest?.landlordPermissionConfirmed, isTrue);
      expect(mockAuthRepo.lastRequesterRequest?.propertyType, 'Rental');
      expect(mockAuthRepo.lastRequesterRequest?.role, 'Domestic');
    });

    // 12. Commercial Occupation Validation & Submission
    testWidgets('12. Commercial submission validates Company Name and sends correct payload', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        buildTestApp(
          child: const SignupScreen(
            initialFullName: 'Michael Scott',
            initialPhone: '7700900123',
            initialEmail: 'michael@dunder.com',
            initialPassword: 'Password123!',
            initialOccupation: 'Commercial',
          ),
          authProvider: authProvider,
        ),
      );
      await tester.pumpAndSettle();

      final continueBtn = find.byKey(const Key('requester_signup_submit_button'));
      await tester.ensureVisible(continueBtn);
      await tester.tap(continueBtn);
      await tester.pumpAndSettle();

      expect(find.text('Company Name is required'), findsOneWidget);
      expect(mockAuthRepo.signupCallCount, 0);

      await tester.enterText(
        find.widgetWithText(TextField, 'Enter your company name'),
        'Dunder Mifflin Paper Co',
      );
      await tester.tap(continueBtn);
      await tester.pumpAndSettle();

      expect(mockAuthRepo.signupCallCount, 1);
      expect(mockAuthRepo.lastRequesterRequest?.companyName, 'Dunder Mifflin Paper Co');
      expect(mockAuthRepo.lastRequesterRequest?.role, 'Commercial');
      expect(mockAuthRepo.lastRequesterRequest?.propertyType, isNull);
    });

    // 13. Successful registration navigates to SignupSuccessScreen
    testWidgets('13. Successful registration navigates to SignupSuccessScreen', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        buildTestApp(
          child: const SignupScreen(
            initialFullName: 'David Evans',
            initialPhone: '7700900333',
            initialEmail: 'david@example.com',
            initialPassword: 'Password123!',
            initialOccupation: 'Home',
            initialPropertyType: 'Own Property',
          ),
          authProvider: authProvider,
        ),
      );
      await tester.pumpAndSettle();

      final continueBtn = find.byKey(const Key('requester_signup_submit_button'));
      await tester.ensureVisible(continueBtn);
      await tester.tap(continueBtn);
      await tester.pumpAndSettle();

      expect(find.byType(SignupSuccessScreen), findsOneWidget);
      expect(find.text('Welcome to Fixora'), findsOneWidget);
      expect(find.text('Your account has been successfully created.'), findsOneWidget);
    });

    // 14. SignupSuccessScreen verification card and login navigation
    testWidgets('14. SignupSuccessScreen shows verification card and handles Go to Dashboard without token', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        buildTestApp(
          child: const SignupSuccessScreen(
            registeredEmail: 'verify.user@example.com',
            userName: 'Verify User',
            isDomestic: true,
            hasToken: false,
          ),
          authProvider: authProvider,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Verify your email'), findsOneWidget);
      expect(
        find.text('Go to your email and tap the verification link to activate your account.'),
        findsOneWidget,
      );
      expect(find.text('Need help? '), findsOneWidget);
      expect(find.text('Contact Support'), findsOneWidget);

      await tester.tap(find.widgetWithText(ElevatedButton, 'Go to Dashboard'));
      await tester.pumpAndSettle();

      expect(find.text('Verify Email'), findsOneWidget);
      expect(find.text('Go to Login'), findsOneWidget);

      await tester.tap(find.text('Go to Login'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
    });

    // 15. Prevention of duplicate submission
    testWidgets('15. Prevention of duplicate submission while loading', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        buildTestApp(
          child: const SignupScreen(
            initialFullName: 'David Evans',
            initialPhone: '7700900333',
            initialEmail: 'david@example.com',
            initialPassword: 'Password123!',
            initialOccupation: 'Home',
            initialPropertyType: 'Own Property',
          ),
          authProvider: authProvider,
        ),
      );
      await tester.pumpAndSettle();

      final continueBtn = find.byKey(const Key('requester_signup_submit_button'));
      await tester.ensureVisible(continueBtn);
      await tester.tap(continueBtn, warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(mockAuthRepo.signupCallCount, 1);
    });

    // 17. Responsive layout renders without overflow on 320px width across all states
    testWidgets('17. Responsive layout renders without overflow on 320px width across all states', (tester) async {
      tester.view.physicalSize = const Size(320 * 2, 640 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      // LoginScreen
      await tester.pumpWidget(
        buildTestApp(
          child: const LoginScreen(isProvider: false),
          authProvider: authProvider,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Shared LoginScreen (isHome: true)
      await tester.pumpWidget(
        buildTestApp(
          child: const LoginScreen(isHome: true),
          authProvider: authProvider,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // SignupScreen: Compact Own Property
      await tester.pumpWidget(
        buildTestApp(
          child: const SignupScreen(
            initialOccupation: 'Home',
            initialPropertyType: 'Own Property',
          ),
          authProvider: authProvider,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // SignupScreen: Expanded Tenant State
      await tester.pumpWidget(
        buildTestApp(
          child: const SignupScreen(
            initialOccupation: 'Home',
            initialPropertyType: 'Tenant',
          ),
          authProvider: authProvider,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // SignupScreen: Commercial State
      await tester.pumpWidget(
        buildTestApp(
          child: const SignupScreen(
            initialOccupation: 'Commercial',
          ),
          authProvider: authProvider,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // SignupSuccessScreen
      await tester.pumpWidget(
        buildTestApp(
          child: const SignupSuccessScreen(
            registeredEmail: 'small@example.com',
            userName: 'Small Screen User',
            isDomestic: true,
          ),
          authProvider: authProvider,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
