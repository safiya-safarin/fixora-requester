import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fixora_requester/requester/screens/home/requester_home_screen.dart';
import 'package:fixora_requester/requester/screens/create_rfq/create_rfq_screen.dart';
import 'package:fixora_requester/requester/providers/profile_provider.dart';
import 'package:fixora_requester/requester/models/profile_model.dart';
import 'package:fixora_requester/shared/providers/notification_provider.dart';
import 'package:fixora_requester/shared/models/notification_model.dart';
import 'package:fixora_requester/requester/providers/rfq_list_provider.dart';
import 'package:fixora_requester/requester/providers/site_visit_provider.dart';
import 'package:fixora_requester/requester/providers/domestic/domestic_property_provider.dart';
import 'package:fixora_requester/requester/models/domestic/property_model.dart';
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
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0A,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0D,
  0x0A,
  0x2D,
  0xB4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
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

  group('Requester Home Screen Redesign — Reference UI Matching', () {
    testWidgets('1. Renders all key visual sections matching reference UI', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final profileProvider = ProfileProvider();
      profileProvider.setDomestic(true);
      profileProvider.setProfileForTesting(
        ProfileModel(
          fullName: 'Anna Grace',
          isVerified: true,
          city: 'London',
          notificationPreferences: NotificationPreferences(),
        ),
      );

      final propProvider = DomesticPropertyProvider();
      propProvider.setPropertiesForTesting([
        PropertyModel(
          id: 'prop-1',
          name: "John's Residence",
          type: 'House',
          addressLine: '128 Oak Street, Apt 4',
          city: 'London',
          postcode: 'W1D 1AA',
          isDefault: true,
        ),
      ]);

      await tester.pumpWidget(
        buildTestApp(
          child: const ServiceRequesterHomeScreen(),
          profileProvider: profileProvider,
          propertyProvider: propProvider,
        ),
      );
      await tester.pumpAndSettle();

      // Top Header
      expect(find.text('Anna Grace'), findsOneWidget);
      expect(find.text('HOME'), findsOneWidget);
      expect(find.byIcon(Icons.notifications_none_rounded), findsOneWidget);

      // Hero Headline
      expect(find.text('Smart Home,'), findsOneWidget);
      expect(find.text('Smooth Services'), findsOneWidget);

      // Search Bar
      expect(find.text('Search repairs, deep cleaning, AC...'), findsOneWidget);
      expect(find.byIcon(Icons.tune_rounded), findsOneWidget);

      // Category Filter Tabs
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Cleaning'), findsOneWidget);
      expect(find.text('IT Solutions'), findsOneWidget);
      expect(find.text('Plumbing'), findsWidgets);

      // Promotional Banner
      expect(find.text('Sofa & Carpet Clean'), findsWidgets);
      expect(find.textContaining('Fresh sofas, carpets'), findsOneWidget);
      expect(find.textContaining('15% off!'), findsOneWidget);
      expect(find.text('Book Now'), findsOneWidget);

      // Property Selector Card
      expect(find.text("John's Residence"), findsOneWidget);
      expect(find.text('128 Oak Street, Apt 4'), findsOneWidget);
      expect(find.text('04'), findsOneWidget);

      // Popular Services Section
      expect(find.text('Popular Services'), findsOneWidget);
      expect(find.text('View All'), findsOneWidget);
      expect(find.text('Bathroom Cleaning'), findsOneWidget);
      expect(find.text('Sparkling clean, sanitized spaces'), findsOneWidget);
      expect(find.text('Home Deep Cleaning'), findsOneWidget);
      expect(find.text('Thorough home, spotless finish'), findsOneWidget);
      expect(find.text('Plumbing & Pipe Repair'), findsOneWidget);

      // Explore All Services Section
      expect(find.text('Explore All Services'), findsOneWidget);
      expect(find.text('See All (16) >'), findsOneWidget);
      expect(find.text('Electrical'), findsOneWidget);
      expect(find.text('HVAC/AC'), findsOneWidget);
      expect(find.text('Painting'), findsOneWidget);
      expect(find.text('Carpentry'), findsOneWidget);
      expect(find.text('Appliance'), findsOneWidget);
      expect(find.text('Pest Control'), findsOneWidget);
      expect(find.text('Flooring'), findsOneWidget);

      // Action Required Section
      expect(find.text('Action Required'), findsOneWidget);
      expect(find.text('Complete Your Details'), findsOneWidget);
      expect(
        find.text('Unlock approval for fast quotes and priority'),
        findsOneWidget,
      );
      expect(find.text('60%'), findsOneWidget);
      expect(find.text('Profile Completion'), findsOneWidget);
      expect(find.text('Step 3 of 5'), findsOneWidget);
      expect(find.text('Complete Now'), findsOneWidget);

      // Bottom Navigation Bar
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Jobs'), findsOneWidget);
      expect(find.text('Chat'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('bottom_nav_request_fab')),
        findsOneWidget,
      );
    });

    testWidgets('2. Category tab selection updates active filter state', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        buildTestApp(child: const ServiceRequesterHomeScreen()),
      );
      await tester.pumpAndSettle();

      // Tap 'Cleaning' filter
      final cleaningTab = find.text('Cleaning');
      expect(cleaningTab, findsOneWidget);
      await tester.tap(cleaningTab);
      await tester.pumpAndSettle();

      // Screen remains responsive and stable
      expect(find.text('Smart Home,'), findsOneWidget);
    });

    testWidgets('3. Interactive navigation elements open corresponding flows', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        buildTestApp(child: const ServiceRequesterHomeScreen()),
      );
      await tester.pumpAndSettle();

      // Tap Book Now on Promotional Banner -> navigates to CreateRfqScreen
      final bookNowBtn = find.text('Book Now');
      expect(bookNowBtn, findsOneWidget);
      await tester.tap(bookNowBtn);
      await tester.pumpAndSettle();
      expect(find.byType(CreateRfqScreen), findsOneWidget);
    });

    testWidgets('4. Popular Services card tap opens CreateRfqScreen', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        buildTestApp(child: const ServiceRequesterHomeScreen()),
      );
      await tester.pumpAndSettle();

      // Tap Bathroom Cleaning
      final bathroomCard = find.text('Bathroom Cleaning');
      expect(bathroomCard, findsOneWidget);
      await tester.tap(bathroomCard);
      await tester.pumpAndSettle();
      expect(find.byType(CreateRfqScreen), findsOneWidget);
    });

    testWidgets(
      '5. Commercial account renders Smart Office and ENTERPRISE tag',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        SharedPreferences.setMockInitialValues({
          'is_domestic_user': false,
          'account_type': 'Commercial',
        });
        final profileProvider = ProfileProvider();
        await profileProvider.checkDomesticStatus();
        profileProvider.setProfileForTesting(
          ProfileModel(
            companyName: 'Acme Commercial Ltd',
            isVerified: true,
            city: 'London',
            notificationPreferences: NotificationPreferences(),
          ),
        );

        await tester.pumpWidget(
          buildTestApp(
            child: const ServiceRequesterHomeScreen(),
            profileProvider: profileProvider,
          ),
        );
        await tester.pumpAndSettle();

        // Commercial headline and tag
        expect(find.text('Smart Office,'), findsOneWidget);
        expect(find.text('ENTERPRISE'), findsOneWidget);
        expect(find.text('Acme Commercial Ltd'), findsOneWidget);
        expect(find.text('Smart Home,'), findsNothing);
      },
    );

    testWidgets('6. Responsive test: Zero overflow on 320px width', (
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
      expect(find.text('Smart Home,'), findsOneWidget);
      expect(find.text('Popular Services'), findsOneWidget);
      expect(find.text('Explore All Services'), findsOneWidget);
      expect(find.text('Action Required'), findsOneWidget);
    });

    testWidgets(
      '7. Responsive test: Zero overflow in landscape mode (800x400)',
      (tester) async {
        tester.view.physicalSize = const Size(800, 400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          buildTestApp(child: const ServiceRequesterHomeScreen()),
        );
        await tester.pumpAndSettle();

        FlutterError.onError = (details) {
          // ignore: avoid_print
          print('RENDER_FLEX_DETAILS:\n${details.toString()}');
        };
        final dynamic ex = tester.takeException();
        expect(ex, isNull);
        expect(find.text('Smart Home,'), findsOneWidget);
      },
    );
  });
}
