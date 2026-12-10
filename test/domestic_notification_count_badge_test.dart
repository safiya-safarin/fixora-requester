import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fixora_requester/shared/api/api_client.dart';
import 'package:fixora_requester/shared/api/api_exception.dart';
import 'package:fixora_requester/requester/providers/domestic_property_provider.dart';
import 'package:fixora_requester/shared/providers/notification_provider.dart';
import 'package:fixora_requester/requester/providers/profile_provider.dart';
import 'package:fixora_requester/shared/repositories/notification_repository.dart';
import 'package:fixora_requester/requester/screens/profile/domestic/profile/domestic_profile_screen.dart';

class FakeNotificationRepository implements NotificationRepository {
  int? domesticUnreadCount;
  Exception? errorToThrow;
  int getDomesticUnreadCountCalls = 0;
  int markAllCalls = 0;
  int markSingleCalls = 0;

  FakeNotificationRepository({this.domesticUnreadCount = 0});

  @override
  Future<int?> getDomesticUnreadCount({bool rethrowErrors = false}) async {
    getDomesticUnreadCountCalls++;
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    return domesticUnreadCount;
  }

  @override
  Future<dynamic> fetchDomesticNotifications({
    int page = 1,
    int limit = 20,
  }) async {
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    return {
      'success': true,
      'data': domesticUnreadCount != null && domesticUnreadCount! > 0
          ? List.generate(
              domesticUnreadCount!,
              (i) => {
                'id': 'notif-$i',
                'title': 'Test Notification $i',
                'message': 'Description $i',
                'read': false,
                'createdAt': '2026-11-05T10:00:00Z',
              },
            )
          : [],
    };
  }

  @override
  Future<dynamic> markAllDomesticNotificationsAsRead() async {
    markAllCalls++;
    domesticUnreadCount = 0;
    return {'success': true};
  }

  @override
  Future<dynamic> markDomesticNotificationAsRead(String notificationId) async {
    markSingleCalls++;
    if (domesticUnreadCount != null && domesticUnreadCount! > 0) {
      domesticUnreadCount = domesticUnreadCount! - 1;
    }
    return {'success': true};
  }

  @override
  Future<dynamic> fetchNotifications({int page = 1, int limit = 50}) async => {
    'data': [],
  };

  @override
  Future<dynamic> markAllNotificationsAsRead() async => {'success': true};

  @override
  Future<dynamic> markNotificationAsRead(String notificationId) async => {
    'success': true,
  };

  @override
  Future<void> registerFcmToken(String token) async {}

  @override
  Future<void> unregisterFcmToken() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget createProfileTestApp({
  required NotificationProvider notificationProvider,
  ProfileProvider? profileProvider,
  DomesticPropertyProvider? propertyProvider,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<NotificationProvider>.value(
        value: notificationProvider,
      ),
      ChangeNotifierProvider<ProfileProvider>.value(
        value: profileProvider ?? ProfileProvider(),
      ),
      ChangeNotifierProvider<DomesticPropertyProvider>.value(
        value: propertyProvider ?? DomesticPropertyProvider(),
      ),
    ],
    child: const MaterialApp(home: DomesticProfileScreen()),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({'account_type': 'Home'});
  });

  group('Domestic Notification Count Badge Tests', () {
    testWidgets('1. Unread count = 3 -> Badge displays 3', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final fakeRepo = FakeNotificationRepository(domesticUnreadCount: 3);
      final provider = NotificationProvider(fakeRepo);
      provider.setDomestic(true);
      await provider.fetchNotifications();

      expect(provider.unreadCount, 3);

      await tester.pumpWidget(
        createProfileTestApp(notificationProvider: provider),
      );
      await tester.pumpAndSettle();

      // Find badge with text '3' next to notifications
      expect(find.text('3'), findsOneWidget);
    });

    testWidgets('2. Unread count = 0 -> Badge is completely hidden', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final fakeRepo = FakeNotificationRepository(domesticUnreadCount: 0);
      final provider = NotificationProvider(fakeRepo);
      provider.setDomestic(true);
      await provider.fetchNotifications();

      expect(provider.unreadCount, 0);

      await tester.pumpWidget(
        createProfileTestApp(notificationProvider: provider),
      );
      await tester.pumpAndSettle();

      // Ensure no badge with '0' or '3' exists
      expect(find.text('0'), findsNothing);
      expect(find.text('3'), findsNothing);
    });

    testWidgets('3. API returns null or fails -> Badge is hidden', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final fakeRepo = FakeNotificationRepository();
      fakeRepo.errorToThrow = ApiException('Server Error', 500);

      final provider = NotificationProvider(fakeRepo);
      provider.setDomestic(true);
      await provider.fetchNotifications();

      expect(provider.unreadCount, 0);

      await tester.pumpWidget(
        createProfileTestApp(notificationProvider: provider),
      );
      await tester.pumpAndSettle();

      expect(find.text('3'), findsNothing);
      expect(find.text('0'), findsNothing);
    });

    testWidgets('4. Mark all as read -> Badge disappears dynamically', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final fakeRepo = FakeNotificationRepository(domesticUnreadCount: 3);
      final provider = NotificationProvider(fakeRepo);
      provider.setDomestic(true);
      await provider.fetchNotifications();

      await tester.pumpWidget(
        createProfileTestApp(notificationProvider: provider),
      );
      await tester.pumpAndSettle();

      // Initially shows 3
      expect(find.text('3'), findsOneWidget);

      // Trigger mark all as read
      await provider.markAllNotificationsAsRead();
      await tester.pumpAndSettle();

      // Badge disappears
      expect(provider.unreadCount, 0);
      expect(find.text('3'), findsNothing);
      expect(find.text('0'), findsNothing);
    });

    test(
      '5. NotificationRepository parses count, unreadCount, and data.count correctly',
      () async {
        final mock = MockApiClientForNotif();
        final repo = NotificationRepository(mock);

        // Shape A: {"count": 4}
        mock.response = {'success': true, 'count': 4};
        expect(await repo.getDomesticUnreadCount(), 4);

        // Shape B: {"unreadCount": 2}
        mock.response = {'success': true, 'unreadCount': 2};
        expect(await repo.getDomesticUnreadCount(), 2);

        // Shape C: {"data": {"count": 1}}
        mock.response = {
          'success': true,
          'data': {'count': 1},
        };
        expect(await repo.getDomesticUnreadCount(), 1);

        // Shape D: {"data": {"unreadCount": 7}}
        mock.response = {
          'success': true,
          'data': {'unreadCount': 7},
        };
        expect(await repo.getDomesticUnreadCount(), 7);

        // Shape E: null / empty
        mock.response = {'success': true};
        expect(await repo.getDomesticUnreadCount(), isNull);
      },
    );
  });
}

class MockApiClientForNotif extends ApiClient {
  dynamic response;

  @override
  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool returnFullResponse = false,
    dynamic options,
  }) async {
    return response;
  }
}
