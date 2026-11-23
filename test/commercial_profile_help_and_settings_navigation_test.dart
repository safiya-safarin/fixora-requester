import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:fixora_requester/requester/models/profile_model.dart';
import 'package:fixora_requester/requester/providers/profile_provider.dart';
import 'package:fixora_requester/requester/providers/category_provider.dart';
import 'package:fixora_requester/shared/providers/notification_provider.dart';
import 'package:fixora_requester/shared/providers/auth_provider.dart';
import 'package:fixora_requester/requester/providers/enterprise_verification_provider.dart';
import 'package:fixora_requester/requester/providers/support_provider.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/profile/profile_account_screen.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/support/help_support_screen.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/settings/app_settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockAuthProvider extends ChangeNotifier implements AuthProvider {
  @override
  bool get isLoading => false;

  @override
  String? get errorMessage => null;

  @override
  Future<void> logout() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockCategoryProvider extends ChangeNotifier implements CategoryProvider {
  @override
  bool get isLoading => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockNotificationProvider extends ChangeNotifier implements NotificationProvider {
  @override
  int get unreadCount => 0;

  @override
  Future<void> fetchNotifications({int page = 1, int limit = 50}) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockProfileProvider extends ChangeNotifier implements ProfileProvider {
  ProfileModel? mockProfileData;

  MockProfileProvider(this.mockProfileData);

  @override
  ProfileModel? get profile => mockProfileData;

  @override
  bool get isLoading => false;

  @override
  bool get isDomestic => false;

  @override
  Future<void> fetchProfile({bool force = false}) async {}

  @override
  Future<void> checkDomesticStatus() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ProfileModel mockProfile;

  setUp(() {
    SharedPreferences.setMockInitialValues({'is_domestic': false});
    mockProfile = ProfileModel(
      userId: 'test_commercial_director',
      fullName: 'Jonathan Sterling',
      email: 'admin@versalaxis.com',
      phoneNumber: '+44 20 7946 0991',
      companyName: 'VERSAL AXIS Ltd.',
      businessCategory: 'Facility Management',
      address: '100 Financial Way, London, EC2A 2BB',
      city: 'London',
      country: 'United Kingdom',
      pincode: 'EC2A 2BB',
      registrationNumber: 'REG-AX-99283745',
      industry: 'Facility Management',
      website: 'www.versalaxis.com',
      companyType: 'Limited Liability',
      isVerified: true,
      notificationPreferences: NotificationPreferences(),
    );
  });

  Widget buildCommercialProfileApp(ProfileProvider profileProvider) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ProfileProvider>.value(value: profileProvider),
        ChangeNotifierProvider<CategoryProvider>.value(value: MockCategoryProvider()),
        ChangeNotifierProvider<NotificationProvider>.value(value: MockNotificationProvider()),
        ChangeNotifierProvider<AuthProvider>.value(value: MockAuthProvider()),
        ChangeNotifierProvider<EnterpriseVerificationProvider>(
          create: (_) => EnterpriseVerificationProvider(),
        ),
        ChangeNotifierProvider<SupportProvider>(
          create: (_) => SupportProvider(),
        ),
      ],
      child: const MaterialApp(
        home: AccountScreen(),
      ),
    );
  }

  testWidgets('Commercial Profile navigates to Help & Support screen when tapped', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(600, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final profileProvider = MockProfileProvider(mockProfile);

    await tester.pumpWidget(buildCommercialProfileApp(profileProvider));
    await tester.pumpAndSettle();

    // Verify Commercial Profile loaded
    expect(find.text('Help & Support'), findsOneWidget);

    // Tap 'Help & Support' menu item
    await tester.tap(find.widgetWithText(InkWell, 'Help & Support'));
    await tester.pumpAndSettle();

    // Verify HelpSupportScreen is displayed with its unique elements
    expect(find.byType(HelpSupportScreen), findsOneWidget);
    expect(find.text('Search help articles...'), findsOneWidget);
    expect(find.text('Common FAQs'), findsOneWidget);
    expect(find.text('Still need help?'), findsOneWidget);
    expect(find.text('Submit Request'), findsOneWidget);

    // Pop back to AccountScreen
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
    await tester.pumpAndSettle();

    expect(find.byType(AccountScreen), findsOneWidget);
  });

  testWidgets('Commercial Profile navigates to App Settings screen when tapped', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(600, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final profileProvider = MockProfileProvider(mockProfile);

    await tester.pumpWidget(buildCommercialProfileApp(profileProvider));
    await tester.pumpAndSettle();

    // Verify App Settings item exists
    expect(find.text('App Settings'), findsOneWidget);

    // Tap 'App Settings' menu item
    await tester.tap(find.widgetWithText(InkWell, 'App Settings'));
    await tester.pumpAndSettle();

    // Verify AppSettingsScreen is displayed
    expect(find.byType(AppSettingsScreen), findsOneWidget);
    expect(find.text('GENERAL'), findsOneWidget);
    expect(find.text('SECURITY'), findsOneWidget);
    expect(find.text('ABOUT'), findsOneWidget);
    expect(find.text('Delete Account'), findsOneWidget);

    // Pop back to AccountScreen
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
    await tester.pumpAndSettle();

    expect(find.byType(AccountScreen), findsOneWidget);
  });
}
