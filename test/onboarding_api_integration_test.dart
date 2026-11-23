import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:easy_localization/src/localization.dart';
import 'package:easy_localization/src/translations.dart';
import 'package:fixora_requester/shared/api/api_exception.dart';
import 'package:fixora_requester/requester/models/onboarding_models.dart';
import 'package:fixora_requester/shared/providers/auth_provider.dart';
import 'package:fixora_requester/shared/providers/notification_provider.dart';
import 'package:fixora_requester/requester/providers/profile_provider.dart';
import 'package:fixora_requester/requester/providers/site_visit_provider.dart';
import 'package:fixora_requester/requester/providers/rfq_list_provider.dart';
import 'package:fixora_requester/requester/providers/domestic_property_provider.dart';
import 'package:fixora_requester/requester/screens/auth/login_screen.dart';
import 'package:fixora_requester/requester/screens/auth/property_ownership_screen.dart';
import 'package:fixora_requester/requester/screens/auth/signup_screen.dart';
import 'package:fixora_requester/requester/services/onboarding_service.dart';
import 'package:fixora_requester/requester/models/requester_signup_request.dart';
import 'package:fixora_requester/shared/models/signup_response.dart';
import 'package:fixora_requester/requester/models/home_signup_request.dart';
import 'package:fixora_requester/requester/models/home_signup_response.dart';
import 'package:fixora_requester/shared/repositories/auth_repository.dart';
import 'package:fixora_requester/shared/repositories/notification_repository.dart';
import 'package:fixora_requester/shared/api/api_client.dart';
import 'package:fixora_requester/shared/utils/shared_preferences_helper.dart';

class MockAuthProvider extends ChangeNotifier implements AuthProvider {
  @override
  bool get isLoading => false;

  @override
  String? get errorMessage => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeAuthRepository implements AuthRepository {
  final void Function(dynamic request)? onSignup;
  final void Function(dynamic request)? onHomeSignup;

  FakeAuthRepository({this.onSignup, this.onHomeSignup});

  @override
  Future<SignupResponse> signup(dynamic request, {bool isProvider = false}) async {
    onSignup?.call(request);
    return SignupResponse(
      success: true,
      message: 'Signup successful',
      token: 'mock-token',
      requesterPropertyType: 'domestic',
      company: {'requesterPropertyType': 'domestic'},
    );
  }

  @override
  Future<HomeSignupResponse> homeSignup(dynamic request) async {
    onHomeSignup?.call(request);
    return HomeSignupResponse(
      success: true,
      message: 'Home account registration successful.',
      token: 'mock-home-token',
      account: {
        '_id': 'mock-home-acc-id',
        'accountType': 'Home',
        'fullName': request is HomeSignupRequest ? request.fullName : 'Test User',
        'email': request is HomeSignupRequest ? request.email : 'test@example.com',
      },
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeOnboardingService extends OnboardingService {
  AccountSelectionRequest? lastAccountRequest;
  PropertyOwnershipRequest? lastPropertyRequest;
  String? lastOnboardingId;
  int selectAccountCallCount = 0;
  int updatePropertyCallCount = 0;

  bool shouldFailAccountSelection = false;
  String? accountSelectionErrorMessage;
  bool shouldFailPropertyOwnership = false;
  String? propertyOwnershipErrorMessage;

  String returnedOnboardingId = 'mock-onboarding-uuid-1234';

  @override
  Future<OnboardingResponse> selectAccount(
      AccountSelectionRequest request) async {
    selectAccountCallCount++;
    lastAccountRequest = request;
    if (shouldFailAccountSelection) {
      throw ApiException(
        accountSelectionErrorMessage ?? 'Server error during account selection',
        500,
      );
    }
    return OnboardingResponse(
      success: true,
      message: 'Account selection saved.',
      onboardingId: returnedOnboardingId,
      accountType: request.accountType,
      requesterPropertyType: request.requesterPropertyType,
    );
  }

  @override
  Future<OnboardingResponse> updatePropertyOwnership(
    String onboardingId,
    PropertyOwnershipRequest request,
  ) async {
    updatePropertyCallCount++;
    lastOnboardingId = onboardingId;
    lastPropertyRequest = request;
    if (onboardingId.trim().isEmpty) {
      throw ApiException('Missing onboarding ID.', 400);
    }
    if (shouldFailPropertyOwnership) {
      throw ApiException(
        propertyOwnershipErrorMessage ??
            'Server error during property ownership',
        500,
      );
    }
    return OnboardingResponse(
      success: true,
      message: 'Property ownership saved.',
      onboardingId: onboardingId,
      ownershipType: request.ownershipType,
      rentalPermissionConfirmed: request.rentalPermissionConfirmed,
      shareDigitalEstimateWithLandlord: request.shareDigitalEstimateWithLandlord,
    );
  }
}

Widget buildTestApp({
  required Widget child,
  AuthProvider? authProvider,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(
        value: authProvider ?? MockAuthProvider(),
      ),
    ],
    child: MaterialApp(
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
      Localization.load(
        Locale(langCode),
        translations: Translations(stringMap),
      );
    }
  } catch (_) {}
}

final _transparentImage = <int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, 0x49,
  0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, 0x08, 0x06,
  0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44,
  0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00, 0x05, 0x00, 0x01, 0x0D,
  0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42,
  0x60, 0x82,
];

class _FakeHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _FakeHttpClient();
}

class _FakeHttpClient implements HttpClient {
  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _FakeHttpClientRequest();
  @override
  dynamic noSuchMethod(Invocation invocation) => _FakeHttpClientRequest();
}

class _FakeHttpClientRequest implements HttpClientRequest {
  @override
  Future<HttpClientResponse> close() async => _FakeHttpClientResponse();
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeHttpClientResponse implements HttpClientResponse {
  @override
  int get statusCode => 200;
  @override
  int get contentLength => _transparentImage.length;
  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;
  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.fromIterable([_transparentImage]).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    HttpOverrides.global = _FakeHttpOverrides();
  });

  setUp(() async {
    initTestLocalization('en');
    SharedPreferences.setMockInitialValues({});
  });

  group('Onboarding Payload and Model Unit Tests', () {
    test('1. Domestic selection model generates exact Domestic payload with canonical Domestic', () {
      final request = AccountSelectionRequest.requesterDomestic();
      expect(request.toJson(), {
        'accountType': 'serviceRequester',
        'requesterPropertyType': 'Domestic',
      });
    });

    test('2. Commercial selection model generates exact Commercial payload with canonical Commercial', () {
      final request = AccountSelectionRequest.requesterCommercial();
      expect(request.toJson(), {
        'accountType': 'serviceRequester',
        'requesterPropertyType': 'Commercial',
      });
    });

    test('3. Provider selection model generates exact Service Provider payload', () {
      final request = AccountSelectionRequest.serviceProvider();
      expect(request.toJson(), {
        'accountType': 'serviceProvider',
      });
    });

    test('4. OnboardingResponse parses onboardingId accurately from backend data', () {
      final backendResponse = {
        'success': true,
        'message': 'Account selection saved.',
        'data': {
          'onboardingId': 'test-uuid-456',
          'accountType': 'serviceRequester',
          'requesterPropertyType': 'Domestic',
        }
      };
      final parsed = OnboardingResponse.fromJson(backendResponse);
      expect(parsed.success, isTrue);
      expect(parsed.onboardingId, 'test-uuid-456');
      expect(parsed.accountType, 'serviceRequester');
      expect(parsed.requesterPropertyType, 'Domestic');
    });

    test('6. Own Property model generates exact Own payload', () {
      final request = PropertyOwnershipRequest.own();
      expect(request.toJson(), {
        'ownershipType': 'own',
      });
    });

    test('8. Rental Property model generates exact Rental payload', () {
      final requestWithShare = PropertyOwnershipRequest.rental(
        permissionConfirmed: true,
        shareDigitalEstimateWithLandlord: true,
      );
      expect(requestWithShare.toJson(), {
        'ownershipType': 'rental',
        'rentalPermissionConfirmed': true,
        'shareDigitalEstimateWithLandlord': true,
      });

      final requestWithoutShare = PropertyOwnershipRequest.rental(
        permissionConfirmed: true,
        shareDigitalEstimateWithLandlord: false,
      );
      expect(requestWithoutShare.toJson(), {
        'ownershipType': 'rental',
        'rentalPermissionConfirmed': true,
        'shareDigitalEstimateWithLandlord': false,
      });
    });
  });


  group('Property Ownership Screen Integration Tests', () {
    testWidgets(
      '6. Own Property sends exact Own payload to correct onboarding endpoint and navigates to LoginScreen',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeService = FakeOnboardingService();
        const onboardingId = 'test-session-own-111';

        await tester.pumpWidget(
          buildTestApp(
            child: PropertyOwnershipScreen(
              onboardingId: onboardingId,
              onboardingService: fakeService,
            ),
          ),
        );

        // Tap Own Property card
        await tester.tap(find.text('Own Property'));
        await tester.pumpAndSettle();

        // Tap Continue
        final continueBtn = find.text('Continue');
        await tester.ensureVisible(continueBtn);
        await tester.tap(continueBtn);
        await tester.pumpAndSettle();

        // 6. Verify exact payload and endpoint
        expect(fakeService.updatePropertyCallCount, 1);
        expect(fakeService.lastOnboardingId, onboardingId);
        expect(fakeService.lastPropertyRequest?.toJson(), {
          'ownershipType': 'own',
        });

        // Navigates to shared LoginScreen
        expect(find.byType(LoginScreen), findsOneWidget);
        final loginWidget = tester.widget<LoginScreen>(find.byType(LoginScreen));
        expect(loginWidget.onboardingId, onboardingId);
      },
    );

    testWidgets(
      '7. Rental Property requires permission confirmation',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeService = FakeOnboardingService();

        await tester.pumpWidget(
          buildTestApp(
            child: PropertyOwnershipScreen(
              onboardingId: 'test-session-222',
              onboardingService: fakeService,
            ),
          ),
        );

        // Select Rental Property
        await tester.tap(find.text('Rental Property'));
        await tester.pumpAndSettle();

        // Tap Continue without checking confirmation
        final continueBtn = find.text('Continue');
        await tester.ensureVisible(continueBtn);
        await tester.tap(continueBtn);
        await tester.pumpAndSettle();

        // 7. Verify permission error and no API call
        expect(
          find.text('Please confirm landlord/owner permission to continue.'),
          findsOneWidget,
        );
        expect(fakeService.updatePropertyCallCount, 0);
        expect(find.byType(LoginScreen), findsNothing);
      },
    );

    testWidgets(
      '8. Rental Property sends correct permission and sharing-toggle values',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeService = FakeOnboardingService();
        const onboardingId = 'test-session-rental-333';

        await tester.pumpWidget(
          buildTestApp(
            child: PropertyOwnershipScreen(
              onboardingId: onboardingId,
              onboardingService: fakeService,
            ),
          ),
        );

        // Select Rental Property
        await tester.tap(find.text('Rental Property'));
        await tester.pumpAndSettle();

        // Tap checkbox text row
        final checkboxFinder = find.text(
          "I confirm I have obtained the property owner / landlord's permission to carry out these repairs and diagnostics.",
        );
        await tester.ensureVisible(checkboxFinder);
        await tester.tap(checkboxFinder);
        await tester.pumpAndSettle();

        // Toggle share digital estimate ON
        final switchFinder = find.byType(Switch);
        await tester.ensureVisible(switchFinder);
        await tester.tap(switchFinder);
        await tester.pumpAndSettle();

        // Enter landlord email
        final emailFinder = find.byType(TextField);
        expect(emailFinder, findsOneWidget);
        await tester.ensureVisible(emailFinder);
        await tester.enterText(emailFinder, 'landlord@fixora.com');
        await tester.pumpAndSettle();

        // Tap Continue
        final continueButtonFinder = find.text('Continue');
        await tester.ensureVisible(continueButtonFinder);
        await tester.tap(continueButtonFinder);
        await tester.pumpAndSettle();

        // 8. Verify payload sent
        expect(fakeService.updatePropertyCallCount, 1);
        expect(fakeService.lastOnboardingId, onboardingId);
        expect(fakeService.lastPropertyRequest?.toJson(), {
          'ownershipType': 'rental',
          'rentalPermissionConfirmed': true,
          'shareDigitalEstimateWithLandlord': true,
        });

        // Verify landlord email preserved in local state
        final savedLandlordEmail = await SharedPreferencesHelper.getLandlordEmail();
        expect(savedLandlordEmail, 'landlord@fixora.com');

        // Navigated to login
        expect(find.byType(LoginScreen), findsOneWidget);
      },
    );

    testWidgets(
      '9. Property Ownership API failure prevents navigation and allows retry',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeService = FakeOnboardingService();
        fakeService.shouldFailPropertyOwnership = true;
        fakeService.propertyOwnershipErrorMessage =
            'Server failed to update ownership';

        await tester.pumpWidget(
          buildTestApp(
            child: PropertyOwnershipScreen(
              onboardingId: 'test-session-444',
              onboardingService: fakeService,
            ),
          ),
        );

        // Select Own Property
        await tester.tap(find.text('Own Property'));
        await tester.pumpAndSettle();

        // Continue
        final continueBtn = find.text('Continue');
        await tester.ensureVisible(continueBtn);
        await tester.tap(continueBtn);
        await tester.pumpAndSettle();

        // Error shown, still on screen
        expect(find.text('Server failed to update ownership'), findsOneWidget);
        expect(find.byType(PropertyOwnershipScreen), findsOneWidget);
        expect(find.byType(LoginScreen), findsNothing);

        // Selection still preserved, retry succeeds
        fakeService.shouldFailPropertyOwnership = false;
        await tester.tap(continueBtn);
        await tester.pumpAndSettle();

        expect(find.byType(LoginScreen), findsOneWidget);
      },
    );

    testWidgets(
      '10. Missing onboarding ID is handled safely without crashing',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeService = FakeOnboardingService();

        // No onboardingId in widget, none in SharedPreferences
        await tester.pumpWidget(
          buildTestApp(
            child: PropertyOwnershipScreen(
              onboardingId: null,
              onboardingService: fakeService,
            ),
          ),
        );

        // Select Own Property
        await tester.tap(find.text('Own Property'));
        await tester.pumpAndSettle();

        // Continue
        final continueBtn = find.text('Continue');
        await tester.ensureVisible(continueBtn);
        await tester.tap(continueBtn);
        await tester.pumpAndSettle();

        // Handled safely
        expect(
          find.text(
              'Missing onboarding session. Please go back and select your account.'),
          findsOneWidget,
        );
        expect(fakeService.updatePropertyCallCount, 0);
        expect(find.byType(LoginScreen), findsNothing);
      },
    );

    testWidgets(
      'Header layout: Step 2 of 3 is removed, back button is preserved, and logo remains centered',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          buildTestApp(
            child: const PropertyOwnershipScreen(
              onboardingId: 'test-size-id',
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Step 2 of 3 must not be present anywhere
        expect(find.text('Step 2 of 3'), findsNothing);

        // Back arrow must be present on the left
        final backBtn = find.byIcon(Icons.arrow_back_ios);
        expect(backBtn, findsOneWidget);
        expect(tester.getCenter(backBtn).dx, lessThan(60.0));

        // Logo icon and title must be present
        expect(find.byIcon(Icons.architecture), findsOneWidget);
        expect(find.text('Fixora'), findsOneWidget);

        // Brand row must be exactly centered horizontally on the screen
        final brandRow = find.ancestor(
          of: find.text('Fixora'),
          matching: find.byType(Row),
        ).first;
        final rowCenter = tester.getCenter(brandRow).dx;
        const screenCenter = 800.0 / 2;
        expect((rowCenter - screenCenter).abs(), lessThan(1.0));
      },
    );
  });

  group('Signup Integration Tests', () {
    test('1. RequesterSignupRequest serializes onboardingId correctly', () {
      final requestWithId = RequesterSignupRequest(
        companyName: 'Acme Corp',
        phone: '+447123456789',
        companyEmail: 'acme@example.com',
        password: 'Password123!',
        address: '10 Downing St, London',
        latitude: 51.5034,
        longitude: -0.1276,
        onboardingId: 'test-session-uuid-789',
      );

      final jsonWithId = requestWithId.toJson();
      expect(jsonWithId['onboardingId'], 'test-session-uuid-789');
      expect(jsonWithId['companyName'], 'Acme Corp');
      expect(jsonWithId['email'], 'acme@example.com');
      expect(jsonWithId['phone'], '+447123456789');

      final requestWithoutId = RequesterSignupRequest(
        companyName: 'Acme Corp',
        phone: '+447123456789',
        companyEmail: 'acme@example.com',
        password: 'Password123!',
      );
      final jsonWithoutId = requestWithoutId.toJson();
      expect(jsonWithoutId.containsKey('onboardingId'), isFalse);
    });

    test('2. SignupResponse parses requesterPropertyType and company data correctly', () {
      final backendResponse = {
        'success': true,
        'message': 'Registration successful',
        'token': 'jwt-test-token',
        'company': {
          '_id': 'comp-123',
          'companyName': 'Audit Commercial Company',
          'email': 'audit@example.com',
          'requesterPropertyType': 'domestic',
          'ownershipType': 'rental',
          'rentalPermissionConfirmed': true,
          'shareDigitalEstimateWithLandlord': true,
        }
      };

      final parsed = SignupResponse.fromJson(backendResponse);
      expect(parsed.success, isTrue);
      expect(parsed.token, 'jwt-test-token');
      expect(parsed.requesterPropertyType, 'domestic');
      expect(parsed.company?['ownershipType'], 'rental');
      expect(parsed.company?['rentalPermissionConfirmed'], isTrue);
    });

    test('3. AuthProvider attaches onboardingId from SharedPreferences during signup', () async {
      await SharedPreferencesHelper.saveOnboardingId('saved-shared-pref-id-999');

      RequesterSignupRequest? capturedRequest;
      final fakeRepo = FakeAuthRepository(onSignup: (request) {
        if (request is RequesterSignupRequest) {
          capturedRequest = request;
        }
      });
      final notificationRepo = NotificationRepository(ApiClient());
      final authProvider = AuthProvider(fakeRepo, notificationRepo);

      final result = await authProvider.signup(
        name: 'Auto Attached Co',
        phone: '+447000000000',
        email: 'attached@example.com',
        password: 'Password1!',
        address: '1 High St',
        isProvider: false,
      );

      expect(result, isTrue);
      expect(capturedRequest, isNotNull);
      expect(capturedRequest?.onboardingId, 'saved-shared-pref-id-999');
    });

    testWidgets(
      '4. PropertyOwnershipScreen navigates to LoginScreen ("Welcome back") and into SignupScreen ("Create your account")',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeService = FakeOnboardingService();
        const onboardingId = 'flow-onboarding-id-444';

        await tester.pumpWidget(
          buildTestApp(
            child: PropertyOwnershipScreen(
              onboardingId: onboardingId,
              onboardingService: fakeService,
            ),
          ),
        );

        // Select Own Property and continue
        await tester.tap(find.text('Own Property'));
        await tester.pumpAndSettle();

        final continueBtn = find.text('Continue');
        await tester.ensureVisible(continueBtn);
        await tester.tap(continueBtn);
        await tester.pumpAndSettle();

        // Navigated to shared LoginScreen
        expect(find.byType(LoginScreen), findsOneWidget);
        expect(find.text('Welcome back'), findsOneWidget);
        expect(
          find.text('Log in to continue to your account.'),
          findsOneWidget,
        );
        final loginWidget =
            tester.widget<LoginScreen>(find.byType(LoginScreen));
        expect(loginWidget.onboardingId, onboardingId);

        // Tap Sign Up link in LoginScreen
        final signUpFinder = find.text('Sign up');
        await tester.ensureVisible(signUpFinder);
        await tester.tap(signUpFinder);
        await tester.pumpAndSettle();

        // Navigated to SignupScreen with onboardingId intact
        expect(find.byType(SignupScreen), findsOneWidget);
        expect(find.text('Create your account'), findsOneWidget);
        final signupWidget =
            tester.widget<SignupScreen>(find.byType(SignupScreen));
        expect(signupWidget.onboardingId, onboardingId);
      },
    );

    testWidgets(
      '5. Shared SignupScreen preserves Domestic Home onboarding session',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeRepo = FakeAuthRepository();
        final notificationRepo = NotificationRepository(ApiClient());
        final authProvider = AuthProvider(fakeRepo, notificationRepo);

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
              ChangeNotifierProvider<NotificationProvider>.value(
                value: NotificationProvider(notificationRepo),
              ),
              ChangeNotifierProvider<ProfileProvider>(
                create: (_) => ProfileProvider(),
              ),
              ChangeNotifierProvider<SiteVisitProvider>(
                create: (_) => SiteVisitProvider(),
              ),
              ChangeNotifierProvider<RfqListProvider>(
                create: (_) => RfqListProvider(),
              ),
              ChangeNotifierProvider<DomesticPropertyProvider>(
                create: (_) => DomesticPropertyProvider(),
              ),
            ],
            child: const MaterialApp(
              home: SignupScreen(
                onboardingId: 'dom-session-555',
                initialOccupation: 'Home',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Create your account'), findsOneWidget);
        expect(find.text('Home'), findsOneWidget);
        expect(find.text('Own Property'), findsOneWidget);

        // Tap Continue with empty fields
        final continueBtn = find.text('Continue');
        await tester.ensureVisible(continueBtn);
        await tester.tap(continueBtn);
        await tester.pumpAndSettle();

        // Validation errors shown
        expect(find.text('Please enter your full name'), findsOneWidget);
        expect(find.text('Please enter your email address'), findsOneWidget);
        expect(find.text('Phone number is required.'), findsOneWidget);
        expect(find.text('Please create a password'), findsOneWidget);
      },
    );
  });
}
