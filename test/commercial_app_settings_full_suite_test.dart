import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:easy_localization/src/localization.dart';
import 'package:easy_localization/src/translations.dart';
import 'package:fixora_requester/requester/models/profile_model.dart';
import 'package:fixora_requester/requester/providers/profile_provider.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/settings/app_settings_screen.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/settings/language_selection_screen.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/settings/notification_settings_screen.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/settings/change_password_screen.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/settings/biometric_login_screen.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/settings/privacy_policy_screen.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/settings/terms_conditions_screen.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/settings/delete_account_screen.dart';
import 'package:fixora_requester/shared/utils/shared_preferences_helper.dart';

void initTestLocalization(String langCode) {
  final file = File('assets/translations/$langCode.json');
  final map = json.decode(file.readAsStringSync()) as Map<String, dynamic>;
  Localization.load(Locale(langCode), translations: Translations(map));
}

class FakeProfileProvider extends ChangeNotifier implements ProfileProvider {
  ProfileModel? _mockProfile;
  final bool _isLoading = false;
  String? _errorMessage;
  bool _isDomestic = false;

  FakeProfileProvider({ProfileModel? initialProfile, bool isDomestic = false}) {
    _mockProfile = initialProfile ??
        ProfileModel(
          userId: 'test-user-id',
          fullName: 'Commercial Admin',
          companyName: 'Versal Axis Ltd',
          companyLogo: 'https://example.com/logo.png',
          email: 'admin@versalaxis.co.uk',
          notificationPreferences: NotificationPreferences(
            bookingUpdates: true,
            paymentUpdates: true,
            emailNotifications: true,
            promotionalNotifications: false,
          ),
        );
    _isDomestic = isDomestic;
  }

  @override
  ProfileModel? get profile => _mockProfile;

  @override
  bool get isLoading => _isLoading;

  @override
  String? get errorMessage => _errorMessage;

  @override
  bool get isDomestic => _isDomestic;

  @override
  bool get isUploadingLogo => false;

  @override
  Future<void> fetchProfile({bool force = false}) async {}

  @override
  Future<void> checkDomesticStatus() async {}

  @override
  void setDomestic(bool value) {
    _isDomestic = value;
    notifyListeners();
  }

  @override
  void clearProfile() {
    _mockProfile = null;
    notifyListeners();
  }

  @override
  Future<bool> updateNotificationSettings({
    required bool bookingUpdates,
    required bool paymentUpdates,
    required bool emailNotifications,
    required bool promotionalNotifications,
  }) async {
    _mockProfile = _mockProfile?.copyWith(
      notificationPreferences: NotificationPreferences(
        bookingUpdates: bookingUpdates,
        paymentUpdates: paymentUpdates,
        emailNotifications: emailNotifications,
        promotionalNotifications: promotionalNotifications,
      ),
    );
    notifyListeners();
    return true;
  }

  @override
  Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    if (currentPassword == 'WrongPass123!') {
      return 'Current password is incorrect.';
    }
    return null; // success
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'app_language': 'English (US)',
      'biometric_enabled': false,
      'is_domestic': false,
    });
    initTestLocalization('en');
  });

  group('Module 1: Language Screen', () {
    testWidgets('renders language screen with selectable cards and Save Changes', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(home: LanguageSelectionScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Language'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      expect(find.text('മലയാളം'), findsOneWidget);
      expect(find.text('Save Changes'), findsOneWidget);

      // Select Malayalam and save
      await tester.tap(find.text('മലയാളം'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();

      expect(await SharedPreferencesHelper.getAppLanguage(), 'Malayalam');
      expect(find.text('Preference updated successfully!'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
    });
  });

  group('Module 2: Push Notifications Screen', () {
    testWidgets('renders push and email notification toggles and saves preferences', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final provider = FakeProfileProvider();

      await tester.pumpWidget(
        ChangeNotifierProvider<ProfileProvider>.value(
          value: provider,
          child: const MaterialApp(home: NotificationSettingsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Push Notifications'), findsNWidgets(2)); // Header + Section
      expect(find.text('Booking Updates'), findsOneWidget);
      expect(find.text('Service Request Updates'), findsOneWidget);
      expect(find.text('Estimate Notifications'), findsOneWidget);
      expect(find.text('Email Notifications'), findsOneWidget);
      expect(find.text('Payment Notifications'), findsOneWidget);
      expect(find.text('Invoice Notifications'), findsOneWidget);
      expect(find.text('Provider Updates'), findsOneWidget);
      expect(find.text('Promotional Notifications'), findsOneWidget);
      expect(find.text('Save Changes'), findsOneWidget);

      // Tap Save Changes
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();

      expect(find.text('Preference updated successfully!'), findsOneWidget);
    });
  });

  group('Module 3: Change Password Screen', () {
    testWidgets('validates password requirements in real-time and enables Update Password', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final provider = FakeProfileProvider();

      await tester.pumpWidget(
        ChangeNotifierProvider<ProfileProvider>.value(
          value: provider,
          child: const MaterialApp(home: ChangePasswordScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Change Password'), findsOneWidget);
      expect(find.text('CURRENT PASSWORD'), findsOneWidget);
      expect(find.text('NEW PASSWORD'), findsOneWidget);
      expect(find.text('CONFIRM NEW PASSWORD'), findsOneWidget);
      expect(find.text('Password Requirements:'), findsOneWidget);
      expect(find.text('Must be at least 8 characters long'), findsOneWidget);
      expect(find.text('Include one uppercase letter'), findsOneWidget);
      expect(find.text('Include one number or special character'), findsOneWidget);
      expect(find.text('Update Password'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);

      // Fill in current password
      await tester.enterText(find.byType(TextFormField).at(0), 'OldPass123!');
      // Fill in weak new password (no uppercase or symbol)
      await tester.enterText(find.byType(TextFormField).at(1), 'short');
      await tester.pumpAndSettle();

      // Update button should be disabled because requirements not met
      final elevatedButton = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Update Password'),
      );
      expect(elevatedButton.onPressed, isNull);

      // Now enter valid matching passwords
      await tester.enterText(find.byType(TextFormField).at(1), 'NewPass123!');
      await tester.enterText(find.byType(TextFormField).at(2), 'NewPass123!');
      await tester.pumpAndSettle();

      final enabledButton = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Update Password'),
      );
      expect(enabledButton.onPressed, isNotNull);

      // Tap Update Password
      await tester.tap(find.widgetWithText(ElevatedButton, 'Update Password'));
      await tester.pumpAndSettle();

      expect(find.text('Password updated successfully.'), findsOneWidget);
    });

    testWidgets('tapping Cancel pops route', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final provider = FakeProfileProvider();

      await tester.pumpWidget(
        ChangeNotifierProvider<ProfileProvider>.value(
          value: provider,
          child: MaterialApp(
            home: Builder(
              builder: (ctx) => Scaffold(
                body: ElevatedButton(
                  onPressed: () => Navigator.push(
                    ctx,
                    MaterialPageRoute(builder: (_) => const ChangePasswordScreen()),
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Change Password'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Change Password'), findsNothing);
      expect(find.text('Open'), findsOneWidget);
    });
  });

  group('Module 4: Biometric Login Screen', () {
    testWidgets('renders biometric screen with switches and Save Preferences button', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(home: BiometricLoginScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Biometric Login'), findsOneWidget);
      expect(find.text('Enable Faster Access'), findsOneWidget);
      expect(find.text('Enable Biometric Login'), findsOneWidget);
      expect(find.text('Fingerprint Authentication'), findsOneWidget);
      expect(find.text('Face Authentication'), findsOneWidget);
      expect(find.text('Save Preferences'), findsOneWidget);

      await tester.tap(find.text('Save Preferences'));
      await tester.pumpAndSettle();

      expect(find.text('Preference updated successfully!'), findsOneWidget);
    });
  });

  group('Module 5: Privacy Policy Screen', () {
    testWidgets('renders structured Privacy Policy document with all 5 sections', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(home: PrivacyPolicyScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Privacy Policy'), findsOneWidget);
      expect(find.text('Last Updated: October 2023'), findsOneWidget);
      expect(find.text('1. Information We Collect'), findsOneWidget);
      expect(find.text('2. How We Use Your Data'), findsOneWidget);
      expect(find.text('3. Data Security'), findsOneWidget);
      expect(find.text('4. Data Sharing'), findsOneWidget);
      expect(find.text('5. Your Rights'), findsOneWidget);
    });
  });

  group('Module 6: Terms & Conditions Screen', () {
    testWidgets('renders structured Terms & Conditions document with all 5 sections', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(home: TermsConditionsScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Terms & Conditions'), findsOneWidget);
      expect(find.text('Last Updated: October 2023'), findsOneWidget);
      expect(find.text('1. Acceptance of Terms'), findsOneWidget);
      expect(find.text('2. User Responsibilities'), findsOneWidget);
      expect(find.text('3. Service Bookings & Cancellations'), findsOneWidget);
      expect(find.text('4. Payment Terms'), findsOneWidget);
      expect(find.text('5. Limitation of Liability'), findsOneWidget);
    });
  });

  group('Module 7: Delete Account Screen & Final Confirmation', () {
    testWidgets('renders warning and opens final confirmation dialog', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final provider = FakeProfileProvider();

      await tester.pumpWidget(
        ChangeNotifierProvider<ProfileProvider>.value(
          value: provider,
          child: const MaterialApp(home: DeleteAccountScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Delete Account'), findsOneWidget);
      expect(find.text('Delete Your Account'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);

      // Tap Continue -> opens Final Confirmation Dialog
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.text('Final Confirmation'), findsOneWidget);
      expect(find.text('final_confirmation_desc'.tr()), findsOneWidget);
      expect(find.widgetWithText(ElevatedButton, 'Delete Account'), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, 'Cancel'), findsOneWidget);

      // Tap Cancel closes dialog
      await tester.tap(find.widgetWithText(OutlinedButton, 'Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Final Confirmation'), findsNothing);
      expect(find.text('Delete Your Account'), findsOneWidget);
    });
  });

  group('App Settings Navigation Integration', () {
    testWidgets('all menu items navigate to their respective screens', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final provider = FakeProfileProvider();

      await tester.pumpWidget(
        ChangeNotifierProvider<ProfileProvider>.value(
          value: provider,
          child: const MaterialApp(home: AppSettingsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Check App Settings rendered
      expect(find.text('App Settings'), findsOneWidget);
      expect(find.text('Language'), findsOneWidget);
      expect(find.text('Notification Preferences'), findsOneWidget);
      expect(find.text('Change Password'), findsOneWidget);
      expect(find.text('Biometric Login'), findsOneWidget);
      expect(find.text('Privacy Policy'), findsOneWidget);
      expect(find.text('Terms & Conditions'), findsOneWidget);
      expect(find.text('Delete Account'), findsOneWidget);

      // 1. Navigate to Privacy Policy
      await tester.tap(find.text('Privacy Policy'));
      await tester.pumpAndSettle();
      expect(find.text('Last Updated: October 2023'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
      await tester.pumpAndSettle();

      // 2. Navigate to Terms & Conditions
      await tester.tap(find.text('Terms & Conditions'));
      await tester.pumpAndSettle();
      expect(find.text('1. Acceptance of Terms'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
      await tester.pumpAndSettle();

      // 3. Navigate to Delete Account
      await tester.ensureVisible(find.text('Delete Account'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete Account'));
      await tester.pumpAndSettle();
      expect(find.text('Delete Your Account'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
      await tester.pumpAndSettle();
    });
  });
}
