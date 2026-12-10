import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:easy_localization/src/localization.dart';
import 'package:easy_localization/src/translations.dart';
import 'package:fixora_requester/shared/api/api_client.dart';
import 'package:fixora_requester/shared/providers/auth_provider.dart';
import 'package:fixora_requester/requester/providers/domestic_property_provider.dart';
import 'package:fixora_requester/shared/providers/notification_provider.dart';
import 'package:fixora_requester/requester/providers/profile_provider.dart';
import 'package:fixora_requester/shared/repositories/auth_repository.dart';
import 'package:fixora_requester/shared/repositories/notification_repository.dart';
import 'package:fixora_requester/requester/screens/auth/login_screen.dart';
import 'package:fixora_requester/requester/screens/profile/domestic/profile/domestic_profile_screen.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/profile/profile_account_screen.dart';
import 'package:fixora_requester/shared/utils/shared_preferences_helper.dart';

void initTestLocalization(String langCode) {
  try {
    final file = File('assets/translations/$langCode.json');
    if (file.existsSync()) {
      final map = json.decode(file.readAsStringSync()) as Map<String, dynamic>;
      Localization.load(Locale(langCode), translations: Translations(map));
    }
  } catch (_) {}
}

class MockAuthRepository extends AuthRepository {
  MockAuthRepository() : super();

  @override
  Future<void> googleLogout() async {}
}

class MockNotificationRepository extends NotificationRepository {
  MockNotificationRepository() : super(ApiClient());

  @override
  Future<void> unregisterFcmToken() async {}

  @override
  Future<int?> getDomesticUnreadCount({bool rethrowErrors = false}) async =>
      0;

  @override
  Future<dynamic> fetchDomesticNotifications({
    int page = 1,
    int limit = 20,
  }) async => {'success': true, 'data': []};
}

class MockAuthProvider extends ChangeNotifier implements AuthProvider {
  bool logoutCalled = false;

  @override
  bool get isLoading => false;

  @override
  String? get errorMessage => null;

  @override
  Future<void> logout() async {
    logoutCalled = true;
    await SharedPreferencesHelper.removeToken();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget createDomesticProfileTestApp({
  MockAuthProvider? authProvider,
  ProfileProvider? profileProvider,
  DomesticPropertyProvider? propertyProvider,
  NotificationProvider? notificationProvider,
}) {
  final notifRepo = MockNotificationRepository();
  final notifProv = notificationProvider ?? NotificationProvider(notifRepo);
  notifProv.setDomestic(true);

  final profProv = profileProvider ?? ProfileProvider();
  profProv.setDomestic(true);

  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(
        value: authProvider ?? MockAuthProvider(),
      ),
      ChangeNotifierProvider<ProfileProvider>.value(value: profProv),
      ChangeNotifierProvider<DomesticPropertyProvider>.value(
        value: propertyProvider ?? DomesticPropertyProvider(),
      ),
      ChangeNotifierProvider<NotificationProvider>.value(value: notifProv),
    ],
    child: const MaterialApp(home: DomesticProfileScreen()),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    EasyLocalization.logger.enableBuildModes = [];
  });

  setUp(() async {
    initTestLocalization('en');
    SharedPreferences.setMockInitialValues({
      'auth_token': 'test-jwt-token',
      'account_type': 'Home',
      'user_name': 'Jane Doe',
      'user_email': 'jane@example.com',
      'is_logged_in': true,
      'domestic_properties': '[{"id":"prop-1","address":"123 Main St"}]',
    });
  });

  group('Domestic Profile Logout Button & Flow Tests', () {
    testWidgets(
      '1. Displays Logout button below menu items with correct styling & centering',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(createDomesticProfileTestApp());
        await tester.pumpAndSettle();

        // Verify all menu items exist
        expect(find.text('Payment Methods'), findsOneWidget);
        expect(find.text('My Invoices'), findsOneWidget);
        expect(find.text('Notifications'), findsOneWidget);
        expect(find.text('Help & Support'), findsOneWidget);
        expect(find.text('App Settings'), findsOneWidget);

        // Verify Logout button exists below menu items
        final logoutFinder = find.widgetWithText(InkWell, 'Logout');
        expect(logoutFinder, findsOneWidget);

        // Verify red logout icon and red label
        final iconFinder = find.descendant(
          of: logoutFinder,
          matching: find.byIcon(Icons.logout),
        );
        expect(iconFinder, findsOneWidget);

        final Icon iconWidget = tester.widget<Icon>(iconFinder);
        expect(iconWidget.color, const Color(0xFFEF4444));

        // Verify center alignment of icon and text
        final rowFinder = find.descendant(
          of: logoutFinder,
          matching: find.byType(Row),
        );
        expect(rowFinder, findsOneWidget);
        final Row rowWidget = tester.widget<Row>(rowFinder);
        expect(rowWidget.mainAxisAlignment, MainAxisAlignment.center);

        // Verify white rounded rectangular container with borderRadius 20
        final containerFinder = find
            .ancestor(of: logoutFinder, matching: find.byType(Container))
            .first;
        final Container containerWidget = tester.widget<Container>(
          containerFinder,
        );
        final BoxDecoration decoration =
            containerWidget.decoration as BoxDecoration;
        expect(decoration.color, Colors.white);
        expect(decoration.borderRadius, BorderRadius.circular(20));
        expect(decoration.border, isNotNull);
      },
    );

    testWidgets(
      '2. Bottom spacing has clearance (100px) so button is not hidden by bottom nav',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(createDomesticProfileTestApp());
        await tester.pumpAndSettle();

        // Find the sized box after the logout button
        final logoutFinder = find.widgetWithText(InkWell, 'Logout');
        expect(logoutFinder, findsOneWidget);

        // Look at children in the parent Column to ensure SizedBox(height: 100) is at the bottom
        final columnFinder = find
            .ancestor(of: logoutFinder, matching: find.byType(Column))
            .first;
        final Column columnWidget = tester.widget<Column>(columnFinder);
        final lastWidget = columnWidget.children.last;
        expect(lastWidget is SizedBox, isTrue);
        expect((lastWidget as SizedBox).height, 100.0);
      },
    );

    testWidgets(
      '3. Tapping Logout shows confirmation dialog; Cancel keeps session intact',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final mockAuth = MockAuthProvider();
        await tester.pumpWidget(
          createDomesticProfileTestApp(authProvider: mockAuth),
        );
        await tester.pumpAndSettle();

        // Tap Logout button
        await tester.tap(find.widgetWithText(InkWell, 'Logout'));
        await tester.pumpAndSettle();

        // Confirmation dialog is shown
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(find.text('Are you sure you want to logout?'), findsOneWidget);
        expect(find.text('Cancel'), findsOneWidget);

        // Tap Cancel
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();

        // Dialog dismissed, logout was not called
        expect(find.byType(AlertDialog), findsNothing);
        expect(mockAuth.logoutCalled, isFalse);
        expect(await SharedPreferencesHelper.getToken(), 'test-jwt-token');
      },
    );

    testWidgets(
      '4. Confirming Logout clears session, profile, and navigates to shared LoginScreen',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final mockAuth = MockAuthProvider();
        final profProvider = ProfileProvider();
        profProvider.setDomestic(true);

        expect(await SharedPreferencesHelper.getToken(), 'test-jwt-token');
        expect(await SharedPreferencesHelper.getAccountType(), 'Home');
        expect(await SharedPreferencesHelper.getPropertiesJson(), isNotNull);

        await tester.pumpWidget(
          createDomesticProfileTestApp(
            authProvider: mockAuth,
            profileProvider: profProvider,
          ),
        );
        await tester.pumpAndSettle();

        // Tap Logout
        await tester.tap(find.widgetWithText(InkWell, 'Logout'));
        await tester.pumpAndSettle();

        // Tap Confirm 'Logout' in dialog
        final dialogLogoutBtn = find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(ElevatedButton, 'Logout'),
        );
        expect(dialogLogoutBtn, findsOneWidget);
        await tester.tap(dialogLogoutBtn);
        await tester.pumpAndSettle();

        // Verify authProvider.logout was called
        expect(mockAuth.logoutCalled, isTrue);

        // Verify token, account type, and properties are cleared from storage
        expect(await SharedPreferencesHelper.getToken(), isNull);
        expect(await SharedPreferencesHelper.getAccountType(), isNull);
        expect(await SharedPreferencesHelper.getPropertiesJson(), isNull);

        // Verify navigation landed on shared LoginScreen
        expect(find.byType(LoginScreen), findsOneWidget);
        expect(find.byType(DomesticProfileScreen), findsNothing);
      },
    );

    testWidgets(
      '5. Commercial Logout clears session and navigates to LoginScreen',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final mockAuth = MockAuthProvider();
        final profProvider = ProfileProvider();
        profProvider.setDomestic(false);

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: mockAuth),
              ChangeNotifierProvider<ProfileProvider>.value(
                value: profProvider,
              ),
              ChangeNotifierProvider<NotificationProvider>.value(
                value: NotificationProvider(MockNotificationRepository()),
              ),
            ],
            child: const MaterialApp(
              home: AccountScreen(), // Commercial profile
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Find Commercial Logout card
        final logoutFinder = find.widgetWithText(InkWell, 'Logout');
        expect(logoutFinder, findsOneWidget);

        await tester.tap(logoutFinder);
        await tester.pumpAndSettle();

        // Tap Confirm Logout
        final dialogLogoutBtn = find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(ElevatedButton, 'Logout'),
        );
        await tester.tap(dialogLogoutBtn);
        await tester.pumpAndSettle();

        expect(mockAuth.logoutCalled, isTrue);
        // Commercial lands on LoginScreen
        expect(find.byType(LoginScreen), findsOneWidget);
        expect(find.byType(AccountScreen), findsNothing);
      },
    );

    testWidgets(
      '6. Navigation stack is cleared after logout: back navigation cannot restore authenticated screens',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final mockAuth = MockAuthProvider();
        await tester.pumpWidget(
          createDomesticProfileTestApp(authProvider: mockAuth),
        );
        await tester.pumpAndSettle();

        // Tap Logout and confirm
        await tester.tap(find.widgetWithText(InkWell, 'Logout'));
        await tester.pumpAndSettle();

        final dialogLogoutBtn = find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(ElevatedButton, 'Logout'),
        );
        await tester.tap(dialogLogoutBtn);
        await tester.pumpAndSettle();

        // We are on LoginScreen
        expect(find.byType(LoginScreen), findsOneWidget);

        // Attempting to pop route via navigator
        final NavigatorState nav = tester.state(find.byType(Navigator));
        final canPop = await nav.maybePop();
        expect(
          canPop,
          isFalse,
        ); // Root of stack, cannot pop back to authenticated profile
        expect(find.byType(DomesticProfileScreen), findsNothing);
      },
    );

    testWidgets(
      '7. On LoginScreen, user can interact cleanly after logout',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final mockAuth = MockAuthProvider();
        await tester.pumpWidget(
          createDomesticProfileTestApp(authProvider: mockAuth),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.widgetWithText(InkWell, 'Logout'));
        await tester.pumpAndSettle();

        final dialogLogoutBtn = find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(ElevatedButton, 'Logout'),
        );
        await tester.tap(dialogLogoutBtn);
        await tester.pumpAndSettle();

        expect(find.byType(LoginScreen), findsOneWidget);
        expect(find.text('Welcome back'), findsOneWidget);
        expect(find.text('Log in to continue to your account.'), findsOneWidget);
      },
    );
  });
}
