import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fixora_requester/requester/models/quick_fix_service_model.dart';
import 'package:fixora_requester/requester/models/rfq_draft.dart';
import 'package:fixora_requester/requester/screens/create_rfq/service_location_screen.dart';
import 'package:fixora_requester/requester/screens/create_rfq/schedule_priority_screen.dart';
import 'package:fixora_requester/requester/screens/create_rfq/attachments_screen.dart';
import 'package:fixora_requester/requester/screens/create_rfq/rfq_submitted_screen.dart';
import 'package:fixora_requester/requester/widgets/create_rfq/rfq_continue_button_widget.dart';
import 'package:fixora_requester/requester/widgets/create_rfq/rfq_custom_textfield_widget.dart';
import 'package:fixora_requester/shared/widgets/international_phone_field_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'quick_fix_service_integration_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Quick Fix Request ID Lifecycle & Workflow Reuse Unit/Widget Tests', () {
    testWidgets(
      'Step 1 & 2: Selection API returns projectRequestId == null -> reuses ProjectRequestProvider to create request with real backend ID',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeRepo = FakeQuickFixRepository();
        fakeRepo.returnServices = [
          const QuickFixServiceModel(
            id: 'backend_srv_leak',
            name: 'Pipe Leak Repair',
            fixedUnitPrice: 45.0,
            pricingUnit: 'per fix',
            currency: 'GBP',
          ),
        ];

        // Selection API returns projectRequestId: null and quickFixSelectionDraftId
        fakeRepo.customSubmitResponse = {
          'success': true,
          'message': 'Quick Fix selection saved.',
          'data': {
            'quickFixSelectionDraftId': '6ae1c30012a5ff34f13f77cf',
            'projectRequestId': null,
            'status': 'active',
            'items': [
              {'serviceId': 'backend_srv_leak', 'quantity': 1}
            ],
            'subtotal': 45.0,
            'currency': 'GBP',
          },
        };

        final mockProjectProvider = MockProjectRequestProvider();
        mockProjectProvider.mockProjectRequestId = '6ae1c30112a5ff34f13f77d2';

        await tester.pumpWidget(
          createTestableCreateRfqWidget(
            quickFixRepo: fakeRepo,
            projectRequestProvider: mockProjectProvider,
          ),
        );
        await tester.pumpAndSettle();

        // Expand dropdown and add item
        await tester.tap(find.text('Quick Fix & Minor\nMaintenance'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('+ Add'));
        await tester.pumpAndSettle();

        // Tap Continue
        final continueBtn = find.text('Continue');
        await tester.ensureVisible(continueBtn);
        await tester.tap(continueBtn);
        await tester.pumpAndSettle();

        // 1. Selection endpoint was called
        expect(fakeRepo.submitCallCount, 1);
        expect(fakeRepo.lastSubmittedItems?.first['serviceId'], 'backend_srv_leak');

        // 2. Project request creation was invoked reusing normal RFQ creation flow
        expect(mockProjectProvider.submitRequestCallCount, 1);
        final submittedReq = mockProjectProvider.lastSubmittedProjectRequest!;
        expect(submittedReq.isQuickFix, isTrue);
        expect(submittedReq.quickFixSelectionDraftId, '6ae1c30012a5ff34f13f77cf');
        expect(submittedReq.quickFixSubtotal, 45.0);
        expect(submittedReq.priority, 'High');

        // 3. Navigates to ServiceLocationScreen with the real backend ID (NOT QF-...)
        expect(find.byType(ServiceLocationScreen), findsOneWidget);
        final locScreen = tester.widget<ServiceLocationScreen>(find.byType(ServiceLocationScreen));
        expect(locScreen.draft.projectRequestId, '6ae1c30112a5ff34f13f77d2');
        expect(locScreen.draft.projectRequestId!.startsWith('QF-'), isFalse);
      },
    );

    testWidgets(
      'Step 2: If project request creation fails, workflow stops with error and blocks navigation without fake ID',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeRepo = FakeQuickFixRepository();
        fakeRepo.returnServices = [
          const QuickFixServiceModel(
            id: 'backend_srv_leak',
            name: 'Pipe Leak Repair',
            fixedUnitPrice: 45.0,
            pricingUnit: 'per fix',
            currency: 'GBP',
          ),
        ];

        final mockProjectProvider = MockProjectRequestProvider();
        mockProjectProvider.shouldFailSubmitRequest = true;
        mockProjectProvider.submitRequestErrorMessage = 'Failed to create project request on backend.';

        await tester.pumpWidget(
          createTestableCreateRfqWidget(
            quickFixRepo: fakeRepo,
            projectRequestProvider: mockProjectProvider,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Quick Fix & Minor\nMaintenance'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('+ Add'));
        await tester.pumpAndSettle();

        final continueBtn = find.text('Continue');
        await tester.ensureVisible(continueBtn);
        await tester.tap(continueBtn);
        await tester.pumpAndSettle();

        // Does not navigate to ServiceLocationScreen
        expect(find.byType(ServiceLocationScreen), findsNothing);
        // Error SnackBar is shown
        expect(find.text('Failed to create project request on backend.'), findsOneWidget);
      },
    );

    testWidgets(
      'Step 3 & 4: ServiceLocationScreen updateServiceLocation failure stops navigation and preserves draft',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final mockProjectProvider = MockProjectRequestProvider();
        mockProjectProvider.shouldFailLocation = true;
        mockProjectProvider.locationErrorMessage = 'Failed to save location to backend';

        final draft = RfqDraft()
          ..projectRequestId = '6ae1c30112a5ff34f13f77d2'
          ..isQuickFix = true
          ..siteName = 'London Office'
          ..accessInstructions = 'Ring security buzzer'
          ..quickFixSubtotal = 45.0;

        await tester.pumpWidget(
          createTestableCreateRfqWidget(
            quickFixRepo: FakeQuickFixRepository(),
            projectRequestProvider: mockProjectProvider,
            home: ServiceLocationScreen(draft: draft),
          ),
        );
        await tester.pumpAndSettle();

        final locationState = tester.state<ServiceLocationScreenState>(find.byType(ServiceLocationScreen));
        locationState.setCoordinatesForTesting(51.5074, -0.1278);

        final siteField = find.widgetWithText(RfqCustomTextFieldWidget, 'e.g. Tesco Distribution Centre');
        await tester.ensureVisible(siteField);
        await tester.enterText(siteField, 'Fixora Main Building');
        await tester.pump();

        final postcodeField = find.widgetWithText(RfqCustomTextFieldWidget, 'e.g. SW1A 1AA');
        await tester.ensureVisible(postcodeField);
        await tester.enterText(postcodeField, 'SW1A 1AA');
        await tester.pump(const Duration(milliseconds: 800));
        await tester.pumpAndSettle();

        final streetField = find.widgetWithText(RfqCustomTextFieldWidget, 'Enter street address');
        await tester.ensureVisible(streetField);
        await tester.enterText(streetField, '10 Downing Street');
        await tester.pump();

        final cityField = find.widgetWithText(RfqCustomTextFieldWidget, 'Enter city');
        await tester.ensureVisible(cityField);
        await tester.enterText(cityField, 'London');
        await tester.pump();

        final stateField = find.widgetWithText(RfqCustomTextFieldWidget, 'Enter state / region');
        await tester.ensureVisible(stateField);
        await tester.enterText(stateField, 'Greater London');
        await tester.pump();

        final contactField = find.widgetWithText(RfqCustomTextFieldWidget, 'Full name');
        await tester.ensureVisible(contactField);
        await tester.enterText(contactField, 'Jane Doe');
        await tester.pump();

        final phoneField = find.descendant(
          of: find.byType(InternationalPhoneFieldWidget),
          matching: find.byType(TextFormField),
        );
        await tester.ensureVisible(phoneField);
        await tester.enterText(phoneField, '07123456789');
        await tester.pump();

        final instructionsField = find.widgetWithText(
          RfqCustomTextFieldWidget,
          'e.g. Security gate, visitor pass, parking instructions, loading dock information, access timings etc.',
        );
        await tester.ensureVisible(instructionsField);
        await tester.enterText(instructionsField, 'Check in with security');
        await tester.pump();

        final continueBtn = find.byType(RfqContinueButtonWidget);
        await tester.ensureVisible(continueBtn);
        await tester.tap(continueBtn);
        await tester.pumpAndSettle();

        // API called with real backend request ID
        expect(mockProjectProvider.lastProjectRequestId, '6ae1c30112a5ff34f13f77d2');

        // Navigation to SchedulePriorityScreen is blocked
        expect(find.byType(SchedulePriorityScreen), findsNothing);
        expect(find.byType(ServiceLocationScreen), findsOneWidget);
        expect(find.text('Failed to save location to backend'), findsOneWidget);
        expect(draft.isQuickFix, isTrue);
        expect(draft.quickFixSubtotal, 45.0);
      },
    );

    testWidgets(
      'Step 4 & 5: AttachmentsScreen submitProject failure stops workflow with error and does NOT navigate or generate fake requestNumber',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final mockSubmitProvider = MockSubmitProvider();
        mockSubmitProvider.shouldFail = true;

        final draft = RfqDraft()
          ..projectRequestId = '6ae1c30112a5ff34f13f77d2'
          ..isQuickFix = true
          ..projectTitle = 'Quick Fix & Minor Maintenance';

        await tester.pumpWidget(
          createTestableCreateRfqWidget(
            quickFixRepo: FakeQuickFixRepository(),
            submitProvider: mockSubmitProvider,
            home: AttachmentsScreen(draft: draft),
          ),
        );
        await tester.pumpAndSettle();

        final continueBtn = find.text('Continue');
        await tester.ensureVisible(continueBtn);
        await tester.tap(continueBtn);
        await tester.pumpAndSettle();

        // Called submitProject with real backend request ID
        expect(mockSubmitProvider.submitCallCount, 1);
        expect(mockSubmitProvider.lastSubmittedProjectId, '6ae1c30112a5ff34f13f77d2');

        // Does NOT navigate to RfqSubmittedScreen
        expect(find.byType(RfqSubmittedScreen), findsNothing);
        expect(find.byType(AttachmentsScreen), findsOneWidget);
        // Error displayed
        expect(find.text('Submission error'), findsOneWidget);
        // No fake request number generated
        expect(draft.requestNumber, isNull);
      },
    );
  });
}
