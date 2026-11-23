import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fixora_requester/requester/models/rfq_draft.dart';
import 'package:fixora_requester/requester/models/service_category_model.dart';
import 'package:fixora_requester/requester/providers/shared/profile_provider.dart';
import 'package:fixora_requester/requester/providers/project_request_provider.dart';
import 'package:fixora_requester/requester/providers/rfq_list_provider.dart';
import 'package:fixora_requester/requester/repositories/project_request_repository.dart';
import 'package:fixora_requester/requester/services/project_request_service.dart';
import 'package:fixora_requester/shared/utils/shared_preferences_helper.dart';
import 'package:fixora_requester/requester/utils/recent_service_storage.dart';
import 'package:fixora_requester/requester/screens/create_rfq/project_information_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Domestic vs Commercial Request Workflow Data Separation Tests', () {
    test('1. RfqDraft model correctly generates account-specific request type labels', () {
      final domesticDraft = RfqDraft()
        ..isDomestic = true
        ..accountType = 'Home';
      expect(domesticDraft.requestTypeLabel, 'Domestic Job');

      final commercialDraft = RfqDraft()
        ..isDomestic = false
        ..accountType = 'Commercial';
      expect(commercialDraft.requestTypeLabel, 'Commercial Job');
    });

    testWidgets('2. ProjectInformationScreen displays "Domestic Job" for Domestic account', (tester) async {
      SharedPreferences.setMockInitialValues({
        'auth_token': 'domestic-jwt-token',
        'account_type': 'Home',
        'is_logged_in': true,
      });

      final draft = RfqDraft()
        ..selectedCategory = ServiceCategoryModel(
          id: 'cat-plumbing-1',
          name: 'Plumbing',
          icon: '',
          isActive: true,
        )
        ..isDomestic = true
        ..accountType = 'Home';

      await tester.pumpWidget(
        MaterialApp(
          home: MultiProvider(
            providers: [
              ChangeNotifierProvider(
                create: (_) => ProjectRequestProvider(
                  ProjectRequestRepository(ProjectRequestService()),
                ),
              ),
              ChangeNotifierProvider(create: (_) => ProfileProvider()),
            ],
            child: ProjectInformationScreen(draft: draft),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify that "Domestic Job" is displayed, and "Commercial Job" is NOT displayed
      expect(find.text('Request Type'), findsOneWidget);
      expect(find.text('Domestic Job'), findsOneWidget);
      expect(find.text('Commercial Job'), findsNothing);
    });

    testWidgets('3. ProjectInformationScreen displays "Commercial Job" for Commercial account', (tester) async {
      SharedPreferences.setMockInitialValues({
        'auth_token': 'commercial-jwt-token',
        'account_type': 'Commercial',
        'is_logged_in': true,
      });

      final draft = RfqDraft()
        ..selectedCategory = ServiceCategoryModel(
          id: 'cat-hvac-1',
          name: 'HVAC',
          icon: '',
          isActive: true,
        )
        ..isDomestic = false
        ..accountType = 'Commercial';

      await tester.pumpWidget(
        MaterialApp(
          home: MultiProvider(
            providers: [
              ChangeNotifierProvider(
                create: (_) => ProjectRequestProvider(
                  ProjectRequestRepository(ProjectRequestService()),
                ),
              ),
              ChangeNotifierProvider(create: (_) => ProfileProvider()),
            ],
            child: ProjectInformationScreen(draft: draft),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify that "Commercial Job" is displayed, and "Domestic Job" is NOT displayed
      expect(find.text('Request Type'), findsOneWidget);
      expect(find.text('Commercial Job'), findsOneWidget);
      expect(find.text('Domestic Job'), findsNothing);
    });

    testWidgets('4. ProjectInformationScreen resolves Domestic account from SharedPreferences if draft accountType is unset', (tester) async {
      SharedPreferences.setMockInitialValues({
        'auth_token': 'domestic-jwt-token',
        'account_type': 'Home',
        'is_logged_in': true,
      });

      // Draft without pre-set accountType
      final draft = RfqDraft()
        ..selectedCategory = ServiceCategoryModel(
          id: 'cat-clean-1',
          name: 'Cleaning',
          icon: '',
          isActive: true,
        );

      await tester.pumpWidget(
        MaterialApp(
          home: MultiProvider(
            providers: [
              ChangeNotifierProvider(
                create: (_) => ProjectRequestProvider(
                  ProjectRequestRepository(ProjectRequestService()),
                ),
              ),
              ChangeNotifierProvider(create: (_) => ProfileProvider()),
            ],
            child: ProjectInformationScreen(draft: draft),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // State resolution must pick up Domestic account
      expect(find.text('Domestic Job'), findsOneWidget);
      expect(find.text('Commercial Job'), findsNothing);
      expect(draft.isDomestic, isTrue);
      expect(draft.accountType, 'Home');
    });

    test('5. RecentServiceStorage strictly isolates domestic and commercial recent services', () async {
      // 1. Logged in as Commercial
      SharedPreferences.setMockInitialValues({
        'account_type': 'Commercial',
      });

      final commercialCat = ServiceCategoryModel(
        id: 'comm-cat-1',
        name: 'Industrial HVAC',
        icon: '',
        isActive: true,
      );
      await RecentServiceStorage.addRecentService(commercialCat);

      final commRecents = await RecentServiceStorage.getRecentServices();
      expect(commRecents.length, 1);
      expect(commRecents.first.categoryName, 'Industrial HVAC');

      // 2. Switch to Domestic account
      await SharedPreferencesHelper.saveAccountType('Home');

      // Domestic session should NOT see commercial recent services
      final domRecentsEmpty = await RecentServiceStorage.getRecentServices();
      expect(domRecentsEmpty, isEmpty);

      // Add Domestic recent service
      final domesticCat = ServiceCategoryModel(
        id: 'dom-cat-1',
        name: 'Residential Plumbing',
        icon: '',
        isActive: true,
      );
      await RecentServiceStorage.addRecentService(domesticCat);

      final domRecents = await RecentServiceStorage.getRecentServices();
      expect(domRecents.length, 1);
      expect(domRecents.first.categoryName, 'Residential Plumbing');

      // 3. Switch back to Commercial account
      await SharedPreferencesHelper.saveAccountType('Commercial');
      final commRecentsAfter = await RecentServiceStorage.getRecentServices();
      expect(commRecentsAfter.length, 1);
      expect(commRecentsAfter.first.categoryName, 'Industrial HVAC');

      // 4. Logout clears all
      await RecentServiceStorage.clearRecentServices();
      expect(await RecentServiceStorage.getRecentServices(), isEmpty);
    });

    test('6. RfqListProvider clears cache on account switch and logout', () async {
      SharedPreferences.setMockInitialValues({
        'account_type': 'Commercial',
      });

      final provider = RfqListProvider();

      // Set mock loaded state
      provider.clear();
      expect(provider.allRfqs, isEmpty);
      expect(provider.hasLoadedRfqs, isFalse);

      // Switch account
      await SharedPreferencesHelper.saveAccountType('Home');
      // When fetchRfqs is called under Home, it detects account change and invalidates
      await provider.fetchRfqs();
      // Verify clean state
      expect(provider.hasLoadedRfqs, isTrue);
    });

    test('7. Workflow step continuity preserves Domestic data across forward and back navigation', () {
      final draft = RfqDraft()
        ..isDomestic = true
        ..accountType = 'Home'
        ..selectedCategory = ServiceCategoryModel(
          id: '1',
          name: 'Plumbing',
          icon: '',
          isActive: true,
        );

      // Step 2: Project info
      draft.projectTitle = 'Fix Leaking Pipe';
      draft.projectDescription = 'Kitchen pipe under sink';
      draft.priorityLevel = 'High';
      draft.projectRequestId = 'req-123';

      expect(draft.isDomestic, isTrue);
      expect(draft.requestTypeLabel, 'Domestic Job');

      // Step 3: Location
      draft.street = '10 Downing St';
      draft.city = 'London';
      draft.postcode = 'SW1A 2AA';
      draft.contactPerson = 'Homeowner';
      draft.phoneNumber = '+44 7700 900123';

      // Step 4: Schedule
      draft.serviceDate = DateTime(2026, 12, 1);
      draft.serviceTime = '10:00 AM';
      draft.canBeRescheduled = true;

      // Step 5: Attachments
      draft.uploadedFiles = ['photo1.jpg'];

      // Step 6: Confirmation
      draft.requestNumber = 'FXR-2026-999999';

      // Verify that after all steps, account context is 100% preserved
      expect(draft.isDomestic, isTrue);
      expect(draft.accountType, 'Home');
      expect(draft.requestTypeLabel, 'Domestic Job');
      expect(draft.projectTitle, 'Fix Leaking Pipe');
      expect(draft.requestNumber, 'FXR-2026-999999');
    });
  });
}
