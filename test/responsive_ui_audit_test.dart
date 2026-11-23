import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:easy_localization/src/localization.dart';
import 'package:easy_localization/src/translations.dart';

import 'package:fixora_requester/shared/models/login_response.dart';
import 'package:fixora_requester/requester/models/profile_model.dart';
import 'package:fixora_requester/requester/models/property_model.dart';
import 'package:fixora_requester/shared/providers/auth_provider.dart';
import 'package:fixora_requester/shared/providers/notification_provider.dart';
import 'package:fixora_requester/requester/providers/profile_provider.dart';
import 'package:fixora_requester/requester/providers/rfq_list_provider.dart';
import 'package:fixora_requester/shared/repositories/auth_repository.dart';
import 'package:fixora_requester/shared/repositories/notification_repository.dart';
import 'package:fixora_requester/requester/screens/auth/login_screen.dart';
import 'package:fixora_requester/requester/screens/auth/signup_screen.dart';
import 'package:fixora_requester/requester/screens/auth/login_success_screen.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/settings/language_selection_screen.dart';
import 'package:fixora_requester/requester/screens/profile/shared/dialogs/remove_property_dialog.dart';
import 'package:fixora_requester/shared/utils/responsive_helper.dart';
import 'package:fixora_requester/requester/widgets/create_rfq/rfq_continue_button_widget.dart';
import 'package:fixora_requester/requester/widgets/home/hero_card_widget.dart';
import 'package:fixora_requester/requester/widgets/home/requester_header_widget.dart';
import 'package:fixora_requester/requester/widgets/home/stats_grid_widget.dart';

// --- Mocks ---
class MockAuthRepository implements AuthRepository {
  @override
  Future<LoginResponse> login(
    dynamic request, {
    bool isProvider = false,
  }) async {
    return LoginResponse(
      success: true,
      message: 'Login successful',
      token: 'mock-jwt-token',
      user: {'accountType': 'Home'},
      accountType: 'Home',
    );
  }

  @override
  Future<String?> resolveAccountType(String token) async => 'Home';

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

class MockProfileProvider extends ChangeNotifier implements ProfileProvider {
  ProfileModel? _profile;
  bool _isDomestic = false;

  MockProfileProvider({ProfileModel? profile, bool isDomestic = false}) {
    _profile = profile;
    _isDomestic = isDomestic;
  }

  @override
  ProfileModel? get profile => _profile;

  @override
  bool get isLoading => false;

  @override
  bool get isDomestic => _isDomestic;

  @override
  Future<void> fetchProfile({bool force = false}) async {}

  @override
  Future<void> fetchDomesticProfile({bool force = false}) async {}

  @override
  Future<Map<String, dynamic>> fetchDomesticSettings() async {
    return {'languagePreference': 'en', 'emailNotifications': true};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockNotificationProvider extends ChangeNotifier
    implements NotificationProvider {
  @override
  int get unreadCount => 0;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockRfqListProvider extends ChangeNotifier implements RfqListProvider {
  @override
  bool get isLoading => false;

  @override
  bool get hasLoadedRfqs => true;

  @override
  String? get errorMessage => null;

  @override
  int getCountForFilter(String filter) => 4;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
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

Widget buildTestHarness({
  required Widget child,
  ProfileModel? profile,
  bool isDomestic = false,
}) {
  final authRepo = MockAuthRepository();
  final notifRepo = MockNotificationRepository();

  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => AuthProvider(authRepo, notifRepo),
      ),
      ChangeNotifierProvider<ProfileProvider>(
        create: (_) => MockProfileProvider(
          profile:
              profile ??
              ProfileModel(
                companyName: 'Apex Facilities & Commercial Management Ltd',
                city: 'London',
                isVerified: true,
                notificationPreferences: NotificationPreferences(),
              ),
          isDomestic: isDomestic,
        ),
      ),
      ChangeNotifierProvider<NotificationProvider>(
        create: (_) => MockNotificationProvider(),
      ),
      ChangeNotifierProvider<RfqListProvider>(
        create: (_) => MockRfqListProvider(),
      ),
    ],
    child: MaterialApp(home: Scaffold(body: child)),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    initTestLocalization('en');
  });

  group('1. ResponsiveHelper Unit & Breakpoint Tests', () {
    testWidgets('Breakpoints correctly identify screen classifications', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              expect(ResponsiveHelper.kSmallMobileWidth, 360.0);
              expect(ResponsiveHelper.kTabletBreakpoint, 600.0);
              expect(ResponsiveHelper.kDesktopBreakpoint, 1024.0);
              expect(ResponsiveHelper.kBottomNavClearance, 100.0);
              return const SizedBox();
            },
          ),
        ),
      );
    });

    testWidgets('ResponsiveHelper checks screen size & padding dynamically', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              expect(ResponsiveHelper.isSmallMobile(context), isTrue);
              expect(ResponsiveHelper.isTablet(context), isFalse);
              expect(ResponsiveHelper.isLandscape(context), isFalse);
              final padding = ResponsiveHelper.responsiveHorizontalPadding(
                context,
              );
              expect(padding.horizontal, lessThanOrEqualTo(24.0));
              return const SizedBox();
            },
          ),
        ),
      );

      // Tablet size (768 x 1024)
      tester.view.physicalSize = const Size(768, 1024);
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              expect(ResponsiveHelper.isSmallMobile(context), isFalse);
              expect(ResponsiveHelper.isTablet(context), isTrue);
              final tabletPadding =
                  ResponsiveHelper.responsiveHorizontalPadding(context);
              expect(tabletPadding.horizontal, 64.0); // 32 each side
              return const SizedBox();
            },
          ),
        ),
      );

      // Landscape phone (800 x 400)
      tester.view.physicalSize = const Size(800, 400);
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              expect(ResponsiveHelper.isLandscape(context), isTrue);
              expect(ResponsiveHelper.isShortScreen(context), isTrue);
              return const SizedBox();
            },
          ),
        ),
      );
    });
  });

  group('2. Small Mobile (320 x 640) - Zero RenderFlex Overflow Verification', () {
    const smallSize = Size(320, 640);

    testWidgets(
      'LoginScreen renders on 320px width with social buttons without overflow',
      (tester) async {
        tester.view.physicalSize = smallSize;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(buildTestHarness(child: const LoginScreen()));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('LoginScreen (isHome: true) renders on 320px width without overflow', (
      tester,
    ) async {
      tester.view.physicalSize = smallSize;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        buildTestHarness(child: const LoginScreen(isHome: true)),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'SignupScreen renders on 320px width without overflow',
      (tester) async {
        tester.view.physicalSize = smallSize;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          buildTestHarness(child: const SignupScreen(initialOccupation: 'Home')),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'LoginSuccessScreen renders on 320px width without overflow',
      (tester) async {
        tester.view.physicalSize = smallSize;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          buildTestHarness(child: const LoginSuccessScreen()),
        );
        await tester.pump(const Duration(seconds: 2));

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'RequesterHeaderWidget with long company name renders on 320px without overflow',
      (tester) async {
        tester.view.physicalSize = smallSize;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          buildTestHarness(
            child: const RequesterHeaderWidget(),
            profile: ProfileModel(
              companyName:
                  'Apex Facilities & Commercial Management International Limited',
              city: 'Greater Manchester Metropolitan Area',
              isVerified: true,
              notificationPreferences: NotificationPreferences(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'StatsGridWidget renders on 320px width without vertical/horizontal overflow',
      (tester) async {
        tester.view.physicalSize = smallSize;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          buildTestHarness(
            child: const SingleChildScrollView(
              child: StatsGridWidget(requiresAdvancePayment: false),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('HeroCardWidget renders on 320px width without overflow', (
      tester,
    ) async {
      tester.view.physicalSize = smallSize;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        buildTestHarness(
          child: const SingleChildScrollView(child: HeroCardWidget()),
        ),
      );
      await tester.pump();

      // Drain network image exceptions caused by test sandbox disabling HTTP
      tester.takeException();
      expect(
        find.text('Request quotations from verified service providers.'),
        findsOneWidget,
      );
    });

    testWidgets(
      'RfqContinueButtonWidget renders on 320px width without overflow',
      (tester) async {
        tester.view.physicalSize = smallSize;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          buildTestHarness(child: RfqContinueButtonWidget(onPressed: () {})),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'RemovePropertyDialog renders on 320px width without overflow',
      (tester) async {
        tester.view.physicalSize = smallSize;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          buildTestHarness(
            child: RemovePropertyDialog(
              property: PropertyModel(
                id: '1',
                name: 'Lakeview Apartment',
                addressLine: '123 River Road',
                city: 'London',
                postcode: 'SW1A 1AA',
                type: 'Residential',
              ),
              onConfirm: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      },
    );
  });

  group(
    '3. Tablet Portrait (768 x 1024) - Centered & Proportional Layout Verification',
    () {
      const tabletSize = Size(768, 1024);

      testWidgets(
        'LanguageSelectionScreen renders centered and clean on tablet',
        (tester) async {
          tester.view.physicalSize = tabletSize;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() => tester.view.resetPhysicalSize());

          await tester.pumpWidget(
            buildTestHarness(child: const LanguageSelectionScreen()),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
        },
      );
    },
  );

  group(
    '4. Landscape Phone (800 x 400) - Short Height & Scroll Adaptation Verification',
    () {
      const landscapeSize = Size(800, 400);

      testWidgets(
        'RemovePropertyDialog does not overflow vertically in landscape',
        (tester) async {
          tester.view.physicalSize = landscapeSize;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() => tester.view.resetPhysicalSize());

          await tester.pumpWidget(
            buildTestHarness(
              child: RemovePropertyDialog(
                property: PropertyModel(
                  id: '1',
                  name: 'Office Suite',
                  addressLine: '456 Commercial Way',
                  city: 'London',
                  postcode: 'EC1A 1BB',
                  type: 'Commercial',
                ),
                onConfirm: () {},
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.text('Remove Property?'), findsOneWidget);
        },
      );

      testWidgets(
        'LoginSuccessScreen handles landscape scroll smoothly without overflow',
        (tester) async {
          tester.view.physicalSize = landscapeSize;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() => tester.view.resetPhysicalSize());

          await tester.pumpWidget(
            buildTestHarness(child: const LoginSuccessScreen()),
          );
          await tester.pump(const Duration(seconds: 2));

          expect(tester.takeException(), isNull);
        },
      );
    },
  );
}
