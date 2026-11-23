import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fixora_requester/shared/providers/notification_provider.dart';
import 'package:fixora_requester/requester/providers/profile_provider.dart';
import 'package:fixora_requester/requester/providers/requester_home_provider.dart';
import 'package:fixora_requester/requester/providers/rfq_list_provider.dart';
import 'package:fixora_requester/requester/providers/site_visit_provider.dart';
import 'package:fixora_requester/shared/repositories/notification_repository.dart';
import 'package:fixora_requester/requester/repositories/site_visit_repository.dart';
import 'package:fixora_requester/requester/screens/chat/chat_placeholder_screen.dart';
import 'package:fixora_requester/requester/screens/home/requester_home_screen.dart';
import 'package:fixora_requester/requester/widgets/home/requester_bottom_nav_widget.dart';

class _FakeHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _FakeHttpClient();
}

class _FakeHttpClient implements HttpClient {
  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _FakeHttpClientRequest();
  @override
  dynamic noSuchMethod(Invocation invocation) => _FakeHttpClientRequest();
}

class _FakeHttpClientRequest implements HttpClientRequest {
  @override
  Future<HttpClientResponse> close() async => _FakeHttpClientResponse();
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeHttpClientResponse implements HttpClientResponse {
  @override
  int get statusCode => 200;
  @override
  int get contentLength => _transparentImage.length;
  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;
  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.fromIterable([_transparentImage]).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

final _transparentImage = <int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, 0x49,
  0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, 0x08, 0x06,
  0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44,
  0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00, 0x05, 0x00, 0x01, 0x0D,
  0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42,
  0x60, 0x82,
];

class MockNotificationRepository implements NotificationRepository {
  @override
  Future<dynamic> fetchNotifications({int page = 1, int limit = 50}) async {
    return {'success': true, 'data': []};
  }

  @override
  Future<dynamic> markNotificationAsRead(String id) async {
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
  group('Bottom Navigation Chat Tab & Placeholder Tests', () {
    late MockNotificationRepository notifRepo;
    late NotificationProvider notifProvider;
    late SiteVisitProvider siteVisitProvider;
    late RequesterHomeProvider homeProvider;
    late ProfileProvider profileProvider;
    late RfqListProvider rfqListProvider;

    setUp(() {
      HttpOverrides.global = _FakeHttpOverrides();
      SharedPreferences.setMockInitialValues({});
      notifRepo = MockNotificationRepository();
      notifProvider = NotificationProvider(notifRepo);
      siteVisitProvider = SiteVisitProvider(repository: MockSiteVisitRepository());
      homeProvider = RequesterHomeProvider();
      profileProvider = ProfileProvider();
      rfqListProvider = RfqListProvider();
    });

    Widget createTestApp(Widget child) {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider<NotificationProvider>.value(value: notifProvider),
          ChangeNotifierProvider<SiteVisitProvider>.value(value: siteVisitProvider),
          ChangeNotifierProvider<RequesterHomeProvider>.value(value: homeProvider),
          ChangeNotifierProvider<ProfileProvider>.value(value: profileProvider),
          ChangeNotifierProvider<RfqListProvider>.value(value: rfqListProvider),
        ],
        child: MaterialApp(
          home: child,
        ),
      );
    }

    testWidgets('1. Red notification badge "5" is hidden above Chat icon in RequesterBottomNavWidget', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: RequesterBottomNavWidget(
              currentIndex: 0,
              onTap: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Chat icon and label are visible
      expect(find.text('Chat'), findsOneWidget);
      expect(find.byIcon(Icons.chat_bubble_outline), findsOneWidget);

      // The red badge with text '5' must NOT be visible
      expect(find.text('5'), findsNothing);

      // Other nav items are visible
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Jobs'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
    });

    testWidgets('2. Tapping Chat tab highlights it and opens ChatPlaceholderScreen with exact title and description', (tester) async {
      await tester.pumpWidget(createTestApp(const ServiceRequesterHomeScreen()));
      await tester.pumpAndSettle();

      // Initially on Home tab
      expect(find.text('Home'), findsWidgets);

      // Tap Chat tab
      final chatNavFinder = find.text('Chat');
      expect(chatNavFinder, findsOneWidget);
      await tester.tap(chatNavFinder);
      await tester.pumpAndSettle();

      // Verify ChatPlaceholderScreen is active and displayed
      expect(find.byType(ChatPlaceholderScreen), findsOneWidget);

      // Verify exact required title
      expect(find.text('Chat Coming Soon'), findsOneWidget);

      // Verify exact required description
      expect(
        find.text(
          "We're working on bringing you a better communication experience. Chat functionality will be available soon.",
        ),
        findsOneWidget,
      );

      // Verify Chat icon is displayed in placeholder screen
      expect(find.byIcon(Icons.chat_bubble_outline_rounded), findsOneWidget);

      // Verify bottom navigation bar remains visible with Chat selected (Icons.chat is active icon)
      expect(find.byType(RequesterBottomNavWidget), findsOneWidget);
      expect(find.byIcon(Icons.chat), findsOneWidget);
    });

    testWidgets('3. User can navigate back to Home, Jobs, and Profile from ChatPlaceholderScreen', (tester) async {
      await tester.pumpWidget(createTestApp(const ServiceRequesterHomeScreen(initialIndex: 2)));
      await tester.pumpAndSettle();

      // Currently on Chat tab
      expect(find.text('Chat Coming Soon'), findsOneWidget);

      // Tap Home tab
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.home), findsOneWidget);

      // Tap Jobs tab
      await tester.tap(find.text('Jobs'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.assignment), findsOneWidget);

      // Tap Profile tab
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.person), findsOneWidget);

      // Tap back to Chat tab
      await tester.tap(find.text('Chat'));
      await tester.pumpAndSettle();
      expect(find.text('Chat Coming Soon'), findsOneWidget);
      expect(find.byIcon(Icons.chat), findsOneWidget);
    });
  });
}

