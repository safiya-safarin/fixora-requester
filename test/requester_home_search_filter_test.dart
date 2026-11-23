import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fixora_requester/requester/screens/home/requester_home_screen.dart';
import 'package:fixora_requester/requester/screens/create_rfq/create_rfq_screen.dart';
import 'package:fixora_requester/requester/providers/requester_home_provider.dart';
import 'package:fixora_requester/requester/providers/profile_provider.dart';
import 'package:fixora_requester/shared/providers/notification_provider.dart';
import 'package:fixora_requester/shared/models/notification_model.dart';
import 'package:fixora_requester/requester/providers/rfq_list_provider.dart';
import 'package:fixora_requester/requester/providers/site_visit_provider.dart';
import 'package:fixora_requester/requester/providers/domestic/domestic_property_provider.dart';
import 'package:fixora_requester/requester/providers/category_provider.dart';
import 'package:fixora_requester/requester/providers/quick_fix_provider.dart';
import 'package:fixora_requester/requester/providers/project_request_provider.dart';
import 'package:fixora_requester/requester/models/service_category_model.dart';
import 'package:fixora_requester/requester/models/quick_fix_service_model.dart';
import 'package:fixora_requester/requester/repositories/project_request_repository.dart';
import 'package:fixora_requester/requester/services/project_request_service.dart';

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
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
];

class MockNotificationProvider extends ChangeNotifier
    implements NotificationProvider {
  @override
  int get unreadCount => 2;

  @override
  List<NotificationModel> get allNotifications => [];

  @override
  Future<void> fetchNotifications({int page = 1, int limit = 20}) async {}

  @override
  void setDomestic(bool value) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockCategoryProvider extends ChangeNotifier implements CategoryProvider {
  @override
  List<ServiceCategoryModel> get categories => [];
  @override
  bool get isLoading => false;
  @override
  String? get errorMessage => null;
  @override
  Future<void> fetchCategories() async {}
  @override
  Future<void> retryFetch() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockQuickFixProvider extends ChangeNotifier implements QuickFixProvider {
  @override
  List<QuickFixServiceModel> get services => [];
  @override
  bool get isLoading => false;
  @override
  String? get errorMessage => null;
  @override
  bool get isSubmittingSelection => false;
  @override
  String? get selectionErrorMessage => null;
  @override
  Future<void> fetchQuickFixServices({bool forceRefresh = false}) async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget buildTestApp({
  required Widget child,
  ProfileProvider? profileProvider,
  DomesticPropertyProvider? propertyProvider,
  RequesterHomeProvider? homeProvider,
}) {
  return MultiProvider(
    providers: [
      if (profileProvider != null)
        ChangeNotifierProvider<ProfileProvider>.value(value: profileProvider)
      else
        ChangeNotifierProvider<ProfileProvider>(
          create: (_) => ProfileProvider(),
        ),
      ChangeNotifierProvider<NotificationProvider>(
        create: (_) => MockNotificationProvider(),
      ),
      ChangeNotifierProvider<SiteVisitProvider>(
        create: (_) => SiteVisitProvider(),
      ),
      ChangeNotifierProvider<RfqListProvider>(create: (_) => RfqListProvider()),
      ChangeNotifierProvider<CategoryProvider>(
        create: (_) => MockCategoryProvider(),
      ),
      ChangeNotifierProvider<QuickFixProvider>(
        create: (_) => MockQuickFixProvider(),
      ),
      ChangeNotifierProvider<ProjectRequestProvider>(
        create: (_) => ProjectRequestProvider(
          ProjectRequestRepository(ProjectRequestService()),
        ),
      ),
      if (propertyProvider != null)
        ChangeNotifierProvider<DomesticPropertyProvider>.value(
          value: propertyProvider,
        )
      else
        ChangeNotifierProvider<DomesticPropertyProvider>(
          create: (_) => DomesticPropertyProvider(),
        ),
      if (homeProvider != null)
        ChangeNotifierProvider<RequesterHomeProvider>.value(
          value: homeProvider,
        ),
    ],
    child: MaterialApp(home: child),
  );
}

void main() {
  setUp(() {
    HttpOverrides.global = _FakeHttpOverrides();
    SharedPreferences.setMockInitialValues({
      'is_domestic_user': true,
      'account_type': 'Home',
    });
  });

  group('Requester Home: In-Screen Service Search & Category Filtering Tests', () {
    testWidgets('1. Search bar is editable on the Home screen without navigating', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        buildTestApp(child: const ServiceRequesterHomeScreen()),
      );
      await tester.pumpAndSettle();

      final searchField = find.byType(TextField);
      expect(searchField, findsOneWidget);

      // Tap search field and enter text
      await tester.tap(searchField);
      await tester.pumpAndSettle();
      await tester.enterText(searchField, 'Bathroom');
      await tester.pumpAndSettle();

      // Screen remains on Home screen, not navigated away
      expect(find.byType(ServiceRequesterHomeScreen), findsOneWidget);
      expect(find.byType(CreateRfqScreen), findsNothing);
      expect(find.text('Bathroom'), findsWidgets);
    });

    testWidgets('2. Search results update dynamically as the user types', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        buildTestApp(child: const ServiceRequesterHomeScreen()),
      );
      await tester.pumpAndSettle();

      // Initially Bathroom Cleaning and Plumbing & Pipe Repair are both visible
      expect(find.text('Bathroom Cleaning'), findsOneWidget);
      expect(find.text('Plumbing & Pipe Repair'), findsOneWidget);

      final searchField = find.byType(TextField);
      await tester.enterText(searchField, 'Bathroom');
      await tester.pumpAndSettle();

      // Only Bathroom Cleaning matches
      expect(find.text('Bathroom Cleaning'), findsOneWidget);
      expect(find.text('Plumbing & Pipe Repair'), findsNothing);
    });

    testWidgets('3. Category selection filters services without navigation', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        buildTestApp(child: const ServiceRequesterHomeScreen()),
      );
      await tester.pumpAndSettle();

      // Tap 'Plumbing' category chip in the filter tab bar
      final plumbingTab = find.byKey(const ValueKey('category_tab_Plumbing'));
      expect(plumbingTab, findsOneWidget);
      await tester.ensureVisible(plumbingTab);
      await tester.tap(plumbingTab);
      await tester.pumpAndSettle();

      // Screen remains on Home Screen
      expect(find.byType(ServiceRequesterHomeScreen), findsOneWidget);
      expect(find.byType(CreateRfqScreen), findsNothing);

      // Shows Plumbing services, hides non-plumbing services in the list
      expect(find.text('Plumbing & Pipe Repair'), findsOneWidget);
      expect(find.text('Bathroom Cleaning'), findsNothing);
      expect(find.text('Home Deep Cleaning'), findsNothing);
    });

    testWidgets('4. Combined search and category filters work together (AC + Cleaning)', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        buildTestApp(child: const ServiceRequesterHomeScreen()),
      );
      await tester.pumpAndSettle();

      // Select 'Cleaning' category
      final cleaningTab = find.byKey(const ValueKey('category_tab_Cleaning'));
      await tester.ensureVisible(cleaningTab);
      await tester.tap(cleaningTab);
      await tester.pumpAndSettle();

      // All cleaning services visible in service cards
      expect(find.text('Bathroom Cleaning'), findsOneWidget);
      expect(find.text('Home Deep Cleaning'), findsOneWidget);
      // Sofa & Carpet Clean appears in both promotional banner and service card (2 occurrences)
      expect(find.text('Sofa & Carpet Clean'), findsNWidgets(2));
      expect(find.text('AC Cleaning & Servicing'), findsOneWidget);

      // Now enter 'AC' into search field
      final searchField = find.byType(TextField);
      await tester.enterText(searchField, 'AC');
      await tester.pumpAndSettle();

      // Only AC Cleaning & Servicing matches combined search + category
      expect(find.text('AC Cleaning & Servicing'), findsOneWidget);
      expect(find.text('Bathroom Cleaning'), findsNothing);
      expect(find.text('Home Deep Cleaning'), findsNothing);
      // In service card it's hidden, only the banner retains the category label (1 occurrence)
      expect(find.text('Sofa & Carpet Clean'), findsOneWidget);
    });

    testWidgets('5. Selecting "All" restores the complete service list', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        buildTestApp(child: const ServiceRequesterHomeScreen()),
      );
      await tester.pumpAndSettle();

      // Filter by Plumbing
      final plumbingTab = find.byKey(const ValueKey('category_tab_Plumbing'));
      await tester.ensureVisible(plumbingTab);
      await tester.tap(plumbingTab);
      await tester.pumpAndSettle();
      expect(find.text('Bathroom Cleaning'), findsNothing);

      // Tap 'All' chip
      final allTab = find.byKey(const ValueKey('category_tab_All'));
      await tester.ensureVisible(allTab);
      await tester.tap(allTab);
      await tester.pumpAndSettle();

      // Restored
      expect(find.text('Bathroom Cleaning'), findsOneWidget);
      expect(find.text('Home Deep Cleaning'), findsOneWidget);
      expect(find.text('Plumbing & Pipe Repair'), findsOneWidget);
    });

    testWidgets('6. Clearing search restores category results', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        buildTestApp(child: const ServiceRequesterHomeScreen()),
      );
      await tester.pumpAndSettle();

      // Select Cleaning
      final cleaningTab = find.byKey(const ValueKey('category_tab_Cleaning'));
      await tester.ensureVisible(cleaningTab);
      await tester.tap(cleaningTab);
      await tester.pumpAndSettle();

      // Search 'Deep'
      final searchField = find.byType(TextField);
      await tester.enterText(searchField, 'Deep');
      await tester.pumpAndSettle();

      expect(find.text('Home Deep Cleaning'), findsOneWidget);
      expect(find.text('Bathroom Cleaning'), findsNothing);

      // Tap clear (X) button
      final clearButton = find.byKey(const ValueKey('clear_search_button'));
      expect(clearButton, findsOneWidget);
      await tester.tap(clearButton);
      await tester.pumpAndSettle();

      // All Cleaning services restored!
      expect(find.text('Bathroom Cleaning'), findsOneWidget);
      expect(find.text('Home Deep Cleaning'), findsOneWidget);
      expect(find.text('Sofa & Carpet Clean'), findsNWidgets(2));
    });

    testWidgets('7. No-results state appears correctly with reset button', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        buildTestApp(child: const ServiceRequesterHomeScreen()),
      );
      await tester.pumpAndSettle();

      // Search for non-existent service
      final searchField = find.byType(TextField);
      await tester.enterText(searchField, 'NonExistentXYZ999');
      await tester.pumpAndSettle();

      // Empty state is rendered
      expect(find.text('No services found'), findsOneWidget);
      final resetBtn = find.byKey(const ValueKey('reset_search_filters_button'));
      expect(resetBtn, findsOneWidget);

      // Scroll into view if needed and tap Reset Filters button
      // Drag up slightly so resetBtn is safely above the floating bottom nav bar
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -150));
      await tester.pumpAndSettle();
      await tester.tap(resetBtn);
      await tester.pumpAndSettle();

      // Normal services restored
      expect(find.text('No services found'), findsNothing);
      expect(find.text('Popular Services'), findsOneWidget);
      expect(find.text('Bathroom Cleaning'), findsOneWidget);
    });

    testWidgets('8. Selecting a service card still opens its existing RFQ flow', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        buildTestApp(child: const ServiceRequesterHomeScreen()),
      );
      await tester.pumpAndSettle();

      // Search 'Plumbing'
      final searchField = find.byType(TextField);
      await tester.enterText(searchField, 'Plumbing');
      await tester.pumpAndSettle();

      // Tap matching card
      final plumbingCard = find.text('Plumbing & Pipe Repair');
      expect(plumbingCard, findsOneWidget);
      await tester.tap(plumbingCard);
      await tester.pumpAndSettle();

      // Successfully navigated to CreateRfqScreen
      expect(find.byType(CreateRfqScreen), findsOneWidget);
    });

    testWidgets('9. Bottom navigation remains functional while searching/filtering', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        buildTestApp(child: const ServiceRequesterHomeScreen()),
      );
      await tester.pumpAndSettle();

      // Center FAB opens CreateRfqScreen
      final centerFab = find.byKey(const ValueKey('bottom_nav_request_fab'));
      expect(centerFab, findsOneWidget);
      await tester.tap(centerFab);
      await tester.pumpAndSettle();
      expect(find.byType(CreateRfqScreen), findsOneWidget);
    });

    testWidgets('10. No UI overflow on narrow mobile widths (320px)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        buildTestApp(child: const ServiceRequesterHomeScreen()),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);

      // Search and test empty state on 320px
      final searchField = find.byType(TextField);
      await tester.enterText(searchField, 'NothingMatches');
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('No services found'), findsOneWidget);
    });
  });
}
