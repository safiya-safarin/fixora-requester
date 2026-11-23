import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fixora_requester/requester/screens/auth/login_success_screen.dart';
import 'package:fixora_requester/requester/screens/home/requester_home_screen.dart';
import 'package:fixora_requester/requester/providers/shared/profile_provider.dart';
import 'package:fixora_requester/shared/providers/notification_provider.dart';
import 'package:fixora_requester/requester/providers/rfq_list_provider.dart';
import 'package:fixora_requester/requester/providers/project_request_provider.dart';

import 'package:fixora_requester/shared/models/notification_model.dart';
import 'package:fixora_requester/requester/providers/site_visit_provider.dart';
import 'package:fixora_requester/requester/repositories/project_request_repository.dart';
import 'package:fixora_requester/requester/services/project_request_service.dart';

import 'package:fixora_requester/requester/providers/domestic/domestic_property_provider.dart';

class MockNotificationProvider extends ChangeNotifier
    implements NotificationProvider {
  @override
  int get unreadCount => 0;

  @override
  List<NotificationModel> get allNotifications => [];

  @override
  Future<void> fetchNotifications({int page = 1, int limit = 20}) async {}

  @override
  void setDomestic(bool value) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget buildTestableWidget({
  required Widget child,
  bool isDomestic = false,
}) {
  SharedPreferences.setMockInitialValues({
    'access_token': 'dummy-test-token',
    'is_domestic_user': isDomestic,
    'account_type': isDomestic ? 'Home' : 'Commercial',
  });

  return MultiProvider(
    providers: [
      ChangeNotifierProvider<ProfileProvider>(
        create: (_) => ProfileProvider(),
      ),
      ChangeNotifierProvider<NotificationProvider>(
        create: (_) => MockNotificationProvider(),
      ),
      ChangeNotifierProvider<RfqListProvider>(
        create: (_) => RfqListProvider(),
      ),
      ChangeNotifierProvider<SiteVisitProvider>(
        create: (_) => SiteVisitProvider(),
      ),
      ChangeNotifierProvider<DomesticPropertyProvider>(
        create: (_) => DomesticPropertyProvider(),
      ),
      ChangeNotifierProvider<ProjectRequestProvider>(
        create: (_) => ProjectRequestProvider(
          ProjectRequestRepository(ProjectRequestService()),
        ),
      ),
    ],
    child: MaterialApp(
      home: child,
    ),
  );
}

void main() {
  group('LoginSuccessScreen UI and Navigation Tests', () {
    testWidgets('1. Renders all visual elements matching reference design',
        (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        buildTestableWidget(child: const LoginSuccessScreen()),
      );
      await tester.pump(const Duration(seconds: 1));

      // Title & Subtitle
      expect(find.byKey(const Key('login_success_title')), findsOneWidget);
      expect(find.text('Login Successful'), findsOneWidget);
      expect(find.byKey(const Key('login_success_subtitle')), findsOneWidget);
      expect(
        find.text('You have successfully logged in to your Fixora account.'),
        findsOneWidget,
      );

      // Welcome Card
      expect(find.text('Workspace Ready'), findsOneWidget);
      expect(
        find.text('Access your services, quotes, and active requests.'),
        findsOneWidget,
      );

      // Concentric rings Checkmark Icon
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);

      // Primary Button
      expect(find.byKey(const Key('go_to_dashboard_button')), findsOneWidget);
      expect(find.text('Go to Dashboard'), findsOneWidget);

      // Footer
      expect(find.byKey(const Key('contact_support_button')), findsOneWidget);
      expect(
        find.byWidgetPredicate((w) =>
            w is RichText && w.text.toPlainText().contains('Contact Support')),
        findsOneWidget,
      );
    });

    testWidgets('2. Tapping Contact Support opens modal bottom sheet',
        (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        buildTestableWidget(child: const LoginSuccessScreen()),
      );
      await tester.pump(const Duration(seconds: 1));

      final supportButton = find.byKey(const Key('contact_support_button'));
      expect(supportButton, findsOneWidget);

      await tester.tap(supportButton);
      await tester.pumpAndSettle();

      expect(find.text('support@fixora.com'), findsOneWidget);
      expect(find.text('Close'), findsOneWidget);

      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.text('support@fixora.com'), findsNothing);
    });

    testWidgets('3. Domestic login routes to DomesticHomeScreen',
        (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        buildTestableWidget(
          child: const LoginSuccessScreen(isDomestic: true),
          isDomestic: true,
        ),
      );
      await tester.pump(const Duration(seconds: 1));

      final dashboardBtn = find.byKey(const Key('go_to_dashboard_button'));
      await tester.ensureVisible(dashboardBtn);
      await tester.tap(dashboardBtn);
      await tester.pumpAndSettle();

      expect(find.byType(DomesticHomeScreen), findsOneWidget);
      expect(find.byType(LoginSuccessScreen), findsNothing);
    });

    testWidgets('4. Commercial login routes to RequesterHomeScreen',
        (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        buildTestableWidget(
          child: const LoginSuccessScreen(isDomestic: false),
          isDomestic: false,
        ),
      );
      await tester.pump(const Duration(seconds: 1));

      final dashboardBtn = find.byKey(const Key('go_to_dashboard_button'));
      await tester.ensureVisible(dashboardBtn);
      await tester.tap(dashboardBtn);
      await tester.pumpAndSettle();

      expect(find.byType(RequesterHomeScreen), findsOneWidget);
      expect(find.byType(LoginSuccessScreen), findsNothing);
    });

    testWidgets('5. Zero overflow on narrow mobile screen (320px width)',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        buildTestableWidget(child: const LoginSuccessScreen()),
      );
      await tester.pump(const Duration(seconds: 1));

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('go_to_dashboard_button')), findsOneWidget);
    });

    testWidgets('6. Zero overflow in landscape mode (800x400)',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        buildTestableWidget(child: const LoginSuccessScreen()),
      );
      await tester.pump(const Duration(seconds: 1));

      expect(tester.takeException(), isNull);

      await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -200));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  });
}
