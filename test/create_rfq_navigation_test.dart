import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fixora_requester/requester/screens/create_rfq/create_rfq_screen.dart';
import 'package:fixora_requester/requester/screens/create_rfq/project_information_screen.dart';
import 'package:fixora_requester/requester/screens/create_rfq/service_location_screen.dart';
import 'package:fixora_requester/requester/widgets/create_rfq/rfq_continue_button_widget.dart';
import 'package:fixora_requester/requester/models/service_category_model.dart';
import 'package:fixora_requester/requester/providers/category_provider.dart';
import 'package:fixora_requester/requester/providers/project_request_provider.dart';
import 'package:fixora_requester/requester/providers/profile_provider.dart';
import 'package:fixora_requester/requester/repositories/category_repository.dart';
import 'package:fixora_requester/requester/models/project_request_model.dart';
import 'package:fixora_requester/requester/models/quick_fix_service_model.dart';
import 'package:fixora_requester/requester/providers/quick_fix_provider.dart';
import 'package:fixora_requester/requester/repositories/quick_fix_repository.dart';

class MockCategoryRepository implements CategoryRepository {
  List<ServiceCategoryModel>? customCategories;
  bool shouldThrow = false;
  int getCategoriesCallCount = 0;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<List<ServiceCategoryModel>> getCategories() async {
    getCategoriesCallCount++;
    if (shouldThrow) {
      throw Exception('Server error: 500');
    }
    return customCategories ?? [
      ServiceCategoryModel(id: '1', name: 'Cleaning', icon: '', isActive: true),
      ServiceCategoryModel(
        id: '2',
        name: 'Electrical Testing & Certification (EICR)',
        icon: '',
        description: 'Commercial & Landlord periodic safety report',
        isActive: true,
      ),
      ServiceCategoryModel(id: '3', name: 'Electrician', icon: '', isActive: true),
      ServiceCategoryModel(id: '4', name: 'HVAC', icon: '', isActive: true),
      ServiceCategoryModel(id: '5', name: 'Plumbing', icon: '', isActive: true),
    ];
  }
}

class MockProjectRequestProvider extends ChangeNotifier implements ProjectRequestProvider {
  @override
  bool get isLoading => false;
  @override
  String? get errorMessage => null;

  @override
  Future<String?> submitRequest(ProjectRequestModel request) async {
    return 'mock_project_request_id_123';
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockProfileProvider extends ChangeNotifier implements ProfileProvider {
  @override
  bool get isLoading => false;
  @override
  String? get errorMessage => null;
  @override
  bool get isDomestic => false;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class TestNavigatorObserver extends NavigatorObserver {
  final List<Route<dynamic>> pushedRoutes = [];

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pushedRoutes.add(route);
    super.didPush(route, previousRoute);
  }
}

class MockQuickFixRepository implements QuickFixRepository {
  List<QuickFixServiceModel>? customServices;

  @override
  Future<List<QuickFixServiceModel>> getQuickFixServices() async => customServices ?? [
    const QuickFixServiceModel(
      id: '6ad9e160ef30327ba9cd3397',
      name: 'AC Fitting & Dismantle',
      fixedUnitPrice: 45.0,
      pricingUnit: 'per unit',
      currency: 'GBP',
    ),
    const QuickFixServiceModel(
      id: '6ad9e160ef30327ba9cd3398',
      name: 'Fan Repair & Replacement',
      fixedUnitPrice: 25.0,
      pricingUnit: 'per unit',
      currency: 'GBP',
    ),
  ];

  @override
  Future<Map<String, dynamic>> submitQuickFixSelection({
    required String idempotencyKey,
    required List<Map<String, dynamic>> items,
  }) async => {'success': true};

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget createTestableWidget({
  required NavigatorObserver observer,
  CategoryProvider? categoryProvider,
  CategoryRepository? categoryRepo,
}) {
  final repo = categoryRepo ?? MockCategoryRepository();
  final provider = categoryProvider ?? CategoryProvider(repo);

  return MultiProvider(
    providers: [
      ChangeNotifierProvider<CategoryProvider>.value(value: provider),
      ChangeNotifierProvider<QuickFixProvider>(create: (_) => QuickFixProvider(MockQuickFixRepository())),
      ChangeNotifierProvider<ProjectRequestProvider>(create: (_) => MockProjectRequestProvider()),
      ChangeNotifierProvider<ProfileProvider>(create: (_) => MockProfileProvider()),
    ],
    child: MaterialApp(
      navigatorObservers: [observer],
      home: const CreateRfqScreen(),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Create Service Request Redesign Tests', () {
    testWidgets('1. Initial screen displays Category shortcuts, collapsed Quick Fix, Recent services, and bottom Continue', (tester) async {
      final observer = TestNavigatorObserver();
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestableWidget(observer: observer));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Category shortcuts are rendered on initial screen
      expect(find.text('Plumber'), findsOneWidget);
      expect(find.text('Electrician'), findsOneWidget);
      expect(find.text('AC & Fridge'), findsOneWidget);
      expect(find.text('Cleaning'), findsOneWidget);
      expect(find.text('Painting'), findsOneWidget);
      expect(find.text('Carpenter'), findsOneWidget);

      // Collapsed Quick Fix card is rendered
      expect(find.text('Quick Fix & Minor\nMaintenance'), findsOneWidget);
      expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsOneWidget);

      // Recently booked services section is rendered
      expect(find.text('Recently booked Services'), findsOneWidget);

      // Normal bottom Continue button is rendered
      expect(find.byType(RfqContinueButtonWidget), findsOneWidget);

      // Search results list is not rendered initially
      expect(find.text('ALL AVAILABLE SERVICES'), findsNothing);
    });

    testWidgets('2. Search bar appears with hint and icon', (tester) async {
      final observer = TestNavigatorObserver();
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestableWidget(observer: observer));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Search bar present with placeholder and search icon
      expect(find.text("Search for 'Services'"), findsOneWidget);
      expect(find.byIcon(Icons.search_rounded), findsOneWidget);

      // Initially no search query is entered, so services list is not shown automatically
      expect(find.text('ALL AVAILABLE SERVICES'), findsNothing);
    });

    testWidgets('3 & 4. Search filters backend-loaded services by name case-insensitively', (tester) async {
      final observer = TestNavigatorObserver();
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestableWidget(observer: observer));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final searchField = find.byType(TextField);
      expect(searchField, findsOneWidget);

      // Enter lowercase query 'elect'
      await tester.enterText(searchField, 'elect');
      await tester.pumpAndSettle();

      expect(find.text('ALL AVAILABLE SERVICES'), findsOneWidget);
      expect(find.text('Electrical Testing & Certification (EICR)'), findsOneWidget);
      expect(find.text('Electrician'), findsOneWidget);
      expect(find.text('Cleaning'), findsNothing);
      expect(find.text('Plumbing'), findsNothing);

      // Enter UPPERCASE query 'CLEAN'
      await tester.enterText(searchField, 'CLEAN');
      await tester.pumpAndSettle();

      expect(find.text('Cleaning'), findsOneWidget);
      expect(find.text('Electrician'), findsNothing);
    });

    testWidgets('5 & 9 & 10. Selecting a service updates Selected Service Summary, preserves real backend ID, and navigates', (tester) async {
      final observer = TestNavigatorObserver();
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestableWidget(observer: observer));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Search for Electrical Testing
      final searchField = find.byType(TextField);
      await tester.enterText(searchField, 'Electrical');
      await tester.pumpAndSettle();

      // Tap on Electrical Testing & Certification (EICR)
      final serviceRow = find.text('Electrical Testing & Certification (EICR)');
      expect(serviceRow, findsOneWidget);
      await tester.tap(serviceRow);
      await tester.pumpAndSettle();

      // 5. Selected Service Summary appears
      expect(find.text('SELECTED SERVICE'), findsOneWidget);
      expect(find.text('Compliance'), findsOneWidget); // Badge

      // Tap Continue
      final continueButton = find.byType(RfqContinueButtonWidget);
      await tester.ensureVisible(continueButton);
      await tester.tap(continueButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // 10. Navigated to ProjectInformationScreen with correct draft data and real backend ID
      expect(find.byType(ProjectInformationScreen), findsOneWidget);
      final screen = tester.widget<ProjectInformationScreen>(find.byType(ProjectInformationScreen));
      expect(screen.draft.selectedCategory?.id, '2');
      expect(screen.draft.selectedCategory?.name, 'Electrical Testing & Certification (EICR)');
    });

    testWidgets('6. Dropdown collapse and expand interaction', (tester) async {
      final observer = TestNavigatorObserver();
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestableWidget(observer: observer));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final searchField = find.byType(TextField);
      await tester.enterText(searchField, 'Plumb');
      await tester.pumpAndSettle();

      // List is initially expanded
      expect(find.text('Plumbing'), findsOneWidget);
      expect(find.text('Collapse list'), findsOneWidget);

      // Tap Collapse list
      await tester.tap(find.text('Collapse list'));
      await tester.pumpAndSettle();

      // Service rows are hidden, 'Expand list' control is displayed
      expect(find.text('Plumbing'), findsNothing);
      expect(find.text('Expand list'), findsOneWidget);

      // Tap Expand list to re-expand
      await tester.tap(find.text('Expand list'));
      await tester.pumpAndSettle();

      expect(find.text('Plumbing'), findsOneWidget);
      expect(find.text('Collapse list'), findsOneWidget);
    });

    testWidgets('7. Empty search results displays appropriate message', (tester) async {
      final observer = TestNavigatorObserver();
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestableWidget(observer: observer));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final searchField = find.byType(TextField);
      await tester.enterText(searchField, 'nonexistent_service_query');
      await tester.pumpAndSettle();

      expect(find.text('No services found matching "nonexistent_service_query"'), findsOneWidget);
    });

    testWidgets('8. Loading, API failure, and Retry states work', (tester) async {
      final observer = TestNavigatorObserver();
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final failingRepo = MockCategoryRepository()..shouldThrow = true;
      final provider = CategoryProvider(failingRepo);

      await tester.pumpWidget(createTestableWidget(
        observer: observer,
        categoryProvider: provider,
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Enter search query
      final searchField = find.byType(TextField);
      await tester.enterText(searchField, 'elec');
      await tester.pumpAndSettle();

      // Error message and retry button should be visible
      expect(find.text('Failed to load categories. Please try again.'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      // Fix error and tap Retry
      failingRepo.shouldThrow = false;
      failingRepo.customCategories = [
        ServiceCategoryModel(id: 'recovered_99', name: 'Electrician', icon: '', isActive: true),
      ];

      await tester.tap(find.text('Retry'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Results load successfully
      expect(find.text('Electrician'), findsOneWidget);
    });

    testWidgets('11. Quick Fix quantity selection and subtotal still work (Path A)', (tester) async {
      final observer = TestNavigatorObserver();
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestableWidget(observer: observer));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Expand dropdown by tapping header
      final dropdownHeader = find.text('Quick Fix & Minor\nMaintenance');
      await tester.tap(dropdownHeader);
      for (int i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      // Add item (+ Add button)
      final addButton = find.text('+ Add').first;
      await tester.ensureVisible(addButton);
      for (int i = 0; i < 3; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.tap(addButton);
      for (int i = 0; i < 3; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      // Summary bar is updated
      final summaryBar = find.text('1 quick jobs added');
      expect(summaryBar, findsOneWidget);

      // Tap summary bar to proceed to Service Location
      await tester.ensureVisible(summaryBar);
      await tester.tap(summaryBar);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Navigated to ServiceLocationScreen
      expect(find.byType(ServiceLocationScreen), findsOneWidget);
    });

    testWidgets('Validation: shows message when tapping Continue without selection', (tester) async {
      final observer = TestNavigatorObserver();
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestableWidget(observer: observer));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Tap Continue without selection
      final continueButton = find.byType(RfqContinueButtonWidget);
      await tester.ensureVisible(continueButton);
      await tester.tap(continueButton);
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Please select a service category or add a quick fix job to continue.'), findsOneWidget);
      expect(observer.pushedRoutes.length, 1);
    });

    testWidgets('12. UI does not overflow on small mobile screen sizes', (tester) async {
      final observer = TestNavigatorObserver();
      // Compact mobile size: 360 x 640
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestableWidget(observer: observer));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final searchField = find.byType(TextField);
      await tester.enterText(searchField, 'elect');
      await tester.pumpAndSettle();

      expect(find.text('ALL AVAILABLE SERVICES'), findsOneWidget);

      final serviceRow = find.text('Electrical Testing & Certification (EICR)');
      await tester.ensureVisible(serviceRow);
      await tester.tap(serviceRow);
      await tester.pumpAndSettle();

      expect(find.text('SELECTED SERVICE'), findsOneWidget);

      // Verify no RenderFlex overflow exception
      expect(tester.takeException(), isNull);
    });

    testWidgets('13. Quick Fix expansion hides bottom Continue and shows inner Continue', (tester) async {
      final observer = TestNavigatorObserver();
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestableWidget(observer: observer));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Initially, bottom Continue button is visible, no inner Continue button
      expect(find.byType(RfqContinueButtonWidget), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);

      // Expand Quick Fix
      await tester.tap(find.text('Quick Fix & Minor\nMaintenance'));
      await tester.pumpAndSettle();

      // Normal bottom Continue button is HIDDEN
      expect(find.byType(RfqContinueButtonWidget), findsNothing);
      // Only the inner Continue button inside Quick Fix is visible
      expect(find.text('Continue'), findsOneWidget);

      // Attempt to continue with 0 items
      await tester.tap(find.text('Continue'));
      await tester.pump();

      // Validation snackbar shown, no navigation
      expect(find.text('Please select at least one quick fix service to continue.'), findsOneWidget);
      expect(find.byType(ServiceLocationScreen), findsNothing);

      // Add a quick fix service
      await tester.tap(find.text('+ Add').first);
      await tester.pumpAndSettle();

      // Tap inner Continue button
      await tester.tap(find.text('Continue'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Successfully navigated to ServiceLocationScreen (Path A)
      expect(find.byType(ServiceLocationScreen), findsOneWidget);
    });

    testWidgets('14. Switching between Search and Quick Fix flows ensures no competing Continue buttons', (tester) async {
      final observer = TestNavigatorObserver();
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestableWidget(observer: observer));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // 1. In Initial state: 1 Continue button (bottom)
      expect(find.text('Continue'), findsOneWidget);
      expect(find.byType(RfqContinueButtonWidget), findsOneWidget);

      // 2. Expand Quick Fix: 1 Continue button (inside card)
      await tester.tap(find.text('Quick Fix & Minor\nMaintenance'));
      await tester.pumpAndSettle();
      expect(find.text('Continue'), findsOneWidget);
      expect(find.byType(RfqContinueButtonWidget), findsNothing);

      // 3. Tap search to switch to Search flow: Quick Fix collapses, 1 Continue button (bottom)
      final searchField = find.byType(TextField);
      await tester.tap(searchField);
      await tester.pumpAndSettle();

      expect(find.text('Continue'), findsOneWidget);
      expect(find.byType(RfqContinueButtonWidget), findsOneWidget);

      // 4. Type search query: Still only 1 Continue button (bottom)
      await tester.enterText(searchField, 'clean');
      await tester.pumpAndSettle();
      expect(find.text('Continue'), findsOneWidget);
      expect(find.byType(RfqContinueButtonWidget), findsOneWidget);
    });

    testWidgets('15. Category shortcut selection and normal Continue navigation', (tester) async {
      final observer = TestNavigatorObserver();
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestableWidget(observer: observer));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Tap Electrician shortcut
      await tester.tap(find.text('Electrician'));
      await tester.pumpAndSettle();

      // Tap Continue
      final continueButton = find.byType(RfqContinueButtonWidget);
      await tester.ensureVisible(continueButton);
      await tester.tap(continueButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Navigated to ProjectInformationScreen (Category Flow)
      expect(find.byType(ProjectInformationScreen), findsOneWidget);
      final screen = tester.widget<ProjectInformationScreen>(find.byType(ProjectInformationScreen));
      expect(screen.draft.selectedCategory?.name, 'Electrician');
      expect(screen.draft.selectedCategory?.id, '3');
    });

    testWidgets('16. Tapping each available grid shortcut activates Search Services with real backend ID and banner without immediate navigation', (tester) async {
      final observer = TestNavigatorObserver();
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestableWidget(observer: observer));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Test 1: Tap Plumber shortcut -> matches 'Plumbing' (ID: '5')
      expect(find.text('Plumber'), findsOneWidget);
      await tester.tap(find.text('Plumber'));
      await tester.pumpAndSettle();

      // Does not navigate immediately
      expect(observer.pushedRoutes.length, 1);
      // Search view is activated
      expect(find.text('ALL AVAILABLE SERVICES'), findsOneWidget);
      // SELECTED SERVICE banner is displayed
      expect(find.text('SELECTED SERVICE'), findsOneWidget);
      // TextField has category name
      expect(find.widgetWithText(TextField, 'Plumbing'), findsOneWidget);

      // Tap Continue to verify real backend ID in draft
      final continueButton = find.byType(RfqContinueButtonWidget);
      await tester.ensureVisible(continueButton);
      await tester.tap(continueButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(ProjectInformationScreen), findsOneWidget);
      var screen = tester.widget<ProjectInformationScreen>(find.byType(ProjectInformationScreen));
      expect(screen.draft.selectedCategory?.id, '5');
      expect(screen.draft.selectedCategory?.name, 'Plumbing');
    });

    testWidgets('17. AC & Fridge shortcut matches backend HVAC (id: 4) and displays banner', (tester) async {
      final observer = TestNavigatorObserver();
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestableWidget(observer: observer));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Tap AC & Fridge shortcut
      expect(find.text('AC & Fridge'), findsOneWidget);
      await tester.tap(find.text('AC & Fridge'));
      await tester.pumpAndSettle();

      // Does not navigate immediately
      expect(observer.pushedRoutes.length, 1);
      // Matches HVAC in backend data
      expect(find.text('ALL AVAILABLE SERVICES'), findsOneWidget);
      expect(find.text('SELECTED SERVICE'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'HVAC'), findsOneWidget);

      // Tap Continue
      final continueButton = find.byType(RfqContinueButtonWidget);
      await tester.ensureVisible(continueButton);
      await tester.tap(continueButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(ProjectInformationScreen), findsOneWidget);
      final screen = tester.widget<ProjectInformationScreen>(find.byType(ProjectInformationScreen));
      expect(screen.draft.selectedCategory?.id, '4');
      expect(screen.draft.selectedCategory?.name, 'HVAC');
    });

    testWidgets('18. Missing backend category is handled safely without selecting unrelated category', (tester) async {
      final observer = TestNavigatorObserver();
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestableWidget(observer: observer));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // 'Carpenter' is not in the mock backend categories
      expect(find.text('Carpenter'), findsOneWidget);
      await tester.tap(find.text('Carpenter'));
      await tester.pumpAndSettle();

      // Does not navigate immediately
      expect(observer.pushedRoutes.length, 1);
      // Switches to search mode with query populated
      expect(find.widgetWithText(TextField, 'Carpenter'), findsOneWidget);
      // No category is silently selected -> SELECTED SERVICE banner is NOT shown
      expect(find.text('SELECTED SERVICE'), findsNothing);

      // Tapping Continue displays validation message and prevents navigation
      final continueButton = find.byType(RfqContinueButtonWidget);
      await tester.ensureVisible(continueButton);
      await tester.tap(continueButton);
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Please select a service category or add a quick fix job to continue.'), findsOneWidget);
      expect(observer.pushedRoutes.length, 1);
      expect(find.byType(ProjectInformationScreen), findsNothing);
    });

    testWidgets('19. Selection synchronization between dropdown and grid shortcut, and clearing search resets selection', (tester) async {
      final observer = TestNavigatorObserver();
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestableWidget(observer: observer));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // 1. Select Cleaning via Grid shortcut
      await tester.tap(find.text('Cleaning'));
      await tester.pumpAndSettle();

      expect(find.text('SELECTED SERVICE'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Cleaning'), findsOneWidget);

      // 2. Clear search using clear button (Icons.cancel)
      final clearButton = find.byIcon(Icons.cancel);
      expect(clearButton, findsOneWidget);
      await tester.tap(clearButton);
      await tester.pumpAndSettle();

      // State is reset to initial, no category selected
      expect(find.text('SELECTED SERVICE'), findsNothing);
      expect(find.text('Recently booked Services'), findsOneWidget);
      expect(find.text('Plumber'), findsOneWidget);

      // 3. Search for 'Clean' manually in search field
      final searchField = find.byType(TextField);
      await tester.enterText(searchField, 'Clean');
      await tester.pumpAndSettle();

      // Tap Cleaning in dropdown search results
      final cleaningRow = find.text('Cleaning');
      expect(cleaningRow, findsOneWidget);
      await tester.tap(cleaningRow);
      await tester.pumpAndSettle();

      // Banner appears identically
      expect(find.text('SELECTED SERVICE'), findsOneWidget);

      // Tap Continue -> navigates to ProjectInformationScreen with Cleaning (id: '1')
      final continueButton = find.byType(RfqContinueButtonWidget);
      await tester.ensureVisible(continueButton);
      await tester.tap(continueButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(ProjectInformationScreen), findsOneWidget);
      final screen = tester.widget<ProjectInformationScreen>(find.byType(ProjectInformationScreen));
      expect(screen.draft.selectedCategory?.id, '1');
      expect(screen.draft.selectedCategory?.name, 'Cleaning');
    });

    testWidgets('20. Quick Fix flow remains completely separate and unaffected by grid shortcut', (tester) async {
      final observer = TestNavigatorObserver();
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createTestableWidget(observer: observer));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Tapping grid shortcut does NOT activate Quick Fix
      await tester.tap(find.text('Cleaning'));
      await tester.pumpAndSettle();

      // Normal bottom continue is visible
      expect(find.byType(RfqContinueButtonWidget), findsOneWidget);

      // Quick fix card is still present
      final quickFixHeader = find.text('Quick Fix & Minor\nMaintenance');
      expect(quickFixHeader, findsOneWidget);

      // Expand Quick Fix
      await tester.tap(quickFixHeader);
      await tester.pumpAndSettle();

      // Quick Fix is now expanded, inner Continue is visible, bottom continue is hidden
      expect(find.byType(RfqContinueButtonWidget), findsNothing);
      expect(find.text('Continue'), findsOneWidget);

      // Add a quick fix service
      await tester.tap(find.text('+ Add').first);
      await tester.pumpAndSettle();

      // Proceed via inner Continue
      await tester.tap(find.text('Continue'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Successfully navigated to ServiceLocationScreen (Path A), NOT ProjectInformationScreen
      expect(find.byType(ServiceLocationScreen), findsOneWidget);
      expect(find.byType(ProjectInformationScreen), findsNothing);
    });
  });
}
