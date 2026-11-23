import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fixora_requester/shared/models/notification_model.dart';
import 'package:fixora_requester/requester/models/site_visit_model.dart';
import 'package:fixora_requester/shared/providers/notification_provider.dart';
import 'package:fixora_requester/requester/providers/site_visit_provider.dart';
import 'package:fixora_requester/requester/providers/requester_home_provider.dart';
import 'package:fixora_requester/requester/providers/profile_provider.dart';
import 'package:fixora_requester/requester/providers/rfq_list_provider.dart';
import 'package:fixora_requester/shared/repositories/notification_repository.dart';
import 'package:fixora_requester/requester/repositories/site_visit_repository.dart';
import 'package:fixora_requester/requester/screens/home/requester_home_screen.dart';
import 'package:fixora_requester/requester/screens/notifications/notification_list_screen.dart';
import 'package:fixora_requester/requester/screens/site_visit/site_visit_details_screen.dart';
import 'package:fixora_requester/shared/services/notification_navigation_handler.dart';
import 'package:fixora_requester/shared/services/notification_service.dart';

class MockNotificationRepository implements NotificationRepository {
  List<Map<String, dynamic>> items = [];
  final List<String> readIds = [];

  @override
  Future<dynamic> fetchNotifications({int page = 1, int limit = 50}) async {
    return {
      'success': true,
      'data': items,
    };
  }

  @override
  Future<dynamic> markNotificationAsRead(String id) async {
    readIds.add(id);
    return {'success': true};
  }

  @override
  Future<dynamic> markAllNotificationsAsRead() async {
    return {'success': true};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockSiteVisitRepository implements SiteVisitRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('Site Visit Push Notification & Dashboard Integration Tests', () {
    late MockNotificationRepository notifRepo;
    late NotificationProvider notifProvider;
    late SiteVisitProvider siteVisitProvider;
    late RequesterHomeProvider homeProvider;
    late ProfileProvider profileProvider;
    late RfqListProvider rfqListProvider;

    final sampleVisit = SiteVisitModel(
      projectRequestId: '6ae182daa1c68bbf76566a9f',
      requestNumber: 'FXR-2026-000073',
      serviceName: 'Electrical Repair',
      providerName: 'Sarah Jenkins',
      location: '24 Westferry Circus, London E14 8RR',
      selectedDate: DateTime(2026, 11, 6),
      selectedTimeSlot: '02:30 PM',
      visitingTime: '14:30',
      status: 'Confirmed',
      description: 'Call when arriving at front door.',
    );

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      notifRepo = MockNotificationRepository();
      notifProvider = NotificationProvider(notifRepo);
      siteVisitProvider = SiteVisitProvider(repository: MockSiteVisitRepository());
      homeProvider = RequesterHomeProvider();
      profileProvider = ProfileProvider();
      rfqListProvider = RfqListProvider();
    });

    Widget createTestApp(Widget child, {GlobalKey<NavigatorState>? navKey}) {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider<NotificationProvider>.value(value: notifProvider),
          ChangeNotifierProvider<SiteVisitProvider>.value(value: siteVisitProvider),
          ChangeNotifierProvider<RequesterHomeProvider>.value(value: homeProvider),
          ChangeNotifierProvider<ProfileProvider>.value(value: profileProvider),
          ChangeNotifierProvider<RfqListProvider>.value(value: rfqListProvider),
        ],
        child: MaterialApp(
          navigatorKey: navKey,
          home: child,
        ),
      );
    }

    testWidgets('1. Home Dashboard does NOT display persistent Site Visit Coming Up card', (tester) async {
      // Simulate upcoming visit stored in SiteVisitProvider
      siteVisitProvider.setScheduledUpcomingVisit(sampleVisit);

      // Simulate upcoming visit notification returned by backend
      notifRepo.items = [
        {
          '_id': 'notif-upcoming-1',
          'type': 'SITE_VISIT_UPCOMING',
          'title': 'Site Visit Coming Up',
          'message': 'Your service provider will visit your location.',
          'isRead': false,
          'referenceId': '6ae182daa1c68bbf76566a9f',
          'requestNumber': 'FXR-2026-000073',
          'serviceName': 'Electrical Repair',
          'visitingDate': '2026-11-06',
          'visitingTime': '14:30',
          'createdAt': '2026-11-02T10:00:00.000Z',
        }
      ];
      await notifProvider.fetchNotifications();

      await tester.pumpWidget(createTestApp(const ServiceRequesterHomeScreen()));
      await tester.pumpAndSettle();

      // Verify the persistent "Site Visit Coming Up" card is completely absent from Home Dashboard
      expect(find.text('Site Visit Coming Up'), findsNothing);
      expect(find.text('Got It'), findsNothing);
    });

    testWidgets('2. Home Dashboard still displays Site Visit Scheduling Requested card when applicable', (tester) async {
      // Simulate an initial scheduling request notification
      notifRepo.items = [
        {
          '_id': 'notif-request-1',
          'type': 'SITE_VISIT_REQUESTED',
          'title': 'Site Visit Scheduling Requested',
          'message': 'Please select a suitable date and time.',
          'isRead': false,
          'referenceId': '6ae182daa1c68bbf76566a9f',
          'requestNumber': 'FXR-2026-000073',
          'serviceName': 'Electrical Repair',
          'createdAt': '2026-11-02T10:00:00.000Z',
        }
      ];
      await notifProvider.fetchNotifications();

      await tester.pumpWidget(createTestApp(const ServiceRequesterHomeScreen()));
      await tester.pumpAndSettle();

      // Verify Scheduling Requested card is preserved
      expect(find.text('Site Visit Scheduling Requested'), findsOneWidget);
      expect(find.text('Select Date & Time'), findsOneWidget);
    });

    test('3. NotificationService formats title, message and relevant visit information correctly', () {
      final payload = {
        'type': 'SITE_VISIT_UPCOMING',
        'referenceId': '6ae182daa1c68bbf76566a9f',
        'requestNumber': 'FXR-2026-000073',
        'serviceName': 'Electrical Repair',
        'visitingDate': '2026-11-06',
        'visitingTime': '14:30',
        'location': '24 Westferry Circus',
      };

      final formattedTitle = NotificationService.formatNotificationTitle(null, payload);
      expect(formattedTitle, equals('Site Visit Coming Up'));

      final formattedBody = NotificationService.formatNotificationBody(
        'Your service provider will visit your location to assess the work.',
        payload,
        formattedTitle,
      );

      expect(formattedBody, contains('Your service provider will visit your location'));
      expect(formattedBody, contains('Service: Electrical Repair'));
      expect(formattedBody, contains('Visit: 2026-11-06 at 14:30'));
      expect(formattedBody, contains('Location: 24 Westferry Circus'));
      expect(formattedBody, contains('Ref: FXR-2026-000073'));
    });

    test('4. NotificationModel identifies upcoming and scheduling site visit types accurately', () {
      expect(NotificationModel.isSiteVisitUpcomingType('SITE_VISIT_UPCOMING'), isTrue);
      expect(NotificationModel.isSiteVisitUpcomingType('SITE_VISIT_SCHEDULED'), isTrue);
      expect(NotificationModel.isSiteVisitUpcomingType('SITE_VISIT_COMING_UP'), isTrue);
      expect(NotificationModel.isSiteVisitUpcomingType('VISIT_UPCOMING'), isTrue);
      expect(NotificationModel.isSiteVisitUpcomingType('VISIT_SCHEDULED'), isTrue);
      expect(NotificationModel.isSiteVisitUpcomingType('SITE_VISIT_CONFIRMED'), isTrue);

      expect(NotificationModel.isSiteVisitSchedulingType('SITE_VISIT_REQUESTED'), isTrue);
      expect(NotificationModel.isSiteVisitSchedulingType('VISITING_SCHEDULE_REQUESTED'), isTrue);
      expect(NotificationModel.isSiteVisitSchedulingType('SITE_VISIT_UPCOMING'), isFalse);
    });

    testWidgets('5. Tapping upcoming site visit notification navigates to SiteVisitDetailsScreen', (tester) async {
      final navKey = GlobalKey<NavigatorState>();

      await tester.pumpWidget(
        createTestApp(
          const Scaffold(body: Text('Base Screen')),
          navKey: navKey,
        ),
      );
      await tester.pumpAndSettle();

      final notificationData = {
        'type': 'SITE_VISIT_UPCOMING',
        'referenceId': '6ae182daa1c68bbf76566a9f',
        'requestNumber': 'FXR-2026-000073',
        'serviceName': 'Electrical Repair',
        'providerName': 'Sarah Jenkins',
        'location': '24 Westferry Circus, London E14 8RR',
        'visitingDate': '2026-11-06',
        'visitingTime': '02:30 PM',
        'status': 'Confirmed',
        'description': 'Please ring the back door bell.',
      };

      await NotificationNavigationHandler.handleNotificationNavigation(
        navKey,
        notificationData,
      );
      await tester.pumpAndSettle();

      // Verify SiteVisitDetailsScreen is pushed and displaying details
      expect(find.byType(SiteVisitDetailsScreen), findsOneWidget);
      expect(find.text('Site Visit Details'), findsOneWidget);
      expect(find.text('Site Visit Scheduled'), findsOneWidget);
      expect(find.text('Electrical Repair'), findsOneWidget);
      expect(find.text('FXR-2026-000073'), findsOneWidget);
      expect(find.text('Sarah Jenkins'), findsOneWidget);
      expect(find.textContaining('06 Nov 2026'), findsOneWidget);
      expect(find.textContaining('02:30 PM'), findsOneWidget);
      expect(find.textContaining('24 Westferry Circus'), findsOneWidget);
      expect(find.text('Please ring the back door bell.'), findsOneWidget);
      expect(find.text('Back to Dashboard'), findsOneWidget);
    });

    testWidgets('6. Existing notification history in NotificationListScreen displays upcoming visit and routes to SiteVisitDetailsScreen', (tester) async {
      notifRepo.items = [
        {
          '_id': 'notif-up-99',
          'type': 'SITE_VISIT_UPCOMING',
          'title': 'Site Visit Coming Up',
          'message': 'Your service provider will visit your location to assess the work.',
          'isRead': false,
          'referenceId': '6ae182daa1c68bbf76566a9f',
          'requestNumber': 'FXR-2026-000073',
          'serviceName': 'Electrical Repair',
          'providerName': 'Sarah Jenkins',
          'visitingDate': '2026-11-06',
          'visitingTime': '14:30',
          'createdAt': '2026-11-02T08:00:00.000Z',
        }
      ];
      await notifProvider.fetchNotifications();

      await tester.pumpWidget(
        createTestApp(
          const NotificationListScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Verify notification appears in list
      expect(find.text('Site Visit Coming Up'), findsOneWidget);
      expect(find.text('View Details'), findsOneWidget);

      // Tap View Details
      await tester.tap(find.text('View Details'));
      await tester.pumpAndSettle();

      // Verify SiteVisitDetailsScreen opened
      expect(find.byType(SiteVisitDetailsScreen), findsOneWidget);
      expect(find.text('Site Visit Details'), findsOneWidget);
      expect(find.text('Electrical Repair'), findsOneWidget);
    });
  });
}

