import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:fixora_requester/requester/models/rfq_draft.dart';
import 'package:fixora_requester/requester/models/quick_fix_service_model.dart';
import 'package:fixora_requester/requester/providers/schedule_provider.dart';
import 'package:fixora_requester/requester/providers/submit_provider.dart';
import 'package:fixora_requester/requester/providers/profile_provider.dart';
import 'package:fixora_requester/requester/providers/domestic/domestic_payment_provider.dart';
import 'package:fixora_requester/requester/providers/commercial/commercial_payment_provider.dart';
import 'package:fixora_requester/requester/providers/payment_provider.dart';
import 'package:fixora_requester/requester/providers/attachment_upload_provider.dart';
import 'package:fixora_requester/requester/repositories/payment_repository.dart';
import 'package:fixora_requester/requester/services/payment_service.dart';
import 'package:fixora_requester/requester/screens/create_rfq/schedule_priority_screen.dart';
import 'package:fixora_requester/requester/screens/create_rfq/attachments_screen.dart';
import 'package:fixora_requester/requester/screens/create_rfq/rfq_submitted_screen.dart';
import 'package:fixora_requester/requester/screens/payment/choose_payment_method_screen.dart';

class MockScheduleProvider extends ChangeNotifier implements ScheduleProvider {
  String? lastProjectRequestId;
  dynamic lastUpdateRequest;

  @override
  bool get isLoading => false;
  @override
  String? get errorMessage => null;

  @override
  Future<bool> updateSchedule(String projectRequestId, dynamic request) async {
    lastProjectRequestId = projectRequestId;
    lastUpdateRequest = request;
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockSubmitProvider extends ChangeNotifier implements SubmitProvider {
  int submitCallCount = 0;
  String? lastSubmittedProjectId;

  @override
  bool get isLoading => false;
  @override
  bool get isSubmitting => false;
  @override
  String? get errorMessage => null;

  @override
  Future<String?> submitProject(String projectRequestId) async {
    submitCallCount++;
    lastSubmittedProjectId = projectRequestId;
    return 'FX-TEST-12345';
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockProfileProvider extends ChangeNotifier implements ProfileProvider {
  @override
  bool get isDomestic => true;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockAttachmentUploadProvider extends ChangeNotifier implements AttachmentUploadProvider {
  @override
  bool get isLoading => false;
  @override
  double get uploadProgress => 1.0;
  @override
  String? get errorMessage => null;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget buildTestableWidget({
    required Widget child,
    MockScheduleProvider? scheduleProvider,
    MockSubmitProvider? submitProvider,
  }) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ScheduleProvider>(
          create: (_) => scheduleProvider ?? MockScheduleProvider(),
        ),
        ChangeNotifierProvider<SubmitProvider>(
          create: (_) => submitProvider ?? MockSubmitProvider(),
        ),
        ChangeNotifierProvider<ProfileProvider>(
          create: (_) => MockProfileProvider(),
        ),
        ChangeNotifierProvider<AttachmentUploadProvider>(
          create: (_) => MockAttachmentUploadProvider(),
        ),
        ChangeNotifierProvider<PaymentProvider>(
          create: (_) => PaymentProvider(PaymentRepository(PaymentService())),
        ),
        ChangeNotifierProvider<DomesticPaymentProvider>(
          create: (_) => DomesticPaymentProvider(),
        ),
        ChangeNotifierProvider<CommercialPaymentProvider>(
          create: (_) => CommercialPaymentProvider(),
        ),
      ],
      child: MaterialApp(
        home: child,
      ),
    );
  }

  RfqDraft createQuickFixDraft() {
    return RfqDraft()
      ..isQuickFix = true
      ..projectRequestId = 'req_qf_test_001'
      ..quickFixSubtotal = 120.0
      ..serviceDate = DateTime(2026, 8, 15)
      ..serviceTime = '10:00 AM'
      ..canBeRescheduled = true
      ..estimatedDuration = 'Half Day'
      ..selectedQuickFixServices = [
        const QuickFixSelectedItem(
          id: 'srv_tap',
          name: 'Tap Replacement',
          fixedUnitPrice: 60.0,
          pricingUnit: 'per tap',
          currency: 'GBP',
          quantity: 2,
        ),
      ];
  }

  group('Quick Fix Schedule and Dedicated Payment Flow Tests', () {
    testWidgets('1. SchedulePriorityScreen has NO Payment Gateway section', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final draft = createQuickFixDraft();

      await tester.pumpWidget(
        buildTestableWidget(child: SchedulePriorityScreen(draft: draft)),
      );
      await tester.pumpAndSettle();

      // Schedule Priority screen content exists
      expect(find.text('Preferred Service Date'), findsOneWidget);
      expect(find.text('Schedule Flexibility'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);

      // Verify NO Payment Gateway section on Schedule screen
      expect(find.byKey(const ValueKey('quick_fix_payment_gateway_section')), findsNothing);
      expect(find.text('Payment Gateway'), findsNothing);
      expect(find.text('Secure 256-bit encrypted checkout'), findsNothing);
      expect(find.text('QUICK FIX SUMMARY'), findsNothing);
      expect(find.text('Total Amount Due'), findsNothing);
    });

    testWidgets('2. AttachmentsScreen has NO Payment Gateway section and button says Continue', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final draft = createQuickFixDraft();

      await tester.pumpWidget(
        buildTestableWidget(child: AttachmentsScreen(draft: draft)),
      );
      await tester.pumpAndSettle();

      // Attachments screen content exists
      expect(find.text('Supporting Documents'), findsOneWidget);
      expect(find.text('Site Photos'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);

      // Verify NO Payment Gateway section on Attachments screen
      expect(find.byKey(const ValueKey('quick_fix_payment_gateway_section')), findsNothing);
      expect(find.text('Payment Gateway'), findsNothing);
      expect(find.text('Pay £120 & Confirm Booking'), findsNothing);
    });

    testWidgets('3. Continue button on Schedule screen navigates to dedicated ChoosePaymentMethodScreen for Quick Fix', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final mockSchedule = MockScheduleProvider();
      final draft = createQuickFixDraft();

      await tester.pumpWidget(
        buildTestableWidget(
          scheduleProvider: mockSchedule,
          child: SchedulePriorityScreen(draft: draft),
        ),
      );
      await tester.pumpAndSettle();

      final continueBtn = find.text('Continue');
      await tester.ensureVisible(continueBtn);
      await tester.tap(continueBtn);
      await tester.pumpAndSettle();

      // Schedule update API was called
      expect(mockSchedule.lastProjectRequestId, 'req_qf_test_001');

      // Schedule details preserved in draft
      expect(draft.serviceDate, isNotNull);
      expect(draft.serviceTime, isNotNull);

      // Navigated to dedicated ChoosePaymentMethodScreen
      expect(find.byType(ChoosePaymentMethodScreen), findsOneWidget);
      expect(find.byType(AttachmentsScreen), findsNothing);

      // Dedicated payment screen displays exactly ONE single Payment Gateway section
      expect(find.byKey(const ValueKey('quick_fix_payment_gateway_section')), findsOneWidget);
      expect(find.text('Payment Gateway'), findsOneWidget);
      expect(find.text('QUICK FIX SUMMARY'), findsOneWidget);
      expect(find.text('Tap Replacement × 2'), findsOneWidget);
      expect(find.text('Total Amount Due'), findsOneWidget);
      expect(find.text('£120'), findsWidgets);
      expect(find.text('Fixora Escrow Guarantee: Payment is released to provider only after you confirm service satisfaction.'), findsOneWidget);
      expect(find.text('Pay £120 & Confirm Booking'), findsOneWidget);
    });

    testWidgets('4. Successful payment on ChoosePaymentMethodScreen finalizes submission and navigates to RfqSubmittedScreen', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final mockSubmit = MockSubmitProvider();
      final draft = createQuickFixDraft();

      await tester.pumpWidget(
        buildTestableWidget(
          submitProvider: mockSubmit,
          child: ChoosePaymentMethodScreen(
            proposalId: draft.projectRequestId!,
            requiresAdvancePayment: false,
            draft: draft,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Enter card details if new card
      final cardField = find.widgetWithText(TextField, '4242 •••• •••• 4242');
      if (cardField.evaluate().isNotEmpty) {
        await tester.enterText(find.widgetWithText(TextField, 'Cardholder Name'), 'Jane Doe');
        await tester.enterText(cardField, '4242424242424242');
        await tester.enterText(find.widgetWithText(TextField, 'Expiry Date'), '12/28');
        await tester.enterText(find.widgetWithText(TextField, 'CVV'), '123');
        await tester.pump();
      }

      // Tap Pay button
      final payBtn = find.text('Pay £120 & Confirm Booking');
      await tester.ensureVisible(payBtn);
      await tester.tap(payBtn);
      await tester.pumpAndSettle();

      // Project was submitted via SubmitProvider
      expect(mockSubmit.submitCallCount, 1);
      expect(mockSubmit.lastSubmittedProjectId, 'req_qf_test_001');
      expect(draft.requestNumber, 'FX-TEST-12345');

      // Navigated to RfqSubmittedScreen confirmation
      expect(find.byType(RfqSubmittedScreen), findsOneWidget);
      expect(find.text('Job Submitted Successfully'), findsOneWidget);
      expect(find.text('FX-TEST-12345'), findsOneWidget);
    });

    testWidgets('5. Canceling payment pops back to Schedule screen preserving selected schedule details', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final mockSchedule = MockScheduleProvider();
      final draft = createQuickFixDraft();

      await tester.pumpWidget(
        buildTestableWidget(
          scheduleProvider: mockSchedule,
          child: SchedulePriorityScreen(draft: draft),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Continue to navigate to payment
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.byType(ChoosePaymentMethodScreen), findsOneWidget);

      // Tap Cancel Payment
      final cancelBtn = find.text('Cancel Payment');
      await tester.ensureVisible(cancelBtn);
      await tester.tap(cancelBtn);
      await tester.pumpAndSettle();

      // Returned back to SchedulePriorityScreen
      expect(find.byType(SchedulePriorityScreen), findsOneWidget);
      expect(find.byType(ChoosePaymentMethodScreen), findsNothing);

      // Schedule fields remain intact
      expect(draft.serviceTime, '10:00 AM');
      expect(draft.canBeRescheduled, isTrue);
      expect(draft.estimatedDuration, 'Half Day');
    });

    testWidgets('6. Standard RFQ (!isQuickFix) still navigates from Schedule screen to AttachmentsScreen', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final mockSchedule = MockScheduleProvider();
      final standardDraft = RfqDraft()
        ..isQuickFix = false
        ..projectRequestId = 'req_standard_001'
        ..serviceDate = DateTime(2026, 8, 15)
        ..serviceTime = '10:00 AM';

      await tester.pumpWidget(
        buildTestableWidget(
          scheduleProvider: mockSchedule,
          child: SchedulePriorityScreen(draft: standardDraft),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Continue
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      // Standard RFQ navigates to AttachmentsScreen (Step 5 of 6)
      expect(find.byType(AttachmentsScreen), findsOneWidget);
      expect(find.byType(ChoosePaymentMethodScreen), findsNothing);
    });
  });
}

