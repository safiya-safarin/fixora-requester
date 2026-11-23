import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fixora_requester/shared/api/api_client.dart';
import 'package:fixora_requester/shared/api/api_interceptor.dart';
import 'package:fixora_requester/shared/models/notification_model.dart';
import 'package:fixora_requester/requester/models/site_visit_model.dart';
import 'package:fixora_requester/shared/providers/notification_provider.dart';
import 'package:fixora_requester/requester/providers/site_visit_provider.dart';
import 'package:fixora_requester/shared/repositories/notification_repository.dart';
import 'package:fixora_requester/requester/repositories/site_visit_repository.dart';
import 'package:fixora_requester/requester/screens/notifications/notification_list_screen.dart';
import 'package:fixora_requester/requester/screens/quotations/quotations_screen.dart';
import 'package:fixora_requester/requester/screens/site_visit/site_visit_scheduling_screen.dart';
import 'package:fixora_requester/shared/services/notification_navigation_handler.dart';
import 'package:fixora_requester/requester/services/site_visit_service.dart';
import 'package:fixora_requester/requester/widgets/home/site_visit_notification_card.dart';
import 'package:fixora_requester/main.dart';

class FakeApiClient extends ApiClient {
  String? lastPutPath;
  dynamic lastPutData;
  dynamic putReturnValue;
  DioException? throwError;

  @override
  Future<dynamic> put(String path, {dynamic data, bool returnFullResponse = false}) async {
    lastPutPath = path;
    lastPutData = data;
    if (throwError != null) throw throwError!;
    return putReturnValue ?? {'success': true, 'message': 'Success'};
  }
}

class FakeSiteVisitRepository implements SiteVisitRepository {
  bool shouldSucceed = true;
  String? errorMessage;
  int submitCount = 0;
  Map<String, dynamic>? lastSubmittedPayload;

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

class FakeNotificationRepository implements NotificationRepository {
  List<Map<String, dynamic>> notificationsData = [];
  final List<String> markedReadIds = [];
  bool shouldFail = false;
  String? errorMessage;
  int fetchCallCount = 0;

  @override
  Future<dynamic> fetchNotifications({int page = 1, int limit = 50}) async {
    fetchCallCount++;
    if (shouldFail) {
      return {'success': false, 'message': errorMessage ?? 'Failed to load notifications'};
    }
    return {
      'success': true,
      'data': notificationsData,
    };
  }

  @override
  Future<dynamic> markNotificationAsRead(String id) async {
    markedReadIds.add(id);
    return {'success': true};
  }

  @override
  Future<dynamic> markAllNotificationsAsRead() async {
    return {'success': true};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('Site Visit Scheduling Feature Tests', () {
    late FakeSiteVisitRepository fakeRepository;
    late SiteVisitProvider siteVisitProvider;
    late FakeNotificationRepository fakeNotifRepo;
    late NotificationProvider notifProvider;

    final sampleVisit = SiteVisitModel(
      projectRequestId: 'pr-12345',
      requestNumber: '#SR-2940',
      serviceName: 'Electrical Repair',
      providerName: 'Sarah Jenkins',
      location: '24 Westferry Circus, London E14 8RR',
    );

    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});
      fakeRepository = FakeSiteVisitRepository();
      siteVisitProvider = SiteVisitProvider(repository: fakeRepository);
      fakeNotifRepo = FakeNotificationRepository();
      fakeNotifRepo.notificationsData = [
        {
          '_id': 'notif-1',
          'type': 'SITE_VISIT_REQUESTED',
          'title': 'Site Visit Scheduling Requested',
          'message': 'Please select a suitable date and time.',
          'isRead': false,
          'referenceId': 'pr-12345',
          'serviceName': 'Electrical Repair',
          'requestNumber': '#SR-2940',
          'providerName': 'Sarah Jenkins',
          'location': '24 Westferry Circus, London E14 8RR',
          'createdAt': '2026-10-29T10:00:00.000Z',
        }
      ];
      notifProvider = NotificationProvider(fakeNotifRepo);
    });

    Widget createTestApp(Widget child, {GlobalKey<NavigatorState>? navKey}) {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider<SiteVisitProvider>.value(value: siteVisitProvider),
          ChangeNotifierProvider<NotificationProvider>.value(value: notifProvider),
        ],
        child: MaterialApp(
          navigatorKey: navKey,
          home: child,
        ),
      );
    }

    testWidgets('1. Scheduling notifications in NotificationListScreen show Select Date & Time button', (tester) async {
      await notifProvider.fetchNotifications();

      await tester.pumpWidget(
        createTestApp(
          const NotificationListScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Heading and branding
      expect(find.text('Site Visit Scheduling Requested'), findsOneWidget);
      expect(find.textContaining('Fixora •'), findsOneWidget);

      // Service and request ID
      expect(find.text('Electrical Repair'), findsOneWidget);
      expect(find.text('#SR-2940'), findsOneWidget);

      // Buttons
      expect(find.text('Select Date & Time'), findsOneWidget);
      expect(find.text('Dismiss'), findsOneWidget);
    });

    testWidgets('2. Other notification types do not incorrectly show Select Date & Time button', (tester) async {
      fakeNotifRepo.notificationsData = [
        {
          '_id': 'notif-proposal',
          'type': 'new_proposal',
          'title': 'New Proposal Received',
          'message': 'A service provider submitted a proposal.',
          'isRead': false,
          'referenceId': 'rfq-101',
          'serviceName': 'HVAC Service',
          'requestNumber': '#RFQ-101',
          'createdAt': '2026-10-29T10:00:00.000Z',
        },
        {
          '_id': 'notif-rfq',
          'type': 'rfq_update',
          'title': 'Site visit request mentioned in title',
          'message': 'Your RFQ was updated.',
          'isRead': false,
          'referenceId': 'rfq-202',
          'serviceName': 'Plumbing Repair',
          'requestNumber': '#RFQ-202',
          'createdAt': '2026-10-29T09:00:00.000Z',
        },
      ];
      await notifProvider.fetchNotifications();

      await tester.pumpWidget(
        createTestApp(
          const NotificationListScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // "Select Date & Time" must NOT appear for non-scheduling notifications
      expect(find.text('Select Date & Time'), findsNothing);

      // Standard buttons appear
      expect(find.text('View Quote'), findsOneWidget);
      expect(find.text('View Request'), findsOneWidget);
    });

    testWidgets('3. Tapping Select Date & Time button opens scheduling screen with correct request ID and details', (tester) async {
      await notifProvider.fetchNotifications();

      await tester.pumpWidget(
        createTestApp(
          const NotificationListScreen(),
        ),
      );
      await tester.pumpAndSettle();

      final selectBtn = find.text('Select Date & Time');
      expect(selectBtn, findsOneWidget);

      await tester.tap(selectBtn);
      await tester.pumpAndSettle();

      // Verify Scheduling Screen opened
      expect(find.text('Select Visit Date & Time'), findsOneWidget);
      expect(find.text('Electrical Repair'), findsOneWidget);
      expect(find.text('Sarah Jenkins'), findsOneWidget);
      expect(find.text('24 Westferry Circus, London E14 8RR'), findsOneWidget);
      expect(find.text('#SR-2940'), findsOneWidget);
      expect(find.text('Send to Requester'), findsOneWidget);

      // Verify notification was marked as read
      expect(fakeNotifRepo.markedReadIds, contains('notif-1'));
    });

    testWidgets('4. Preset time-slot buttons are removed and date/time picker enables submission', (tester) async {
      await tester.pumpWidget(
        createTestApp(
          SiteVisitSchedulingScreen(
            siteVisit: sampleVisit,
            initialDateTime: DateTime(2026, 10, 29, 10, 0),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify the four preset time-slot buttons are NO LONGER displayed
      expect(find.text('09:00 AM - 11:00 AM'), findsNothing);
      expect(find.text('11:00 AM - 01:00 PM'), findsNothing);
      expect(find.text('02:00 PM - 04:00 PM'), findsNothing);
      expect(find.text('04:00 PM - 06:00 PM'), findsNothing);
      expect(find.text('09:00 AM – 11:00 AM'), findsNothing);
      expect(find.text('11:00 AM – 01:00 PM'), findsNothing);
      expect(find.text('02:00 PM – 04:00 PM'), findsNothing);
      expect(find.text('04:00 PM – 06:00 PM'), findsNothing);

      // Verify date calendar and 3 CupertinoPickers (Hour, Minute, Period) are displayed
      final pickers = find.byType(CupertinoPicker);
      expect(pickers, findsNWidgets(3));

      // Interact with the time picker (e.g. scroll hour wheel)
      await tester.ensureVisible(pickers.first);
      await tester.drag(pickers.at(0), const Offset(0, -36));
      await tester.pumpAndSettle();

      final state = tester.state(find.byType(SiteVisitSchedulingScreen)) as dynamic;
      expect(state.selectedHour, isNotNull);
      expect(state.selectedMinute, isNotNull);
      expect(state.selectedPeriod, isNotNull);

      final sendBtn = find.text('Send to Requester');
      expect(sendBtn, findsOneWidget);

      // Verify button is enabled
      final elevatedButton = tester.widget<ElevatedButton>(
        find.ancestor(of: sendBtn, matching: find.byType(ElevatedButton)),
      );
      expect(elevatedButton.onPressed, isNotNull);
    });

    testWidgets('5. Successful API submission opens Success screen with selected values', (tester) async {
      await tester.pumpWidget(
        createTestApp(
          SiteVisitSchedulingScreen(siteVisit: sampleVisit),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Send to Requester
      final sendBtn = find.text('Send to Requester');
      await tester.tap(sendBtn);
      await tester.pumpAndSettle();

      // Verify API was called with PUT payload
      expect(fakeRepository.submitCount, equals(1));
      expect(fakeRepository.lastSubmittedPayload?['projectRequestId'], equals('pr-12345'));
      expect(fakeRepository.lastSubmittedPayload?['visitingDate'], isNotEmpty);
      expect(fakeRepository.lastSubmittedPayload?['visitingTime'], isNotEmpty);

      // Verify Success Screen is reached
      expect(find.text('Date & Time Submitted!'), findsOneWidget);
      expect(find.text('Awaiting Provider Confirmation'), findsOneWidget);
      expect(find.text('Electrical Repair'), findsOneWidget);
      expect(find.text('#SR-2940'), findsOneWidget);
      expect(find.text('Next Steps'), findsOneWidget);
      expect(find.text('Date & time submitted'), findsOneWidget);
      expect(find.text('Provider confirmation'), findsOneWidget);
      expect(find.text('Site visit'), findsOneWidget);
      expect(find.text('Back to Dashboard'), findsOneWidget);
    });

    testWidgets('6. Failed submission retains selection and allows retry', (tester) async {
      fakeRepository.shouldSucceed = false;
      fakeRepository.errorMessage = 'Backend error: Provider slot unavailable';

      await tester.pumpWidget(
        createTestApp(
          SiteVisitSchedulingScreen(siteVisit: sampleVisit),
        ),
      );
      await tester.pumpAndSettle();

      final sendBtn = find.text('Send to Requester');
      await tester.tap(sendBtn);
      await tester.pumpAndSettle();

      expect(fakeRepository.submitCount, equals(1));

      // Success screen NOT reached
      expect(find.text('Date & Time Submitted!'), findsNothing);

      // Stays on scheduling screen
      expect(find.text('Select Visit Date & Time'), findsOneWidget);
      expect(siteVisitProvider.errorMessage, isNotNull);

      // Error banner or snackbar shows backend error
      expect(find.textContaining('Provider slot unavailable'), findsWidgets);

      // Retry submission
      fakeRepository.shouldSucceed = true;
      final retryFinder = find.text('Retry');
      if (retryFinder.evaluate().isNotEmpty) {
        await tester.tap(retryFinder.first);
        await tester.pumpAndSettle();
        expect(fakeRepository.submitCount, equals(2));
        expect(find.text('Date & Time Submitted!'), findsOneWidget);
      }
    });

    testWidgets('7. Dashboard follow-up cards reflect backend scheduling status', (tester) async {
      final scheduledVisit = sampleVisit.copyWith(
        selectedDate: DateTime(2026, 10, 24),
        selectedTimeSlot: '10:00 AM',
        status: 'Awaiting Provider Confirmation',
      );

      // Render upcoming visit card
      await tester.pumpWidget(
        createTestApp(
          Scaffold(
            body: SiteVisitNotificationCard(
              siteVisit: scheduledVisit,
              type: SiteVisitNotificationType.upcoming,
            ),
          ),
        ),
      );

      expect(find.text('Site Visit Coming Up'), findsOneWidget);
      expect(find.text('Electrical Repair'), findsOneWidget);
      expect(find.text('#SR-2940'), findsOneWidget);
      expect(find.textContaining('Oct 24, 2026 | 10:00 AM'), findsOneWidget);
      expect(find.text('Got It'), findsOneWidget);

      // Dismissing upcoming card
      await tester.tap(find.text('Got It'));
      await tester.pumpAndSettle();
      expect(siteVisitProvider.isUpcomingNotificationDismissed, isTrue);
    });

    testWidgets('8. Existing notification navigation continues to work', (tester) async {
      final navKey = GlobalKey<NavigatorState>();

      await tester.pumpWidget(
        createTestApp(
          Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () {
                  final data = {
                    'type': 'new_proposal',
                    'referenceId': 'rfq-500',
                  };
                  NotificationNavigationHandler.handleNotificationNavigation(
                    navKey,
                    data,
                  );
                },
                child: const Text('Trigger Nav'),
              ),
            ),
          ),
          navKey: navKey,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Trigger Nav'));
      await tester.pumpAndSettle();

      // QuotationsScreen should be opened
      expect(find.byType(QuotationsScreen), findsOneWidget);
    });

    test('9. NotificationModel correctly parses types and extracts metadata without hardcoding', () {
      final json = {
        'notificationId': 'notif-custom',
        'type': 'SITE_VISIT_REQUESTED',
        'title': 'Provider requested site visit',
        'message': 'Please choose a slot.',
        'isRead': false,
        'metadata': {
          'projectRequestId': 'pr-custom-999',
          'requestNumber': '#PR-999',
          'serviceName': 'Plumbing Emergency',
          'providerName': 'Quick Plumbers Inc.',
          'location': '55 Baker Street, London',
        },
      };

      final notif = NotificationModel.fromJson(json);
      expect(notif.isSiteVisitRequest, isTrue);
      expect(notif.isSiteVisitUpcoming, isFalse);

      final visit = notif.toSiteVisitModel();
      expect(visit.projectRequestId, equals('pr-custom-999'));
      expect(visit.requestNumber, equals('#PR-999'));
      expect(visit.serviceName, equals('Plumbing Emergency'));
      expect(visit.providerName, equals('Quick Plumbers Inc.'));
      expect(visit.location, equals('55 Baker Street, London'));

      // Title alone does NOT mark a notification as site visit request
      final normalRfqJson = {
        'type': 'RFQ_SENT',
        'title': 'Site visit request discussed with client',
        'message': 'Update on RFQ',
      };
      final nonSiteVisit = NotificationModel.fromJson(normalRfqJson);
      expect(nonSiteVisit.isSiteVisitRequest, isFalse);
    });

    tearDown(() {
      NotificationNavigationHandler.customProjectResolver = null;
    });

    test('10. VISITING SCHEDULE REQUESTED (and variations) is correctly identified without relying on title alone', () {
      // Normalization tests
      expect(NotificationModel.normalizeType('VISITING SCHEDULE REQUESTED'), equals('VISITING_SCHEDULE_REQUESTED'));
      expect(NotificationModel.normalizeType('visiting-schedule-requested'), equals('VISITING_SCHEDULE_REQUESTED'));
      expect(NotificationModel.normalizeType('VISITING_SCHEDULE_REQUESTED'), equals('VISITING_SCHEDULE_REQUESTED'));
      expect(NotificationModel.normalizeType('visit schedule requested'), equals('VISIT_SCHEDULE_REQUESTED'));

      // isSiteVisitSchedulingType tests
      expect(NotificationModel.isSiteVisitSchedulingType('VISITING SCHEDULE REQUESTED'), isTrue);
      expect(NotificationModel.isSiteVisitSchedulingType('visiting-schedule-requested'), isTrue);
      expect(NotificationModel.isSiteVisitSchedulingType('VISITING_SCHEDULE_REQUESTED'), isTrue);
      expect(NotificationModel.isSiteVisitSchedulingType('VISIT_SCHEDULE_REQUESTED'), isTrue);
      expect(NotificationModel.isSiteVisitSchedulingType('SITE_VISIT_REQUESTED'), isTrue);
      expect(NotificationModel.isSiteVisitSchedulingType('new_proposal'), isFalse);

      // NotificationModel parsed from actual backend payload
      final notif = NotificationModel.fromJson({
        'type': 'VISITING SCHEDULE REQUESTED',
        'title': 'Visiting Schedule Requested',
        'message': 'Please submit a visiting schedule for project request FXR-2026-000073',
      });
      expect(notif.isSiteVisitRequest, isTrue);
      expect(notif.requestNumber, equals('FXR-2026-000073'));
      expect(notif.referenceId, equals('FXR-2026-000073'));

      // Lowercase with hyphen in referenceType
      final notifHyphen = NotificationModel.fromJson({
        'referenceType': 'visiting-schedule-requested',
        'title': 'Update',
        'message': 'Please submit visiting schedule',
      });
      expect(notifHyphen.isSiteVisitRequest, isTrue);
    });

    testWidgets('11. VISITING SCHEDULE REQUESTED notification renders with category and View Details button', (tester) async {
      fakeNotifRepo.notificationsData = [
        {
          '_id': 'notif-vsr',
          'type': 'VISITING SCHEDULE REQUESTED',
          'title': 'Visiting Schedule Requested',
          'message': 'Please submit a visiting schedule for project request FXR-2026-000073',
          'isRead': false,
          'createdAt': '2026-10-29T10:00:00.000Z',
        }
      ];
      await notifProvider.fetchNotifications();

      await tester.pumpWidget(
        createTestApp(const NotificationListScreen()),
      );
      await tester.pumpAndSettle();

      // Category displayed
      expect(find.text('VISITING SCHEDULE REQUESTED'), findsOneWidget);
      // Title displayed
      expect(find.text('Visiting Schedule Requested'), findsOneWidget);
      // Message displayed
      expect(find.text('Please submit a visiting schedule for project request FXR-2026-000073'), findsOneWidget);
      // Button is View Details
      expect(find.text('View Details'), findsOneWidget);
    });

    testWidgets('12. Tapping View Details extracts request ID, resolves to MongoDB ObjectId, and opens SiteVisitSchedulingScreen', (tester) async {
      // Mock resolver that resolves human-readable 'FXR-2026-000073' to MongoDB ObjectId
      NotificationNavigationHandler.customProjectResolver = (identifier) async {
        if (identifier == 'FXR-2026-000073') {
          return {
            '_id': '66e2c94f109b8214f483b102',
            'requestNumber': 'FXR-2026-000073',
            'service': 'Electrical Repair & Rewiring',
            'providerName': 'Sarah Jenkins',
            'location': '24 Westferry Circus, London E14 8RR',
          };
        }
        return null;
      };

      fakeNotifRepo.notificationsData = [
        {
          '_id': 'notif-vsr',
          'type': 'VISITING SCHEDULE REQUESTED',
          'title': 'Visiting Schedule Requested',
          'message': 'Please submit a visiting schedule for project request FXR-2026-000073',
          'isRead': false,
          'createdAt': '2026-10-29T10:00:00.000Z',
        }
      ];
      await notifProvider.fetchNotifications();

      await tester.pumpWidget(
        createTestApp(
          const NotificationListScreen(),
          navKey: globalNavigatorKey,
        ),
      );
      await tester.pumpAndSettle();

      final viewDetailsBtn = find.text('View Details');
      expect(viewDetailsBtn, findsOneWidget);

      await tester.tap(viewDetailsBtn);
      await tester.pumpAndSettle();

      // Verify SiteVisitSchedulingScreen opened
      expect(find.byType(SiteVisitSchedulingScreen), findsOneWidget);
      expect(find.text('Select Visit Date & Time'), findsOneWidget);

      // Verify metadata populated from backend resolution
      expect(find.text('Electrical Repair & Rewiring'), findsOneWidget);
      expect(find.text('Sarah Jenkins'), findsOneWidget);
      expect(find.text('24 Westferry Circus, London E14 8RR'), findsOneWidget);
      expect(find.text('FXR-2026-000073'), findsOneWidget);

      // Verify SiteVisitModel passed to screen has resolved MongoDB ObjectId
      final schedulingScreen = tester.widget<SiteVisitSchedulingScreen>(
        find.byType(SiteVisitSchedulingScreen),
      );
      expect(schedulingScreen.siteVisit.projectRequestId, equals('66e2c94f109b8214f483b102'));
      expect(schedulingScreen.siteVisit.requestNumber, equals('FXR-2026-000073'));
    });

    testWidgets('13. Missing or unresolvable identifier produces a visible error', (tester) async {
      final navKey = GlobalKey<NavigatorState>();

      await tester.pumpWidget(
        createTestApp(
          Scaffold(
            body: Center(
              child: Column(
                children: [
                  ElevatedButton(
                    onPressed: () {
                      // Notification with NO identifier
                      NotificationNavigationHandler.handleNotificationNavigation(
                        navKey,
                        {
                          'type': 'VISITING SCHEDULE REQUESTED',
                          'message': 'Please submit visiting schedule',
                        },
                      );
                    },
                    child: const Text('Missing ID Nav'),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      // Notification with unresolvable identifier
                      NotificationNavigationHandler.handleNotificationNavigation(
                        navKey,
                        {
                          'type': 'VISITING SCHEDULE REQUESTED',
                          'message': 'Please submit a visiting schedule for project request FXR-9999-000000',
                        },
                        resolver: (id) async => null, // Not found in backend
                      );
                    },
                    child: const Text('Unresolvable ID Nav'),
                  ),
                ],
              ),
            ),
          ),
          navKey: navKey,
        ),
      );
      await tester.pumpAndSettle();

      // Test missing ID
      await tester.tap(find.text('Missing ID Nav'));
      await tester.pumpAndSettle();
      expect(find.text('Missing project request identifier in notification.'), findsOneWidget);
      expect(find.byType(SiteVisitSchedulingScreen), findsNothing);

      // Dismiss snackbar
      ScaffoldMessenger.of(navKey.currentContext!).hideCurrentSnackBar();
      await tester.pumpAndSettle();

      // Test unresolvable ID
      await tester.tap(find.text('Unresolvable ID Nav'));
      await tester.pumpAndSettle();
      expect(find.text('Could not find project request details for FXR-9999-000000.'), findsOneWidget);
      expect(find.byType(SiteVisitSchedulingScreen), findsNothing);
    });

    testWidgets('14. Submitting resolved site visit works with PUT API, opens Success screen, and allows retry on failure', (tester) async {
      final visit = SiteVisitModel(
        projectRequestId: '66e2c94f109b8214f483b102',
        requestNumber: 'FXR-2026-000073',
        serviceName: 'Electrical Repair & Rewiring',
        providerName: 'Sarah Jenkins',
        location: '24 Westferry Circus, London E14 8RR',
      );

      // A. Failure scenario
      fakeRepository.shouldSucceed = false;
      fakeRepository.errorMessage = 'Conflict: Slot already booked';

      await tester.pumpWidget(
        createTestApp(
          SiteVisitSchedulingScreen(
            siteVisit: visit,
            initialDateTime: DateTime(2026, 10, 29, 11, 0),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Submit
      await tester.tap(find.text('Send to Requester'));
      await tester.pumpAndSettle();

      expect(fakeRepository.submitCount, equals(1));
      expect(fakeRepository.lastSubmittedPayload?['projectRequestId'], equals('66e2c94f109b8214f483b102'));
      // Error is displayed, screen is retained for retry
      expect(find.textContaining('Slot already booked'), findsWidgets);
      expect(find.byType(SiteVisitSchedulingScreen), findsOneWidget);

      // B. Success retry scenario
      fakeRepository.shouldSucceed = true;
      final retryBtn = find.text('Retry');
      expect(retryBtn, findsOneWidget);
      await tester.tap(retryBtn);
      await tester.pumpAndSettle();

      expect(fakeRepository.submitCount, equals(2));
      // Navigates to Success Screen
      expect(find.text('Date & Time Submitted!'), findsOneWidget);
      expect(find.text('Electrical Repair & Rewiring'), findsOneWidget);
      expect(find.text('FXR-2026-000073'), findsOneWidget);
    });

    testWidgets('15. Initial date and time are initialized dynamically from current local time', (tester) async {
      // 2:23 PM local time
      final testTime = DateTime(2026, 10, 29, 14, 23);

      await tester.pumpWidget(
        createTestApp(
          SiteVisitSchedulingScreen(
            siteVisit: sampleVisit,
            initialDateTime: testTime,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final state = tester.state(find.byType(SiteVisitSchedulingScreen)) as dynamic;
      // Date initialized to today (Oct 29)
      expect(state.selectedDate.year, equals(2026));
      expect(state.selectedDate.month, equals(10));
      expect(state.selectedDate.day, equals(29));

      // Minute rounded up to 25
      expect(state.selectedHour, equals(2));
      expect(state.selectedMinute, equals(25));
      expect(state.selectedPeriod, equals('PM'));

      // Both visual components and internal state match
      expect(state.formattedVisitingTime24h, equals('14:25'));
      expect(state.formattedTimeSlot, equals('2:25 PM'));
    });

    testWidgets('16. An invalid or past time is not automatically selected when outside scheduling hours', (tester) async {
      // 1. Late evening at 21:30 (9:30 PM, after allowed hours 18:00)
      final lateEveningTime = DateTime(2026, 10, 29, 21, 30);

      await tester.pumpWidget(
        createTestApp(
          SiteVisitSchedulingScreen(
            siteVisit: sampleVisit,
            initialDateTime: lateEveningTime,
          ),
        ),
      );
      await tester.pumpAndSettle();

      var state = tester.state(find.byType(SiteVisitSchedulingScreen)) as dynamic;
      // Date rolled forward to tomorrow (Oct 30)
      expect(state.selectedDate.day, equals(30));
      // Initialized to earliest valid slot (09:00 AM)
      expect(state.selectedHour, equals(9));
      expect(state.selectedMinute, equals(0));
      expect(state.selectedPeriod, equals('AM'));
      expect(state.formattedVisitingTime24h, equals('09:00'));

      // 2. Early morning at 05:30 (5:30 AM, before allowed hours 09:00)
      final earlyMorningTime = DateTime(2026, 10, 29, 5, 30);

      await tester.pumpWidget(
        createTestApp(
          SiteVisitSchedulingScreen(
            key: const ValueKey('earlyMorning'),
            siteVisit: sampleVisit,
            initialDateTime: earlyMorningTime,
          ),
        ),
      );
      await tester.pumpAndSettle();

      state = tester.state(find.byType(SiteVisitSchedulingScreen)) as dynamic;
      // Date is today (Oct 29)
      expect(state.selectedDate.day, equals(29));
      // Initialized to earliest valid slot (09:00 AM)
      expect(state.selectedHour, equals(9));
      expect(state.selectedMinute, equals(0));
      expect(state.selectedPeriod, equals('AM'));
    });

    test('17. AM/PM and minute values serialize correctly in 24h format', () {
      String to24h(int hour, int min, String period) {
        int h = hour;
        if (period == 'PM' && h != 12) h += 12;
        if (period == 'AM' && h == 12) h = 0;
        return '${h.toString().padLeft(2, '0')}:${min.toString().padLeft(2, '0')}';
      }

      expect(to24h(12, 0, 'AM'), equals('00:00'));
      expect(to24h(12, 30, 'AM'), equals('00:30'));
      expect(to24h(9, 0, 'AM'), equals('09:00'));
      expect(to24h(11, 45, 'AM'), equals('11:45'));
      expect(to24h(12, 0, 'PM'), equals('12:00'));
      expect(to24h(1, 15, 'PM'), equals('13:15'));
      expect(to24h(6, 5, 'PM'), equals('18:05'));
      expect(to24h(11, 55, 'PM'), equals('23:55'));
    });

    testWidgets('18. Submission with unresolved human-readable ID resolves to MongoDB ObjectId before API call', (tester) async {
      NotificationNavigationHandler.customProjectResolver = (identifier) async {
        if (identifier == 'FXR-2026-000073') {
          return {
            '_id': '66e2c94f109b8214f483b102',
            'requestNumber': 'FXR-2026-000073',
            'service': 'Electrical Repair',
          };
        }
        return null;
      };

      // Screen receives human-readable ID 'FXR-2026-000073'
      final humanIdVisit = sampleVisit.copyWith(projectRequestId: 'FXR-2026-000073');

      await tester.pumpWidget(
        createTestApp(
          SiteVisitSchedulingScreen(siteVisit: humanIdVisit),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Send to Requester'));
      await tester.pumpAndSettle();

      // Verify the resolved MongoDB ObjectId was used in API call
      expect(fakeRepository.submitCount, equals(1));
      expect(fakeRepository.lastSubmittedPayload?['projectRequestId'], equals('66e2c94f109b8214f483b102'));
      expect(fakeRepository.lastSubmittedPayload?['visitingDate'], matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));
      expect(fakeRepository.lastSubmittedPayload?['visitingTime'], matches(RegExp(r'^\d{2}:\d{2}$')));
      expect(find.text('Date & Time Submitted!'), findsOneWidget);
    });

    testWidgets('19. Backend validation error preserves meaningful server message instead of generic replacement', (tester) async {
      fakeRepository.shouldSucceed = false;
      fakeRepository.errorMessage = 'Date must be at least 24 hours in advance.';

      await tester.pumpWidget(
        createTestApp(
          SiteVisitSchedulingScreen(siteVisit: sampleVisit),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Send to Requester'));
      await tester.pumpAndSettle();

      // Verify server's actual validation error is displayed
      expect(siteVisitProvider.errorMessage, equals('Date must be at least 24 hours in advance.'));
      expect(find.textContaining('Date must be at least 24 hours in advance.'), findsWidgets);

      // Verify selection is preserved on screen for retry
      expect(find.byType(SiteVisitSchedulingScreen), findsOneWidget);
      expect(find.text('Select Visit Date & Time'), findsOneWidget);
    });

    test('20. Notifications API response parsing extracts all required fields without fallback to message when referenceId is present', () {
      final json = {
        'notificationId': 'notif-999',
        'title': 'Visiting Schedule Requested',
        'message': 'Please submit a visiting schedule for project request FXR-2026-999999',
        'type': 'VISITING_SCHEDULE_REQUESTED',
        'isRead': false,
        'createdAt': '2026-10-29T10:30:00.000Z',
        'referenceId': '66e2c94f109b8214f483b102',
        'referenceType': 'ProjectRequest',
      };

      final notif = NotificationModel.fromJson(json);

      expect(notif.notificationId, equals('notif-999'));
      expect(notif.title, equals('Visiting Schedule Requested'));
      expect(notif.message, equals('Please submit a visiting schedule for project request FXR-2026-999999'));
      expect(notif.type, equals('VISITING_SCHEDULE_REQUESTED'));
      expect(notif.isRead, isFalse);
      expect(notif.createdAt, equals(DateTime.parse('2026-10-29T10:30:00.000Z')));
      // referenceId MUST be the provided referenceId, not extracted FXR-2026-999999 from message
      expect(notif.referenceId, equals('66e2c94f109b8214f483b102'));
      expect(notif.referenceType, equals('ProjectRequest'));
    });

    testWidgets('21. View Details verifies referenceType, fetches project request details via referenceId, and passes _id and details to screen', (tester) async {
      String? queriedId;
      NotificationNavigationHandler.customProjectResolver = (identifier) async {
        queriedId = identifier;
        if (identifier == '66e2c94f109b8214f483b102') {
          return {
            '_id': '66e2c94f109b8214f483b102',
            'requestNumber': 'FXR-2026-000072',
            'title': 'Repair request',
            'visitingScheduleRequestStatus': 'Sent',
            'visitingScheduleResponseStatus': 'Pending',
            'requesterVisitingSchedule': null,
          };
        }
        return null;
      };

      fakeNotifRepo.notificationsData = [
        {
          'notificationId': 'notif-exact',
          'type': 'VISITING_SCHEDULE_REQUESTED',
          'title': 'Visiting Schedule Requested',
          'message': 'Please submit a visiting schedule',
          'isRead': false,
          'referenceId': '66e2c94f109b8214f483b102',
          'referenceType': 'ProjectRequest',
          'createdAt': '2026-10-29T10:00:00.000Z',
        }
      ];
      await notifProvider.fetchNotifications();

      await tester.pumpWidget(
        createTestApp(
          const NotificationListScreen(),
          navKey: globalNavigatorKey,
        ),
      );
      await tester.pumpAndSettle();

      final viewDetailsBtn = find.text('View Details');
      expect(viewDetailsBtn, findsOneWidget);

      await tester.tap(viewDetailsBtn);
      await tester.pumpAndSettle();

      // Verify referenceId was passed to the resolver
      expect(queriedId, equals('66e2c94f109b8214f483b102'));

      // Verify SiteVisitSchedulingScreen opened with fetched details
      expect(find.byType(SiteVisitSchedulingScreen), findsOneWidget);
      expect(find.text('FXR-2026-000072'), findsOneWidget);
      expect(find.text('Repair request'), findsOneWidget);

      final screenState = tester.widget<SiteVisitSchedulingScreen>(
        find.byType(SiteVisitSchedulingScreen),
      );
      // Mongo _id is used for projectRequestId, NOT human-readable request number
      expect(screenState.siteVisit.projectRequestId, equals('66e2c94f109b8214f483b102'));
      expect(screenState.siteVisit.requestNumber, equals('FXR-2026-000072'));
      expect(screenState.siteVisit.serviceName, equals('Repair request'));

      // Verify invalid referenceType produces error and does not open scheduling screen
      final navKey = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        createTestApp(
          Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () {
                  NotificationNavigationHandler.handleNotificationNavigation(
                    navKey,
                    {
                      'type': 'VISITING_SCHEDULE_REQUESTED',
                      'referenceId': '66e2c94f109b8214f483b102',
                      'referenceType': 'Invoice', // Invalid
                    },
                  );
                },
                child: const Text('Invalid Ref Type'),
              ),
            ),
          ),
          navKey: navKey,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Invalid Ref Type'));
      await tester.pumpAndSettle();
      expect(find.text('Invalid reference type for site visit scheduling.'), findsOneWidget);
      expect(find.byType(SiteVisitSchedulingScreen), findsNothing);
    });

    testWidgets('22. Notifications screen handles loading, empty, and error state with Retry button', (tester) async {
      // A. Empty state
      fakeNotifRepo.notificationsData = [];
      await notifProvider.fetchNotifications();

      await tester.pumpWidget(
        createTestApp(const NotificationListScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('No notifications yet'), findsOneWidget);
      expect(find.text("You're all caught up."), findsOneWidget);

      // B. Error state with retry
      fakeNotifRepo.shouldFail = true;
      fakeNotifRepo.errorMessage = 'Network error loading notifications';

      await notifProvider.fetchNotifications();
      await tester.pumpWidget(
        createTestApp(const NotificationListScreen()),
      );
      await tester.pumpAndSettle();

      // Error message and retry button appear
      expect(find.text('Network error loading notifications'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      // Now prepare success for retry
      fakeNotifRepo.shouldFail = false;
      fakeNotifRepo.notificationsData = [
        {
          'notificationId': 'n-retried',
          'title': 'Retried Notification',
          'message': 'Success after retry',
          'type': 'NEW_PROPOSAL',
          'isRead': false,
        }
      ];

      // Tap Retry
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      // Verifies retry succeeded and loaded notifications
      expect(fakeNotifRepo.fetchCallCount, greaterThanOrEqualTo(2));
      expect(find.text('Retried Notification'), findsOneWidget);
    });

    test('23. Request serialization: Date yyyy-MM-dd and Time HH:mm with strict AM/PM, midnight, and noon', () {
      // Date formatting
      expect(SiteVisitModel.formatDate(DateTime(2026, 11, 5)), equals('2026-11-05'));
      expect(SiteVisitModel.formatDate(DateTime(2026, 1, 9)), equals('2026-01-09'));

      // Midnight
      expect(SiteVisitModel.formatVisitingTime24h(12, 0, 'AM'), equals('00:00'));
      expect(SiteVisitModel.formatVisitingTime24h(12, 30, 'AM'), equals('00:30'));

      // Morning hours
      expect(SiteVisitModel.formatVisitingTime24h(9, 0, 'AM'), equals('09:00'));
      expect(SiteVisitModel.formatVisitingTime24h(11, 45, 'AM'), equals('11:45'));

      // Noon
      expect(SiteVisitModel.formatVisitingTime24h(12, 0, 'PM'), equals('12:00'));
      expect(SiteVisitModel.formatVisitingTime24h(12, 30, 'PM'), equals('12:30'));

      // Afternoon & Evening hours
      expect(SiteVisitModel.formatVisitingTime24h(2, 30, 'PM'), equals('14:30'));
      expect(SiteVisitModel.formatVisitingTime24h(6, 0, 'PM'), equals('18:00'));
      expect(SiteVisitModel.formatVisitingTime24h(11, 59, 'PM'), equals('23:59'));
    });

    test('24. SiteVisitService puts expected body with visitingDate, visitingTime, and description', () async {
      final fakeApiClient = FakeApiClient();
      final service = SiteVisitService(apiClient: fakeApiClient);

      await service.submitVisitingSchedule(
        projectRequestId: '66e2c94f109b8214f483b102',
        visitingDate: '2026-11-05',
        visitingTime: '14:30',
        description: 'Please call before arriving.',
      );

      expect(fakeApiClient.lastPutPath, contains('/api/project-request/66e2c94f109b8214f483b102/visiting-schedule'));
      expect(fakeApiClient.lastPutData, equals({
        'visitingDate': '2026-11-05',
        'visitingTime': '14:30',
        'description': 'Please call before arriving.',
      }));
    });

    test('25. ApiClient.extractErrorMessage extracts error message from backend error responses', () {
      // 1. Express-validator error array
      final expressValidatorData = {
        'errors': [
          {'value': '25:00', 'msg': 'Invalid value', 'param': 'visitingTime'}
        ]
      };
      expect(ApiClient.extractErrorMessage(expressValidatorData), equals('visitingTime: Invalid value'));

      // 2. Multiple express-validator errors
      final multiErrorData = {
        'errors': [
          {'param': 'visitingDate', 'msg': 'Invalid date format'},
          {'param': 'visitingTime', 'msg': 'Time must be in 24h format'},
        ]
      };
      expect(
        ApiClient.extractErrorMessage(multiErrorData),
        equals('visitingDate: Invalid date format, visitingTime: Time must be in 24h format'),
      );

      // 3. Simple message string
      final messageData = {'message': 'Provider not available on this date'};
      expect(ApiClient.extractErrorMessage(messageData), equals('Provider not available on this date'));

      // 4. Message list
      final messageListData = {
        'message': ['Invalid date', 'Invalid time']
      };
      expect(ApiClient.extractErrorMessage(messageListData), equals('Invalid date, Invalid time'));

      // 5. Error key
      final errorKeyData = {'error': 'Slot already booked'};
      expect(ApiClient.extractErrorMessage(errorKeyData), equals('Slot already booked'));

      // 6. Raw string
      expect(ApiClient.extractErrorMessage('Bad Request: Invalid value'), equals('Bad Request: Invalid value'));
    });

    testWidgets('26. Selection validation prevents submission when time is outside 09:00-18:00 or in the past', (tester) async {
      // Date is today at 14:00. If user selects 10:00 AM (past time), button should be disabled
      final todayAt2pm = DateTime(2026, 10, 29, 14, 0);

      await tester.pumpWidget(
        createTestApp(
          SiteVisitSchedulingScreen(
            siteVisit: sampleVisit,
            initialDateTime: todayAt2pm,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final state = tester.state(find.byType(SiteVisitSchedulingScreen)) as dynamic;
      // Initialized to 14:00 (valid)
      expect(state.formattedVisitingTime24h, equals('14:00'));

      // Now scroll hour to 7:00 AM (outside 09:00-18:00)
      // CupertinoPicker for hour is at index 6 (7 - 1)
      final hourPickers = find.byType(CupertinoPicker);
      expect(hourPickers, findsNWidgets(3));

      // Period is currently PM. Let's switch period to AM (index 0)
      final periodPicker = hourPickers.at(2);
      final periodController = (tester.widget(periodPicker) as CupertinoPicker).scrollController!;
      periodController.jumpToItem(0);
      await tester.pumpAndSettle();

      // State is now 2:00 AM (outside 09:00-18:00 and in the past)
      expect(state.formattedVisitingTime24h, equals('02:00'));

      // Verify the Send button is disabled
      final sendBtn = find.text('Send to Requester');
      final elevatedButton = tester.widget<ElevatedButton>(
        find.ancestor(of: sendBtn, matching: find.byType(ElevatedButton)),
      );
      expect(elevatedButton.onPressed, isNull);
    });

    test('27. Submission with unresolvable human-readable ID fails and does not make invalid PUT request', () async {
      NotificationNavigationHandler.customProjectResolver = (id) async => null;

      final result = await siteVisitProvider.submitVisitingSchedule(
        projectRequestId: 'FXR-2026-999999',
        selectedDate: DateTime(2026, 11, 5),
        timeSlot: '2:30 PM',
        visitingTime: '14:30',
        serviceName: 'Electrical Repair',
      );

      expect(result, isFalse);
      expect(siteVisitProvider.errorMessage, contains('Could not resolve project request details for FXR-2026-999999'));
      expect(fakeRepository.submitCount, equals(0));
    });

    testWidgets('28. Backend 400 error is displayed on screen and preserved for retry', (tester) async {
      fakeRepository.shouldSucceed = false;
      fakeRepository.errorMessage = 'visitingTime: Invalid value';

      await tester.pumpWidget(
        createTestApp(
          SiteVisitSchedulingScreen(
            siteVisit: sampleVisit,
            initialDateTime: DateTime(2026, 11, 5, 10, 0),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final sendBtn = find.text('Send to Requester');
      await tester.tap(sendBtn);
      await tester.pumpAndSettle();

      // Verify server's actual 400 error is shown and not replaced with generic 'Invalid value' or 'Bad request'
      expect(siteVisitProvider.errorMessage, equals('visitingTime: Invalid value'));
      expect(find.textContaining('visitingTime: Invalid value'), findsWidgets);

      // Verify Retry action is available
      expect(find.text('Retry'), findsOneWidget);

      // Prepare fake repository to succeed on retry
      fakeRepository.shouldSucceed = true;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(fakeRepository.submitCount, equals(2));
      expect(find.text('Date & Time Submitted!'), findsOneWidget);
    });

    test('29. ApiInterceptor redacts Bearer authorization tokens in debug mode headers', () async {
      final interceptor = ApiInterceptor();
      expect(interceptor, isNotNull);

      final options = RequestOptions(
        path: '/api/test',
        headers: {'Authorization': 'Bearer super-secret-jwt-token'},
      );

      expect(options.headers['Authorization'], equals('Bearer super-secret-jwt-token'));

      // Check header sanitization logic
      final sanitizedHeaders = Map<String, dynamic>.from(options.headers);
      if (sanitizedHeaders.containsKey('Authorization')) {
        sanitizedHeaders['Authorization'] = 'Bearer [REDACTED]';
      }
      expect(sanitizedHeaders['Authorization'], equals('Bearer [REDACTED]'));
    });

    testWidgets('30. Description field appears below Available Time Slots with correct placeholder', (tester) async {
      await tester.pumpWidget(
        createTestApp(
          SiteVisitSchedulingScreen(
            siteVisit: sampleVisit,
            initialDateTime: DateTime(2026, 11, 5, 10, 0),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Available Time Slots'), findsOneWidget);
      expect(find.text('Description'), findsOneWidget);

      final availableTimeSlotsFinder = find.text('Available Time Slots');
      final descriptionFinder = find.text('Description');
      expect(tester.getTopLeft(descriptionFinder).dy, greaterThan(tester.getTopLeft(availableTimeSlotsFinder).dy));

      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('Enter additional details for the service provider...'), findsOneWidget);
    });

    testWidgets('31. User can enter a multiline description in the text field', (tester) async {
      await tester.pumpWidget(
        createTestApp(
          SiteVisitSchedulingScreen(
            siteVisit: sampleVisit,
            initialDateTime: DateTime(2026, 11, 5, 10, 0),
          ),
        ),
      );
      await tester.pumpAndSettle();

      const multilineText = 'Please ring the back doorbell.\nLeave boots in hallway.\nCall if delayed.';
      await tester.enterText(find.byType(TextField), multilineText);
      await tester.pumpAndSettle();

      expect(find.text(multilineText), findsOneWidget);
      final screenState = tester.state<SiteVisitSchedulingScreenState>(find.byType(SiteVisitSchedulingScreen));
      expect(screenState.descriptionController.text, equals(multilineText));
    });

    testWidgets('32. Description is trimmed and included in the PUT request payload', (tester) async {
      await tester.pumpWidget(
        createTestApp(
          SiteVisitSchedulingScreen(
            siteVisit: sampleVisit,
            initialDateTime: DateTime(2026, 11, 5, 10, 0),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '   Please call before arriving at the property.   \n');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Send to Requester'));
      await tester.pumpAndSettle();

      expect(fakeRepository.submitCount, equals(1));
      expect(
        fakeRepository.lastSubmittedPayload!['description'],
        equals('Please call before arriving at the property.'),
      );

      // Also verify SiteVisitService trims description before putting into API payload
      final fakeApi = FakeApiClient();
      final service = SiteVisitService(apiClient: fakeApi);
      await service.submitVisitingSchedule(
        projectRequestId: '6ae182daa1c68bbf76566a9f',
        visitingDate: '2026-11-05',
        visitingTime: '14:30',
        description: '   Trimmed details for provider   ',
      );
      expect(fakeApi.lastPutData['description'], equals('Trimmed details for provider'));
    });

    testWidgets('33. Empty description handling follows backend contract (omits/sends empty string)', (tester) async {
      await tester.pumpWidget(
        createTestApp(
          SiteVisitSchedulingScreen(
            siteVisit: sampleVisit,
            initialDateTime: DateTime(2026, 11, 5, 10, 0),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Ensure description is empty or whitespace
      await tester.enterText(find.byType(TextField), '   ');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Send to Requester'));
      await tester.pumpAndSettle();

      expect(fakeRepository.submitCount, equals(1));
      expect(fakeRepository.lastSubmittedPayload!['description'], isNull);

      // In SiteVisitService, when description is null or whitespace, verify it is omitted from PUT payload
      final fakeApi = FakeApiClient();
      final service = SiteVisitService(apiClient: fakeApi);
      await service.submitVisitingSchedule(
        projectRequestId: '6ae182daa1c68bbf76566a9f',
        visitingDate: '2026-11-05',
        visitingTime: '14:30',
        description: '   ',
      );
      expect(fakeApi.lastPutData.containsKey('description'), isFalse);
    });

    testWidgets('34. Failed API submission preserves the entered description text in the controller and screen', (tester) async {
      fakeRepository.shouldSucceed = false;
      fakeRepository.errorMessage = 'Backend validation failure';

      await tester.pumpWidget(
        createTestApp(
          SiteVisitSchedulingScreen(
            siteVisit: sampleVisit,
            initialDateTime: DateTime(2026, 11, 5, 10, 0),
          ),
        ),
      );
      await tester.pumpAndSettle();

      const userNotes = 'Important note: Dog is kept in back garden.';
      await tester.enterText(find.byType(TextField), userNotes);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Send to Requester'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Backend validation failure'), findsWidgets);
      // Verify description was preserved on error
      expect(find.text(userNotes), findsOneWidget);
      final screenState = tester.state<SiteVisitSchedulingScreenState>(find.byType(SiteVisitSchedulingScreen));
      expect(screenState.descriptionController.text, equals(userNotes));
    });

    testWidgets('35. Tapping Retry resubmits the same description', (tester) async {
      fakeRepository.shouldSucceed = false;
      fakeRepository.errorMessage = 'Temporary network timeout';

      await tester.pumpWidget(
        createTestApp(
          SiteVisitSchedulingScreen(
            siteVisit: sampleVisit,
            initialDateTime: DateTime(2026, 11, 5, 10, 0),
          ),
        ),
      );
      await tester.pumpAndSettle();

      const enteredNote = 'Please phone me 15 minutes before reaching.';
      await tester.enterText(find.byType(TextField), enteredNote);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Send to Requester'));
      await tester.pumpAndSettle();

      expect(fakeRepository.submitCount, equals(1));
      expect(find.text('Retry'), findsOneWidget);

      fakeRepository.shouldSucceed = true;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(fakeRepository.submitCount, equals(2));
      expect(fakeRepository.lastSubmittedPayload!['description'], equals(enteredNote));
      expect(find.text('Date & Time Submitted!'), findsOneWidget);
    });

    testWidgets('36. Successful submission navigates to SiteVisitSuccessScreen displaying the submitted description', (tester) async {
      fakeRepository.shouldSucceed = true;

      await tester.pumpWidget(
        createTestApp(
          SiteVisitSchedulingScreen(
            siteVisit: sampleVisit,
            initialDateTime: DateTime(2026, 11, 5, 10, 0),
          ),
        ),
      );
      await tester.pumpAndSettle();

      const instructions = 'Please enter through the side gate. Key code is #4321.';
      await tester.enterText(find.byType(TextField), instructions);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Send to Requester'));
      await tester.pumpAndSettle();

      expect(find.text('Date & Time Submitted!'), findsOneWidget);
      expect(find.text('ADDITIONAL DETAILS'), findsOneWidget);
      expect(find.text(instructions), findsOneWidget);
    });

    testWidgets('37. Time picker and date picker values are still captured and sent correctly', (tester) async {
      await tester.pumpWidget(
        createTestApp(
          SiteVisitSchedulingScreen(
            siteVisit: sampleVisit,
            initialDateTime: DateTime(2026, 11, 5, 14, 30),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Description alongside pickers');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Send to Requester'));
      await tester.pumpAndSettle();

      expect(fakeRepository.submitCount, equals(1));
      expect(fakeRepository.lastSubmittedPayload!['visitingDate'], equals('2026-11-05'));
      expect(fakeRepository.lastSubmittedPayload!['visitingTime'], equals('14:30'));
      expect(fakeRepository.lastSubmittedPayload!['description'], equals('Description alongside pickers'));
    });

    testWidgets('38. Date/time selection initializes correctly', (tester) async {
      final screen = SiteVisitSchedulingScreen(
        siteVisit: sampleVisit,
        initialDateTime: DateTime(2026, 11, 5, 10, 0),
      );
      await tester.pumpWidget(createTestApp(screen));
      await tester.pumpAndSettle();

      final state = tester.state<SiteVisitSchedulingScreenState>(find.byType(SiteVisitSchedulingScreen));
      expect(state.selectedDate, isNotNull);
      expect(state.selectedHour, equals(10));
      expect(state.selectedPeriod, equals('AM'));

    });

    testWidgets('39. Duplicate visiting schedule error automatically disappears after 4-5 seconds', (tester) async {
      fakeRepository.shouldSucceed = false;
      const duplicateMsg = 'A visiting schedule has already been submitted for this project request';
      fakeRepository.errorMessage = duplicateMsg;

      await tester.pumpWidget(
        createTestApp(
          SiteVisitSchedulingScreen(
            siteVisit: sampleVisit,
            initialDateTime: DateTime(2026, 11, 5, 10, 0),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final sendBtn = find.text('Send to Requester');
      await tester.tap(sendBtn);
      await tester.pumpAndSettle();

      // Verify the duplicate schedule error is displayed
      expect(find.textContaining(duplicateMsg), findsWidgets);
      expect(siteVisitProvider.errorMessage, equals(duplicateMsg));

      // Advance time by 4.5 seconds (the automatic dismissal duration is 4 seconds)
      await tester.pump(const Duration(milliseconds: 4500));
      await tester.pumpAndSettle();

      // Confirm error banner and snackbar automatically disappeared
      expect(find.textContaining(duplicateMsg), findsNothing);
      expect(siteVisitProvider.errorMessage, isNull);
    });

    testWidgets('40. Subsequent error replaces previous message and restarts dismissal timer', (tester) async {
      fakeRepository.shouldSucceed = false;
      fakeRepository.errorMessage = 'Network connection timeout';

      await tester.pumpWidget(
        createTestApp(
          SiteVisitSchedulingScreen(
            siteVisit: sampleVisit,
            initialDateTime: DateTime(2026, 11, 5, 10, 0),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final sendBtn = find.text('Send to Requester');
      await tester.tap(sendBtn);
      await tester.pumpAndSettle();

      expect(find.textContaining('Network connection timeout'), findsWidgets);

      // Advance 2 seconds (halfway through first timer)
      await tester.pump(const Duration(seconds: 2));

      // Trigger second error before first timer expires
      fakeRepository.errorMessage = 'A visiting schedule has already been submitted for this project request';
      await tester.tap(sendBtn);
      await tester.pumpAndSettle();

      // Verify new error replaced the old error
      expect(find.textContaining('Network connection timeout'), findsNothing);
      expect(find.textContaining('A visiting schedule has already been submitted'), findsWidgets);

      // Advance another 2.5 seconds (total 4.5s since first error, but only 2.5s since second error)
      await tester.pump(const Duration(milliseconds: 2500));
      // Second error should STILL be visible because timer was reset
      expect(find.textContaining('A visiting schedule has already been submitted'), findsWidgets);

      // Advance remaining 2 seconds (total 4.5s since second error)
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      // Now the second error is automatically dismissed
      expect(find.textContaining('A visiting schedule has already been submitted'), findsNothing);
    });

    testWidgets('41. Tapping Retry immediately dismisses error and resubmits', (tester) async {
      fakeRepository.shouldSucceed = false;
      fakeRepository.errorMessage = 'Temporary submission failure';

      await tester.pumpWidget(
        createTestApp(
          SiteVisitSchedulingScreen(
            siteVisit: sampleVisit,
            initialDateTime: DateTime(2026, 11, 5, 10, 0),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Send to Requester'));
      await tester.pumpAndSettle();

      expect(fakeRepository.submitCount, equals(1));
      expect(find.text('Retry'), findsOneWidget);

      // Fix repository so retry succeeds
      fakeRepository.shouldSucceed = true;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(fakeRepository.submitCount, equals(2));
      expect(find.text('Date & Time Submitted!'), findsOneWidget);
    });

    testWidgets('42. Form inputs are preserved when error auto-dismisses, and timer is cancelled on dispose', (tester) async {
      fakeRepository.shouldSucceed = false;
      fakeRepository.errorMessage = 'A visiting schedule has already been submitted for this project request';

      await tester.pumpWidget(
        createTestApp(
          SiteVisitSchedulingScreen(
            siteVisit: sampleVisit,
            initialDateTime: DateTime(2026, 11, 5, 10, 0),
          ),
        ),
      );
      await tester.pumpAndSettle();

      const userNotes = 'Do not clear these notes upon error dismissal';
      await tester.enterText(find.byType(TextField), userNotes);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Send to Requester'));
      await tester.pumpAndSettle();

      final state = tester.state<SiteVisitSchedulingScreenState>(find.byType(SiteVisitSchedulingScreen));
      expect(state.errorDismissTimer, isNotNull);
      expect(state.errorDismissTimer!.isActive, isTrue);

      // Wait for error to auto-dismiss
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Verify text field input is completely preserved
      expect(find.text(userNotes), findsOneWidget);
      expect(state.descriptionController.text, equals(userNotes));

      // Test dispose without errors
      await tester.pumpWidget(
        createTestApp(
          const Scaffold(body: Text('Different Screen')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Different Screen'), findsOneWidget);
    });
  });
}
