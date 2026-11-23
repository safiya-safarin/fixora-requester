import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fixora_requester/requester/models/site_visit_model.dart';
import 'package:fixora_requester/requester/providers/site_visit_provider.dart';
import 'package:fixora_requester/requester/repositories/site_visit_repository.dart';
import 'package:fixora_requester/requester/screens/site_visit/site_visit_scheduling_screen.dart';
import 'package:fixora_requester/shared/services/notification_navigation_handler.dart';

class FakeWorkflowSiteVisitRepository implements SiteVisitRepository {
  bool shouldSucceed = true;
  String? errorMessage;
  int submitCount = 0;
  Map<String, dynamic>? lastSubmittedPayload;
  Completer<void>? pendingSubmitCompleter;

  @override
  Future<dynamic> submitVisitingSchedule({
    required String projectRequestId,
    required String visitingDate,
    required String visitingTime,
    String? timeSlot,
    String? notes,
    String? description,
  }) async {
    submitCount++;
    lastSubmittedPayload = {
      'projectRequestId': projectRequestId,
      'visitingDate': visitingDate,
      'visitingTime': visitingTime,
      'timeSlot': timeSlot,
      'notes': notes,
      'description': description,
    };

    if (pendingSubmitCompleter != null) {
      await pendingSubmitCompleter!.future;
    }

    if (shouldSucceed) {
      return {
        'success': true,
        'message': 'Visiting schedule submitted successfully.',
        'data': {
          'projectRequestId': projectRequestId,
          'visitingDate': visitingDate,
          'visitingTime': visitingTime,
          'status': 'Awaiting Provider Confirmation',
        },
      };
    } else {
      throw Exception(errorMessage ?? 'Invalid scheduling parameters');
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('Domestic and Commercial Site Visit Scheduling Workflow Tests', () {
    late FakeWorkflowSiteVisitRepository fakeRepository;
    late SiteVisitProvider siteVisitProvider;

    final domesticVisit = SiteVisitModel(
      projectRequestId: '66e2c94f109b8214f483b102',
      requestNumber: 'FXR-2026-000073',
      serviceName: 'Domestic Electrical Repair',
      providerName: 'Sarah Jenkins',
      location: '12 Baker Street, London NW1 6XE',
    );

    final commercialVisit = SiteVisitModel(
      projectRequestId: '6723a1b2c3d4e5f6a7b8c9d0',
      requestNumber: 'FXR-2026-000088',
      serviceName: 'Industrial HVAC Maintenance',
      providerName: 'Apex Facilities Ltd',
      location: 'Commercial Tower B, Docklands, London E14 5AB',
    );

    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});
      fakeRepository = FakeWorkflowSiteVisitRepository();
      siteVisitProvider = SiteVisitProvider(repository: fakeRepository);
    });

    Widget createTestApp(Widget child, {GlobalKey<NavigatorState>? navKey}) {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider<SiteVisitProvider>.value(value: siteVisitProvider),
        ],
        child: MaterialApp(
          navigatorKey: navKey,
          home: child,
        ),
      );
    }

    testWidgets('1. Domestic workflow: Select valid date and morning time slot, submit schedule, verify success confirmation', (tester) async {
      await tester.pumpWidget(
        createTestApp(
          SiteVisitSchedulingScreen(
            siteVisit: domesticVisit,
            initialDateTime: DateTime(2026, 11, 15, 10, 0), // 10:00 AM morning slot
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Domestic Job details displayed
      expect(find.text('Domestic Electrical Repair'), findsOneWidget);
      expect(find.text('FXR-2026-000073'), findsOneWidget);
      expect(find.text('Sarah Jenkins'), findsOneWidget);
      expect(find.text('12 Baker Street, London NW1 6XE'), findsOneWidget);

      // Verify morning time slot initialized: 10:00 AM
      final state = tester.state<SiteVisitSchedulingScreenState>(find.byType(SiteVisitSchedulingScreen));
      expect(state.selectedHour, equals(10));
      expect(state.selectedMinute, equals(0));
      expect(state.selectedPeriod, equals('AM'));
      expect(state.formattedVisitingTime24h, equals('10:00'));

      // Submit
      final sendBtn = find.text('Send to Requester');
      expect(sendBtn, findsOneWidget);
      await tester.tap(sendBtn);
      await tester.pumpAndSettle();

      // Backend verification
      expect(fakeRepository.submitCount, equals(1));
      expect(fakeRepository.lastSubmittedPayload!['projectRequestId'], equals('66e2c94f109b8214f483b102'));
      expect(fakeRepository.lastSubmittedPayload!['visitingDate'], equals('2026-11-15'));
      expect(fakeRepository.lastSubmittedPayload!['visitingTime'], equals('10:00'));

      // Navigated to Success Screen
      expect(find.text('Date & Time Submitted!'), findsOneWidget);
      expect(find.text('Domestic Electrical Repair'), findsOneWidget);
    });

    testWidgets('2. Domestic workflow: Select afternoon time slot, submit schedule, verify HH:mm 24h serialization', (tester) async {
      await tester.pumpWidget(
        createTestApp(
          SiteVisitSchedulingScreen(
            siteVisit: domesticVisit,
            initialDateTime: DateTime(2026, 11, 15, 14, 30), // 2:30 PM afternoon slot
          ),
        ),
      );
      await tester.pumpAndSettle();

      final state = tester.state<SiteVisitSchedulingScreenState>(find.byType(SiteVisitSchedulingScreen));
      expect(state.selectedHour, equals(2));
      expect(state.selectedMinute, equals(30));
      expect(state.selectedPeriod, equals('PM'));
      expect(state.formattedVisitingTime24h, equals('14:30'));

      await tester.tap(find.text('Send to Requester'));
      await tester.pumpAndSettle();

      expect(fakeRepository.submitCount, equals(1));
      expect(fakeRepository.lastSubmittedPayload!['visitingTime'], equals('14:30'));
      expect(find.text('Date & Time Submitted!'), findsOneWidget);
    });

    testWidgets('3. Commercial workflow: Verify Commercial job and requester details, submit morning slot without Invalid value error', (tester) async {
      await tester.pumpWidget(
        createTestApp(
          SiteVisitSchedulingScreen(
            siteVisit: commercialVisit,
            initialDateTime: DateTime(2026, 11, 20, 9, 30), // 9:30 AM
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Commercial Job details displayed
      expect(find.text('Industrial HVAC Maintenance'), findsOneWidget);
      expect(find.text('FXR-2026-000088'), findsOneWidget);
      expect(find.text('Apex Facilities Ltd'), findsOneWidget);
      expect(find.text('Commercial Tower B, Docklands, London E14 5AB'), findsOneWidget);

      // Verify morning slot: 09:30
      final state = tester.state<SiteVisitSchedulingScreenState>(find.byType(SiteVisitSchedulingScreen));
      expect(state.selectedHour, equals(9));
      expect(state.selectedMinute, equals(30));
      expect(state.selectedPeriod, equals('AM'));
      expect(state.formattedVisitingTime24h, equals('09:30'));

      // Confirm no "Invalid value" error is displayed
      expect(find.textContaining('Invalid value'), findsNothing);

      await tester.tap(find.text('Send to Requester'));
      await tester.pumpAndSettle();

      expect(fakeRepository.submitCount, equals(1));
      expect(fakeRepository.lastSubmittedPayload!['projectRequestId'], equals('6723a1b2c3d4e5f6a7b8c9d0'));
      expect(fakeRepository.lastSubmittedPayload!['visitingDate'], equals('2026-11-20'));
      expect(fakeRepository.lastSubmittedPayload!['visitingTime'], equals('09:30'));
      expect(find.text('Date & Time Submitted!'), findsOneWidget);
    });

    testWidgets('4. Commercial workflow: Select afternoon slot (3:15 PM -> 15:15) and submit with notes', (tester) async {
      await tester.pumpWidget(
        createTestApp(
          SiteVisitSchedulingScreen(
            siteVisit: commercialVisit,
            initialDateTime: DateTime(2026, 11, 20, 15, 15), // 3:15 PM
          ),
        ),
      );
      await tester.pumpAndSettle();

      final state = tester.state<SiteVisitSchedulingScreenState>(find.byType(SiteVisitSchedulingScreen));
      expect(state.selectedHour, equals(3));
      expect(state.selectedMinute, equals(15));
      expect(state.selectedPeriod, equals('PM'));
      expect(state.formattedVisitingTime24h, equals('15:15'));

      await tester.enterText(find.byType(TextField), 'Security badge required at Gate 3.');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Send to Requester'));
      await tester.pumpAndSettle();

      expect(fakeRepository.submitCount, equals(1));
      expect(fakeRepository.lastSubmittedPayload!['visitingTime'], equals('15:15'));
      expect(fakeRepository.lastSubmittedPayload!['description'], equals('Security badge required at Gate 3.'));
      expect(find.text('Date & Time Submitted!'), findsOneWidget);
    });

    testWidgets('5. Generic "Invalid value" backend response is mapped to meaningful error and not displayed raw', (tester) async {
      fakeRepository.shouldSucceed = false;
      fakeRepository.errorMessage = 'Invalid value';

      await tester.pumpWidget(
        createTestApp(
          SiteVisitSchedulingScreen(
            siteVisit: commercialVisit,
            initialDateTime: DateTime(2026, 11, 20, 11, 0),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Send to Requester'));
      await tester.pumpAndSettle();

      // Verify raw generic "Invalid value" is NOT displayed on screen
      expect(find.text('Invalid value'), findsNothing);

      // Verify user-friendly actionable message is shown instead
      expect(find.textContaining('Please select a valid visit date and time.'), findsWidgets);

      // Verify retry is available
      expect(find.text('Retry'), findsOneWidget);
      fakeRepository.shouldSucceed = true;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(fakeRepository.submitCount, equals(2));
      expect(find.text('Date & Time Submitted!'), findsOneWidget);
    });

    testWidgets('6. Past time slot on today disables Send button according to business rules', (tester) async {
      // 2:00 PM today
      final nowTime = DateTime(2026, 11, 20, 14, 0);

      await tester.pumpWidget(
        createTestApp(
          SiteVisitSchedulingScreen(
            siteVisit: commercialVisit,
            initialDateTime: nowTime,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch period to AM (index 0) making it 2:00 AM (past time)
      final pickers = find.byType(CupertinoPicker);
      final periodPicker = pickers.at(2);
      final periodController = (tester.widget(periodPicker) as CupertinoPicker).scrollController!;
      periodController.jumpToItem(0);
      await tester.pumpAndSettle();

      final state = tester.state<SiteVisitSchedulingScreenState>(find.byType(SiteVisitSchedulingScreen));
      expect(state.formattedVisitingTime24h, equals('02:00'));

      // Button is disabled
      final sendBtn = find.text('Send to Requester');
      final elevatedButton = tester.widget<ElevatedButton>(
        find.ancestor(of: sendBtn, matching: find.byType(ElevatedButton)),
      );
      expect(elevatedButton.onPressed, isNull);
    });

    testWidgets('7. Outside operating hours (e.g. 6:30 PM) disables Send button', (tester) async {
      await tester.pumpWidget(
        createTestApp(
          SiteVisitSchedulingScreen(
            siteVisit: commercialVisit,
            initialDateTime: DateTime(2026, 11, 21, 10, 0), // tomorrow
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Change time to 6:30 PM (after 18:00)
      final pickers = find.byType(CupertinoPicker);
      // Hour to 6 (index 5)
      (tester.widget(pickers.at(0)) as CupertinoPicker).scrollController!.jumpToItem(5);
      // Minute to 30 (index 6: 6*5=30)
      (tester.widget(pickers.at(1)) as CupertinoPicker).scrollController!.jumpToItem(6);
      // Period to PM (index 1)
      (tester.widget(pickers.at(2)) as CupertinoPicker).scrollController!.jumpToItem(1);
      await tester.pumpAndSettle();

      final state = tester.state<SiteVisitSchedulingScreenState>(find.byType(SiteVisitSchedulingScreen));
      expect(state.formattedVisitingTime24h, equals('18:30'));

      // Button is disabled
      final sendBtn = find.text('Send to Requester');
      final elevatedButton = tester.widget<ElevatedButton>(
        find.ancestor(of: sendBtn, matching: find.byType(ElevatedButton)),
      );
      expect(elevatedButton.onPressed, isNull);
    });

    testWidgets('8. Repeated button taps during loading state do not initiate duplicate API requests', (tester) async {
      final completer = Completer<void>();
      fakeRepository.pendingSubmitCompleter = completer;

      await tester.pumpWidget(
        createTestApp(
          SiteVisitSchedulingScreen(
            siteVisit: commercialVisit,
            initialDateTime: DateTime(2026, 11, 22, 11, 0),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final sendBtn = find.text('Send to Requester');
      // Tap once
      await tester.tap(sendBtn);
      // Pump to trigger in-flight state
      await tester.pump();

      // Circular progress indicator appears and submitCount is 1
      expect(siteVisitProvider.isSubmitting, isTrue);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Attempt repeated tap while in flight
      await tester.tap(find.byType(ElevatedButton), warnIfMissed: false);
      await tester.pump();

      // Complete the pending request
      completer.complete();
      await tester.pumpAndSettle();

      // Only one submission was dispatched
      expect(fakeRepository.submitCount, equals(1));
      fakeRepository.pendingSubmitCompleter = null;
    });

    testWidgets('9. Commercial RFQ number resolves to MongoDB ObjectId before API submission', (tester) async {
      NotificationNavigationHandler.customProjectResolver = (id) async {
        if (id == 'FXR-2026-000088' || id == 'RFQ-2026-000088') {
          return {
            '_id': '6723a1b2c3d4e5f6a7b8c9d0',
            'rfqNumber': 'FXR-2026-000088',
            'title': 'Industrial HVAC Maintenance',
          };
        }
        return null;
      };

      final unresolvedCommercialVisit = SiteVisitModel(
        projectRequestId: 'FXR-2026-000088',
        requestNumber: 'FXR-2026-000088',
        serviceName: 'Industrial HVAC Maintenance',
        providerName: 'Apex Facilities Ltd',
      );

      await tester.pumpWidget(
        createTestApp(
          SiteVisitSchedulingScreen(
            siteVisit: unresolvedCommercialVisit,
            initialDateTime: DateTime(2026, 11, 22, 10, 0),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Send to Requester'));
      await tester.pumpAndSettle();

      expect(fakeRepository.submitCount, equals(1));
      // Resolved to 24-character hex MongoDB ObjectId
      expect(fakeRepository.lastSubmittedPayload!['projectRequestId'], equals('6723a1b2c3d4e5f6a7b8c9d0'));
      expect(find.text('Date & Time Submitted!'), findsOneWidget);

      NotificationNavigationHandler.customProjectResolver = null;
    });

    test('10. Strict 24-hour time serialization helper correctly converts midnight, noon, and standard hours', () {
      // Midnight 12:00 AM -> 00:00
      expect(SiteVisitModel.formatVisitingTime24h(12, 0, 'AM'), equals('00:00'));
      // Noon 12:00 PM -> 12:00
      expect(SiteVisitModel.formatVisitingTime24h(12, 0, 'PM'), equals('12:00'));
      // 12:30 PM -> 12:30
      expect(SiteVisitModel.formatVisitingTime24h(12, 30, 'PM'), equals('12:30'));
      // 9:00 AM -> 09:00
      expect(SiteVisitModel.formatVisitingTime24h(9, 0, 'AM'), equals('09:00'));
      // 1:15 PM -> 13:15
      expect(SiteVisitModel.formatVisitingTime24h(1, 15, 'PM'), equals('13:15'));
      // 6:00 PM -> 18:00
      expect(SiteVisitModel.formatVisitingTime24h(6, 0, 'PM'), equals('18:00'));
    });

    test('11. Strict Date serialization helper formats to yyyy-MM-dd', () {
      final date = DateTime(2026, 11, 5);
      expect(SiteVisitModel.formatDate(date), equals('2026-11-05'));
    });
  });
}
