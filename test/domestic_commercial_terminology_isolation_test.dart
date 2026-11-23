import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fixora_requester/requester/models/rfq_draft.dart';
import 'package:fixora_requester/requester/models/service_category_model.dart';
import 'package:fixora_requester/requester/models/shared/profile_model.dart';
import 'package:fixora_requester/requester/providers/shared/profile_provider.dart';
import 'package:fixora_requester/shared/providers/notification_provider.dart';
import 'package:fixora_requester/requester/providers/rfq_list_provider.dart';
import 'package:fixora_requester/requester/providers/project_request_provider.dart';
import 'package:fixora_requester/requester/repositories/project_request_repository.dart';
import 'package:fixora_requester/requester/services/project_request_service.dart';
import 'package:fixora_requester/requester/widgets/home/requester_header_widget.dart';
import 'package:fixora_requester/requester/screens/create_rfq/project_information_screen.dart';
import 'package:fixora_requester/requester/screens/create_rfq/service_location_screen.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/settings/privacy_policy_screen.dart';
import 'package:fixora_requester/requester/screens/profile/commercial/settings/terms_conditions_screen.dart';
import 'package:fixora_requester/requester/screens/auth/property_ownership_screen.dart';
import 'package:fixora_requester/requester/screens/auth/login_success_screen.dart';
import 'package:fixora_requester/requester/screens/payment/secure_final_payment_screen.dart';

class MockNotificationProvider extends ChangeNotifier
    implements NotificationProvider {
  @override
  int get unreadCount => 0;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget createTestApp({
  required Widget child,
  ProfileProvider? profileProvider,
  NotificationProvider? notificationProvider,
  RfqListProvider? rfqListProvider,
  ProjectRequestProvider? projectRequestProvider,
}) {
  return MultiProvider(
    providers: [
      if (profileProvider != null)
        ChangeNotifierProvider<ProfileProvider>.value(value: profileProvider)
      else
        ChangeNotifierProvider<ProfileProvider>(create: (_) => ProfileProvider()),
      if (notificationProvider != null)
        ChangeNotifierProvider<NotificationProvider>.value(value: notificationProvider)
      else
        ChangeNotifierProvider<NotificationProvider>.value(value: MockNotificationProvider()),
      if (rfqListProvider != null)
        ChangeNotifierProvider<RfqListProvider>.value(value: rfqListProvider)
      else
        ChangeNotifierProvider<RfqListProvider>(create: (_) => RfqListProvider()),
      if (projectRequestProvider != null)
        ChangeNotifierProvider<ProjectRequestProvider>.value(value: projectRequestProvider)
      else
        ChangeNotifierProvider<ProjectRequestProvider>(
          create: (_) => ProjectRequestProvider(ProjectRequestRepository(ProjectRequestService())),
        ),
    ],
    child: MaterialApp(
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
  });

  group('Domestic vs Commercial Terminology Isolation Tests', () {
    testWidgets('1. RequesterHeaderWidget renders Home User and Home tag for Domestic account, never Enterprise', (tester) async {
      SharedPreferences.setMockInitialValues({
        'is_domestic_user': true,
        'account_type': 'Home',
      });
      final profileProvider = ProfileProvider();
      await profileProvider.checkDomesticStatus();
      profileProvider.setProfileForTesting(
        ProfileModel(
          fullName: 'Alice Domestic',
          city: 'Manchester',
          isVerified: true,
          notificationPreferences: NotificationPreferences(),
        ),
      );

      await tester.pumpWidget(
        createTestApp(
          child: const RequesterHeaderWidget(),
          profileProvider: profileProvider,
        ),
      );
      await tester.pumpAndSettle();

      // Verified Domestic name and subtitle
      expect(find.text('Alice Domestic'), findsOneWidget);
      expect(find.text('Verified • Home • Manchester'), findsOneWidget);

      // Verify NO commercial terminology leaks into Domestic header
      expect(find.textContaining('Enterprise'), findsNothing);
      expect(find.text('Company Name'), findsNothing);
    });

    testWidgets('2. RequesterHeaderWidget renders Company Name and Enterprise tag for Commercial account', (tester) async {
      SharedPreferences.setMockInitialValues({
        'is_domestic_user': false,
        'account_type': 'Commercial',
      });
      final profileProvider = ProfileProvider();
      await profileProvider.checkDomesticStatus();
      profileProvider.setProfileForTesting(
        ProfileModel(
          companyName: 'Acme Commercial Ltd',
          city: 'London',
          isVerified: true,
          notificationPreferences: NotificationPreferences(),
        ),
      );

      await tester.pumpWidget(
        createTestApp(
          child: const RequesterHeaderWidget(),
          profileProvider: profileProvider,
        ),
      );
      await tester.pumpAndSettle();

      // Verified Commercial name and subtitle
      expect(find.text('Acme Commercial Ltd'), findsOneWidget);
      expect(find.text('Verified • Enterprise • London'), findsOneWidget);

      // Verify NO domestic terminology in Commercial header
      expect(find.textContaining('• Home •'), findsNothing);
      expect(find.text('Home User'), findsNothing);
    });

    testWidgets('3. ProjectInformationScreen renders Domestic Job and domestic title hint for Domestic user', (tester) async {
      final draft = RfqDraft()
        ..isDomestic = true
        ..accountType = 'Home'
        ..selectedCategory = ServiceCategoryModel(
          id: 'cat_clean',
          name: 'Cleaning',
          icon: '',
          isActive: true,
        );

      await tester.pumpWidget(
        createTestApp(child: ProjectInformationScreen(draft: draft)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Domestic Job'), findsOneWidget);
      expect(find.text('Commercial Job'), findsNothing);
      expect(find.text('e.g. Living Room AC Repair'), findsOneWidget);
      expect(find.text('e.g. Office Deep Cleaning – Building A'), findsNothing);
    });

    testWidgets('4. ProjectInformationScreen renders Commercial Job and office hint for Commercial user', (tester) async {
      final draft = RfqDraft()
        ..isDomestic = false
        ..accountType = 'Commercial'
        ..selectedCategory = ServiceCategoryModel(
          id: 'cat_clean',
          name: 'Cleaning',
          icon: '',
          isActive: true,
        );

      await tester.pumpWidget(
        createTestApp(child: ProjectInformationScreen(draft: draft)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Commercial Job'), findsOneWidget);
      expect(find.text('Domestic Job'), findsNothing);
      expect(find.text('e.g. Office Deep Cleaning – Building A'), findsOneWidget);
      expect(find.text('e.g. Living Room AC Repair'), findsNothing);
    });

    testWidgets('5. ServiceLocationScreen renders Property Details and domestic hints for Domestic draft', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final draft = RfqDraft()
        ..isDomestic = true
        ..accountType = 'Home'
        ..selectedCategory = ServiceCategoryModel(
          id: 'cat_clean',
          name: 'Cleaning',
          icon: '',
          isActive: true,
        );

      await tester.pumpWidget(
        createTestApp(child: ServiceLocationScreen(draft: draft)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Property Details'), findsOneWidget);
      expect(find.text('Contact Details'), findsOneWidget);
      expect(find.text('Access Instructions'), findsOneWidget);

      // Verify Role / Relation (Optional) field is completely hidden for Domestic
      expect(
        find.byWidgetPredicate((w) =>
            w is RichText &&
            (w.text.toPlainText().contains('Role / Relation') ||
                w.text.toPlainText().contains('Job Title'))),
        findsNothing,
      );
      expect(find.text('e.g. Homeowner, Resident'), findsNothing);
      expect(find.text('e.g. Site Manager'), findsNothing);

      // Contact Person, Phone Number, and Email Address remain visible and unchanged
      expect(
        find.byWidgetPredicate((w) =>
            w is RichText && w.text.toPlainText().contains('Contact Person')),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate((w) =>
            w is RichText && w.text.toPlainText().contains('Phone Number')),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate((w) =>
            w is RichText && w.text.toPlainText().contains('Email Address')),
        findsOneWidget,
      );

      // Verify commercial terms do not appear as headers in Domestic draft
      expect(find.text('Site Details'), findsNothing);
      expect(find.text('Site Access Instructions'), findsNothing);
    });

    testWidgets('6. ServiceLocationScreen renders Site Details and commercial labels for Commercial draft', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final draft = RfqDraft()
        ..isDomestic = false
        ..accountType = 'Commercial'
        ..selectedCategory = ServiceCategoryModel(
          id: 'cat_clean',
          name: 'Cleaning',
          icon: '',
          isActive: true,
        );

      await tester.pumpWidget(
        createTestApp(child: ServiceLocationScreen(draft: draft)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Site Details'), findsOneWidget);
      expect(find.text('Site Contact'), findsOneWidget);
      expect(find.text('Site Access Instructions'), findsOneWidget);

      // Verify Job Title field is present for Commercial
      expect(
        find.byWidgetPredicate(
            (w) => w is RichText && w.text.toPlainText().contains('Job Title')),
        findsOneWidget,
      );
      expect(find.text('e.g. Site Manager'), findsOneWidget);

      // Contact Person, Phone Number, and Email Address remain visible and unchanged
      expect(
        find.byWidgetPredicate((w) =>
            w is RichText && w.text.toPlainText().contains('Contact Person')),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate((w) =>
            w is RichText && w.text.toPlainText().contains('Phone Number')),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate((w) =>
            w is RichText && w.text.toPlainText().contains('Email Address')),
        findsOneWidget,
      );

      expect(find.text('Property Details'), findsNothing);
    });

    testWidgets('7. PrivacyPolicyScreen adapts terminology based on account type', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      SharedPreferences.setMockInitialValues({
        'is_domestic_user': true,
        'account_type': 'Home',
      });
      final domesticProvider = ProfileProvider();
      await domesticProvider.checkDomesticStatus();

      await tester.pumpWidget(
        createTestApp(
          child: const PrivacyPolicyScreen(),
          profileProvider: domesticProvider,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Home Profile experience'), findsOneWidget);
      expect(find.textContaining('Company Profile experience'), findsNothing);

      SharedPreferences.setMockInitialValues({
        'is_domestic_user': false,
        'account_type': 'Commercial',
      });
      final commercialProvider = ProfileProvider();
      await commercialProvider.checkDomesticStatus();

      await tester.pumpWidget(
        createTestApp(
          child: const PrivacyPolicyScreen(),
          profileProvider: commercialProvider,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Company Profile experience'), findsOneWidget);
    });

    testWidgets('8. TermsConditionsScreen adapts terminology based on account type', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      SharedPreferences.setMockInitialValues({
        'is_domestic_user': true,
        'account_type': 'Home',
      });
      final domesticProvider = ProfileProvider();
      await domesticProvider.checkDomesticStatus();

      await tester.pumpWidget(
        createTestApp(
          child: const TermsConditionsScreen(),
          profileProvider: domesticProvider,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Fixora Home app'), findsOneWidget);
      expect(find.textContaining('Versal Axis'), findsNothing);

      SharedPreferences.setMockInitialValues({
        'is_domestic_user': false,
        'account_type': 'Commercial',
      });
      final commercialProvider = ProfileProvider();
      await commercialProvider.checkDomesticStatus();

      await tester.pumpWidget(
        createTestApp(
          child: const TermsConditionsScreen(),
          profileProvider: commercialProvider,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Fixora Commercial app'), findsOneWidget);
    });

    testWidgets('9. PropertyOwnershipScreen domestic cards do NOT contain commercial building or commercial space', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(home: PropertyOwnershipScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Own Property'), findsOneWidget);
      expect(find.text('Rental Property'), findsOneWidget);

      // Verify no commercial leakage in domestic onboarding descriptions
      expect(find.textContaining('commercial building'), findsNothing);
      expect(find.textContaining('commercial space'), findsNothing);
    });

    testWidgets('10. SecureFinalPaymentScreen renders Bank-Grade for Domestic and Enterprise-Grade for Commercial', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      SharedPreferences.setMockInitialValues({
        'is_domestic_user': true,
        'account_type': 'Home',
      });
      final domesticProvider = ProfileProvider();
      await domesticProvider.checkDomesticStatus();

      await tester.pumpWidget(
        createTestApp(
          child: const SecureFinalPaymentScreen(),
          profileProvider: domesticProvider,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Bank-Grade Protection'), findsOneWidget);
      expect(find.text('Enterprise-Grade Protection'), findsNothing);

      SharedPreferences.setMockInitialValues({
        'is_domestic_user': false,
        'account_type': 'Commercial',
      });
      final commercialProvider = ProfileProvider();
      await commercialProvider.checkDomesticStatus();

      await tester.pumpWidget(
        createTestApp(
          child: const SecureFinalPaymentScreen(),
          profileProvider: commercialProvider,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Enterprise-Grade Protection'), findsOneWidget);
      expect(find.text('Bank-Grade Protection'), findsNothing);
    });

    testWidgets('11. LoginSuccessScreen renders "Login Successful" heading and welcome message for Domestic user', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      SharedPreferences.setMockInitialValues({
        'is_domestic_user': true,
        'account_type': 'Home',
      });
      final domesticProvider = ProfileProvider();
      await domesticProvider.checkDomesticStatus();

      await tester.pumpWidget(
        createTestApp(
          child: const LoginSuccessScreen(isDomestic: true),
          profileProvider: domesticProvider,
        ),
      );
      await tester.pump(const Duration(seconds: 2));

      // Heading must be "Login Successful"
      expect(find.text('Login Successful'), findsOneWidget);

      // Subtitle
      expect(find.text('You have successfully logged in to your Fixora account.'), findsOneWidget);

      // Card
      expect(find.text('Workspace Ready'), findsOneWidget);
      expect(
        find.text('Access your services, quotes, and active requests.'),
        findsOneWidget,
      );

      // Button and footer
      expect(find.textContaining('Go to Dashboard'), findsOneWidget);
      expect(
        find.byWidgetPredicate((w) =>
            w is RichText && w.text.toPlainText().contains('Contact Support')),
        findsOneWidget,
      );
    });

    testWidgets('12. LoginSuccessScreen renders "Login Successful" heading and welcome message for Commercial user', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      SharedPreferences.setMockInitialValues({
        'is_domestic_user': false,
        'account_type': 'Commercial',
      });
      final commercialProvider = ProfileProvider();
      await commercialProvider.checkDomesticStatus();

      await tester.pumpWidget(
        createTestApp(
          child: const LoginSuccessScreen(isDomestic: false),
          profileProvider: commercialProvider,
        ),
      );
      await tester.pump(const Duration(seconds: 2));

      // Heading must be "Login Successful"
      expect(find.text('Login Successful'), findsOneWidget);

      // Subtitle
      expect(find.text('You have successfully logged in to your Fixora account.'), findsOneWidget);

      // Card
      expect(find.text('Workspace Ready'), findsOneWidget);
      expect(
        find.text('Access your services, quotes, and active requests.'),
        findsOneWidget,
      );

      // Button and footer
      expect(find.textContaining('Go to Dashboard'), findsOneWidget);
      expect(
        find.byWidgetPredicate((w) =>
            w is RichText && w.text.toPlainText().contains('Contact Support')),
        findsOneWidget,
      );
    });
  });
}
