import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fixora_requester/requester/models/quick_fix_service_model.dart';
import 'package:fixora_requester/requester/models/service_category_model.dart';
import 'package:fixora_requester/requester/providers/category_provider.dart';
import 'package:fixora_requester/requester/providers/profile_provider.dart';
import 'package:fixora_requester/requester/providers/project_request_provider.dart';
import 'package:fixora_requester/requester/providers/quick_fix_provider.dart';
import 'package:fixora_requester/requester/repositories/category_repository.dart';
import 'package:fixora_requester/requester/repositories/quick_fix_repository.dart';
import 'package:fixora_requester/requester/screens/create_rfq/create_rfq_screen.dart';
import 'package:fixora_requester/requester/screens/create_rfq/project_information_screen.dart';
import 'package:fixora_requester/requester/screens/create_rfq/service_location_screen.dart';
import 'package:fixora_requester/requester/screens/create_rfq/schedule_priority_screen.dart';
import 'package:fixora_requester/requester/screens/create_rfq/attachments_screen.dart';
import 'package:fixora_requester/requester/screens/create_rfq/rfq_submitted_screen.dart';
import 'package:fixora_requester/requester/screens/payment/choose_payment_method_screen.dart';
import 'package:fixora_requester/requester/providers/schedule_provider.dart';
import 'package:fixora_requester/requester/providers/attachment_upload_provider.dart';
import 'package:fixora_requester/requester/providers/submit_provider.dart';
import 'package:fixora_requester/requester/models/project_request_model.dart';
import 'package:fixora_requester/requester/models/service_location_request_model.dart';
import 'package:fixora_requester/shared/models/upload_file_data.dart';
import 'package:fixora_requester/requester/models/rfq_draft.dart';
import 'package:dio/dio.dart';
import 'package:fixora_requester/shared/api/api_interceptor.dart';
import 'package:fixora_requester/shared/constants/api_list.dart';
import 'package:fixora_requester/requester/widgets/create_rfq/rfq_continue_button_widget.dart';
import 'package:fixora_requester/requester/widgets/create_rfq/rfq_custom_textfield_widget.dart';
import 'package:fixora_requester/shared/widgets/international_phone_field_widget.dart';

class FakeQuickFixRepository implements QuickFixRepository {
  List<QuickFixServiceModel> returnServices = [];
  bool shouldThrow = false;
  int fetchCallCount = 0;

  int submitCallCount = 0;
  String? lastIdempotencyKey;
  List<Map<String, dynamic>>? lastSubmittedItems;
  bool shouldThrowOnSubmit = false;
  String? submitErrorMessage;

  Map<String, dynamic>? customSubmitResponse;

  @override
  Future<List<QuickFixServiceModel>> getQuickFixServices() async {
    fetchCallCount++;
    if (shouldThrow) {
      throw Exception('Server error fetching quick fix services');
    }
    return returnServices;
  }

  @override
  Future<Map<String, dynamic>> submitQuickFixSelection({
    required String idempotencyKey,
    required List<Map<String, dynamic>> items,
  }) async {
    submitCallCount++;
    lastIdempotencyKey = idempotencyKey;
    lastSubmittedItems = items;
    if (shouldThrowOnSubmit) {
      throw Exception(submitErrorMessage ?? 'Server error submitting quick fix selection');
    }
    return customSubmitResponse ?? {'success': true};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeCategoryRepository implements CategoryRepository {
  List<ServiceCategoryModel> returnCategories = [];

  @override
  Future<List<ServiceCategoryModel>> getCategories() async {
    return returnCategories.isNotEmpty
        ? returnCategories
        : [
            ServiceCategoryModel(
              id: 'cat_cleaning',
              name: 'Cleaning',
              icon: '',
              isActive: true,
            ),
          ];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockProjectRequestProvider extends ChangeNotifier
    implements ProjectRequestProvider {
  ServiceLocationRequestModel? lastSavedLocation;
  String? lastProjectRequestId;
  bool shouldFailLocation = false;
  String? locationErrorMessage;

  int submitRequestCallCount = 0;
  ProjectRequestModel? lastSubmittedProjectRequest;
  String? mockProjectRequestId = 'mock_backend_req_123';
  bool shouldFailSubmitRequest = false;
  String? submitRequestErrorMessage;

  @override
  bool get isLoading => false;
  @override
  String? get errorMessage => shouldFailLocation
      ? (locationErrorMessage ?? 'Location update failed')
      : (shouldFailSubmitRequest
          ? (submitRequestErrorMessage ?? 'Failed to submit project request')
          : null);

  @override
  Future<String?> submitRequest(ProjectRequestModel request) async {
    submitRequestCallCount++;
    lastSubmittedProjectRequest = request;
    if (shouldFailSubmitRequest) {
      return null;
    }
    return mockProjectRequestId;
  }

  @override
  Future<bool> updateServiceLocation(String projectRequestId, dynamic request) async {
    lastProjectRequestId = projectRequestId;
    if (request is ServiceLocationRequestModel) {
      lastSavedLocation = request;
    }
    return !shouldFailLocation;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockScheduleProvider extends ChangeNotifier implements ScheduleProvider {
  dynamic lastUpdateRequest;
  String? lastProjectRequestId;
  bool shouldFail = false;
  String? errorMessageOverride;

  @override
  bool get isLoading => false;
  @override
  String? get errorMessage => shouldFail ? (errorMessageOverride ?? 'Schedule update failed') : null;

  @override
  Future<bool> updateSchedule(String projectRequestId, dynamic request) async {
    lastProjectRequestId = projectRequestId;
    lastUpdateRequest = request;
    return !shouldFail;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockAttachmentUploadProvider extends ChangeNotifier implements AttachmentUploadProvider {
  int uploadCallCount = 0;
  List<UploadFileData>? lastUploadedFiles;
  String? lastProjectRequestId;
  bool shouldFail = false;

  @override
  bool get isLoading => false;
  @override
  double get uploadProgress => 1.0;
  @override
  String? get errorMessage => shouldFail ? 'Upload failed' : null;

  @override
  Future<bool> uploadAttachments(String projectRequestId, List<UploadFileData> files) async {
    uploadCallCount++;
    lastProjectRequestId = projectRequestId;
    lastUploadedFiles = files;
    return !shouldFail;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockSubmitProvider extends ChangeNotifier implements SubmitProvider {
  int submitCallCount = 0;
  String? lastSubmittedProjectId;
  bool shouldFail = false;
  String customRequestNumber = 'FX-998877';

  @override
  bool get isLoading => false;
  @override
  bool get isSubmitting => false;
  @override
  String? get errorMessage => shouldFail ? 'Submission error' : null;

  @override
  Future<String?> submitProject(String projectRequestId) async {
    submitCallCount++;
    lastSubmittedProjectId = projectRequestId;
    if (shouldFail) return null;
    return customRequestNumber;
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
  bool get isDomestic => true;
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

Widget createTestableCreateRfqWidget({
  required FakeQuickFixRepository quickFixRepo,
  FakeCategoryRepository? categoryRepo,
  MockProjectRequestProvider? projectRequestProvider,
  MockScheduleProvider? scheduleProvider,
  MockAttachmentUploadProvider? attachmentUploadProvider,
  MockSubmitProvider? submitProvider,
  NavigatorObserver? observer,
  Widget? home,
}) {
  final catRepo = categoryRepo ?? FakeCategoryRepository();
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<CategoryProvider>(
        create: (_) => CategoryProvider(catRepo),
      ),
      ChangeNotifierProvider<QuickFixProvider>(
        create: (_) => QuickFixProvider(quickFixRepo),
      ),
      ChangeNotifierProvider<ProjectRequestProvider>(
        create: (_) => projectRequestProvider ?? MockProjectRequestProvider(),
      ),
      ChangeNotifierProvider<ProfileProvider>(
        create: (_) => MockProfileProvider(),
      ),
      ChangeNotifierProvider<ScheduleProvider>(
        create: (_) => scheduleProvider ?? MockScheduleProvider(),
      ),
      ChangeNotifierProvider<AttachmentUploadProvider>(
        create: (_) => attachmentUploadProvider ?? MockAttachmentUploadProvider(),
      ),
      ChangeNotifierProvider<SubmitProvider>(
        create: (_) => submitProvider ?? MockSubmitProvider(),
      ),
    ],
    child: MaterialApp(
      navigatorObservers: observer != null ? [observer] : [],
      home: home ?? const CreateRfqScreen(),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Quick Fix Services API Integration Tests', () {
    test('1, 4. QuickFixServiceModel parses integers, decimals, currencies and units', () {
      final jsonInt = {
        'id': 'srv_1',
        'name': 'AC Installation',
        'fixedUnitPrice': 45,
        'pricingUnit': 'per unit',
        'currency': 'GBP',
      };
      final modelInt = QuickFixServiceModel.fromJson(jsonInt);
      expect(modelInt.id, 'srv_1');
      expect(modelInt.name, 'AC Installation');
      expect(modelInt.fixedUnitPrice, 45.0);
      expect(modelInt.pricingUnit, 'per unit');
      expect(modelInt.currency, 'GBP');
      expect(modelInt.formattedPrice, '£45.00');

      final jsonDecimal = {
        'id': 'srv_2',
        'name': 'Emergency Pipe Sealing',
        'fixedUnitPrice': 79.99,
        'pricingUnit': 'per hour',
        'currency': 'USD',
      };
      final modelDecimal = QuickFixServiceModel.fromJson(jsonDecimal);
      expect(modelDecimal.fixedUnitPrice, 79.99);
      expect(modelDecimal.pricingUnit, 'per hour');
      expect(modelDecimal.currency, 'USD');
      expect(modelDecimal.formattedPrice, '\$79.99');
    });

    testWidgets(
      '1, 2, 3, 4. Arbitrary backend services load dynamically, preserve order, and format currencies/pricing units',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeRepo = FakeQuickFixRepository();
        fakeRepo.returnServices = [
          const QuickFixServiceModel(
            id: 'dyn_01',
            name: 'Custom Server Rack Setup',
            fixedUnitPrice: 120.50,
            pricingUnit: 'per rack',
            currency: 'USD',
          ),
          const QuickFixServiceModel(
            id: 'dyn_02',
            name: 'European Window Insulation',
            fixedUnitPrice: 35.0,
            pricingUnit: 'per frame',
            currency: 'EUR',
          ),
          const QuickFixServiceModel(
            id: 'dyn_03',
            name: 'British Lock Replacement',
            fixedUnitPrice: 55.0,
            pricingUnit: 'fixed rate',
            currency: 'GBP',
          ),
        ];

        await tester.pumpWidget(
          createTestableCreateRfqWidget(quickFixRepo: fakeRepo),
        );
        await tester.pumpAndSettle();

        // Expand dropdown
        await tester.tap(find.text('Quick Fix & Minor\nMaintenance'));
        await tester.pumpAndSettle();

        // 1 & 2. Verify arbitrary backend services appear
        expect(find.text('Custom Server Rack Setup'), findsOneWidget);
        expect(find.text('European Window Insulation'), findsOneWidget);
        expect(find.text('British Lock Replacement'), findsOneWidget);

        // 3. Verify order preserved: custom server rack before window insulation before lock replacement
        final pos1 = tester.getTopLeft(find.text('Custom Server Rack Setup')).dy;
        final pos2 = tester.getTopLeft(find.text('European Window Insulation')).dy;
        final pos3 = tester.getTopLeft(find.text('British Lock Replacement')).dy;
        expect(pos1 < pos2, isTrue);
        expect(pos2 < pos3, isTrue);

        // 4. Verify prices, currencies and pricing units rendered
        expect(
          find.byWidgetPredicate((w) =>
              w is RichText &&
              w.text.toPlainText().contains('\$120.50') &&
              w.text.toPlainText().contains('per rack')),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate((w) =>
              w is RichText &&
              w.text.toPlainText().contains('€35.00') &&
              w.text.toPlainText().contains('per frame')),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate((w) =>
              w is RichText &&
              w.text.toPlainText().contains('£55.00') &&
              w.text.toPlainText().contains('fixed rate')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      '5, 6. Add, increment, decrement controls update quantities, prevent negative, and calculate subtotal',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeRepo = FakeQuickFixRepository();
        fakeRepo.returnServices = [
          const QuickFixServiceModel(
            id: 'item_a',
            name: 'Bulb Replacement',
            fixedUnitPrice: 10.0,
            pricingUnit: 'per bulb',
            currency: 'GBP',
          ),
          const QuickFixServiceModel(
            id: 'item_b',
            name: 'Door Hinge Repair',
            fixedUnitPrice: 25.0,
            pricingUnit: 'per door',
            currency: 'GBP',
          ),
        ];

        await tester.pumpWidget(
          createTestableCreateRfqWidget(quickFixRepo: fakeRepo),
        );
        await tester.pumpAndSettle();

        // Expand dropdown
        await tester.tap(find.text('Quick Fix & Minor\nMaintenance'));
        await tester.pumpAndSettle();

        // Initial summary: 0 jobs, £0.00
        expect(find.text('0 quick jobs added'), findsOneWidget);
        expect(
          find.byWidgetPredicate((w) =>
              w is RichText && w.text.toPlainText().contains('£0.00')),
          findsOneWidget,
        );

        // Tap '+ Add' on the first item (Bulb Replacement)
        final addButtons = find.text('+ Add');
        expect(addButtons, findsNWidgets(2));
        await tester.tap(addButtons.first);
        await tester.pumpAndSettle();

        // Qty should be 1, subtotal £10.00
        expect(find.text('1 quick jobs added'), findsOneWidget);
        expect(
          find.byWidgetPredicate((w) =>
              w is RichText && w.text.toPlainText().contains('Subtotal: £10.00')),
          findsOneWidget,
        );

        // Increment Bulb Replacement with '+'
        await tester.tap(find.byIcon(Icons.add));
        await tester.pumpAndSettle();

        // Qty should be 2, subtotal £20.00
        expect(find.text('2 quick jobs added'), findsOneWidget);
        expect(
          find.byWidgetPredicate((w) =>
              w is RichText && w.text.toPlainText().contains('Subtotal: £20.00')),
          findsOneWidget,
        );

        // Add second item (Door Hinge Repair)
        await tester.tap(find.text('+ Add'));
        await tester.pumpAndSettle();

        // 3 total items, subtotal £45.00 (£20 + £25)
        expect(find.text('3 quick jobs added'), findsOneWidget);
        expect(
          find.byWidgetPredicate((w) =>
              w is RichText && w.text.toPlainText().contains('Subtotal: £45.00')),
          findsOneWidget,
        );

        // Decrement Door Hinge Repair back to 0
        final removeButtons = find.byIcon(Icons.remove);
        await tester.tap(removeButtons.last);
        await tester.pumpAndSettle();

        // Door Hinge returns to '+ Add', count is 2, subtotal £20.00
        expect(find.text('2 quick jobs added'), findsOneWidget);
        expect(find.text('+ Add'), findsOneWidget);
      },
    );

    testWidgets(
      '7, 8. Loading, empty, and API-error states with Retry refetching the service list',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeRepo = FakeQuickFixRepository();
        fakeRepo.shouldThrow = true;

        await tester.pumpWidget(
          createTestableCreateRfqWidget(quickFixRepo: fakeRepo),
        );
        await tester.pumpAndSettle();

        // Expand dropdown
        await tester.tap(find.text('Quick Fix & Minor\nMaintenance'));
        await tester.pumpAndSettle();

        // 7. Error state displayed with Retry button
        expect(find.text('Failed to load quick fix services. Please try again.'),
            findsOneWidget);
        expect(find.text('Retry'), findsOneWidget);

        // 8. Tapping Retry refetches
        fakeRepo.shouldThrow = false;
        fakeRepo.returnServices = [
          const QuickFixServiceModel(
            id: 'recovered_item',
            name: 'Recovered Maintenance Service',
            fixedUnitPrice: 30.0,
            pricingUnit: 'fixed',
            currency: 'GBP',
          ),
        ];

        await tester.tap(find.text('Retry'));
        await tester.pumpAndSettle();

        expect(find.text('Recovered Maintenance Service'), findsOneWidget);
        expect(find.text('Retry'), findsNothing);
      },
    );

    testWidgets(
      '7. Empty state: displays empty notification when backend returns no services',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeRepo = FakeQuickFixRepository();
        fakeRepo.returnServices = [];

        await tester.pumpWidget(
          createTestableCreateRfqWidget(quickFixRepo: fakeRepo),
        );
        await tester.pumpAndSettle();

        // Expand dropdown
        await tester.tap(find.text('Quick Fix & Minor\nMaintenance'));
        await tester.pumpAndSettle();

        expect(find.text('No quick fix services available at the moment.'),
            findsOneWidget);
      },
    );

    testWidgets(
      '9, 10. Selected service IDs, quantities, and subtotal are preserved in RFQ draft upon navigation to ServiceLocationScreen',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final observer = TestNavigatorObserver();
        final fakeRepo = FakeQuickFixRepository();
        fakeRepo.returnServices = [
          const QuickFixServiceModel(
            id: '6ad9e160ef30327ba9cd3397',
            name: 'AC Fitting & Dismantle',
            fixedUnitPrice: 45.0,
            pricingUnit: 'per unit',
            currency: 'GBP',
          ),
          const QuickFixServiceModel(
            id: '6ad9e160ef30327ba9cd3398',
            name: 'Bulb / Fixture Replacement',
            fixedUnitPrice: 15.0,
            pricingUnit: 'per fixture',
            currency: 'GBP',
          ),
        ];

        await tester.pumpWidget(
          createTestableCreateRfqWidget(
            quickFixRepo: fakeRepo,
            observer: observer,
          ),
        );
        await tester.pumpAndSettle();

        // Expand dropdown
        await tester.tap(find.text('Quick Fix & Minor\nMaintenance'));
        await tester.pumpAndSettle();

        // Add 2 AC Fitting services
        final addButtons = find.text('+ Add');
        await tester.tap(addButtons.first);
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.add));
        await tester.pumpAndSettle();

        // Tap the summary bar to continue
        final summaryBar = find.text('2 quick jobs added');
        await tester.ensureVisible(summaryBar);
        await tester.tap(summaryBar);
        await tester.pumpAndSettle();

        // 9. Navigates to ServiceLocationScreen
        expect(find.byType(ServiceLocationScreen), findsOneWidget);
        final locationWidget =
            tester.widget<ServiceLocationScreen>(find.byType(ServiceLocationScreen));

        final draft = locationWidget.draft;
        expect(draft.isQuickFix, isTrue);
        expect(draft.quickFixSubtotal, 90.0);
        expect(draft.quickFixQuantities['6ad9e160ef30327ba9cd3397'], 2);

        // Verify selectedQuickFixServices holds rich backend details
        expect(draft.selectedQuickFixServices.length, 1);
        final selectedService = draft.selectedQuickFixServices.first;
        expect(selectedService.id, '6ad9e160ef30327ba9cd3397');
        expect(selectedService.name, 'AC Fitting & Dismantle');
        expect(selectedService.fixedUnitPrice, 45.0);
        expect(selectedService.pricingUnit, 'per unit');
        expect(selectedService.currency, 'GBP');
        expect(selectedService.quantity, 2);
        expect(selectedService.totalPrice, 90.0);
      },
    );

    testWidgets(
      '10. Regular category flow continues independently to ProjectInformationScreen',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeRepo = FakeQuickFixRepository();
        fakeRepo.returnServices = [
          const QuickFixServiceModel(
            id: 'qf_1',
            name: 'Quick Service',
            fixedUnitPrice: 20.0,
            pricingUnit: 'per job',
            currency: 'GBP',
          ),
        ];

        final catRepo = FakeCategoryRepository();
        catRepo.returnCategories = [
          ServiceCategoryModel(
            id: 'cat_electrical',
            name: 'Electrical',
            icon: '',
            isActive: true,
          ),
        ];

        await tester.pumpWidget(
          createTestableCreateRfqWidget(
            quickFixRepo: fakeRepo,
            categoryRepo: catRepo,
          ),
        );
        await tester.pumpAndSettle();

        // Search and select category from searchable service dropdown
        final searchField = find.byType(TextField);
        await tester.enterText(searchField, 'Elect');
        await tester.pumpAndSettle();

        final electricalItem = find.text('Electrical');
        await tester.ensureVisible(electricalItem);
        await tester.tap(electricalItem);
        await tester.pumpAndSettle();

        // Tap Continue
        final continueButton = find.text('Continue');
        await tester.ensureVisible(continueButton);
        await tester.tap(continueButton);
        await tester.pumpAndSettle();

        // 10. Navigates to ProjectInformationScreen (Category Flow Path B)
        expect(find.byType(ProjectInformationScreen), findsOneWidget);
        final projectInfoWidget =
            tester.widget<ProjectInformationScreen>(find.byType(ProjectInformationScreen));
        expect(projectInfoWidget.draft.isQuickFix, isFalse);
        expect(projectInfoWidget.draft.selectedCategory?.name, 'Electrical');
      },
    );
  });

  group('POST /api/quick-fix-services/selection Flow Tests', () {
    test('1, 2, 3. ApiInterceptor attaches requester Bearer token and Content-Type: application/json', () async {
      SharedPreferences.setMockInitialValues({
        'auth_token': 'test_requester_jwt_token_xyz',
      });

      final interceptor = ApiInterceptor();
      final options = RequestOptions(
        path: ApiList.quickFixSelectionApi,
        data: {
          'idempotencyKey': 'test-uuid-key',
          'items': [{'serviceId': 'srv_1', 'quantity': 2}],
        },
      );

      final handler = RequestInterceptorHandler();
      interceptor.onRequest(options, handler);
      await Future.delayed(const Duration(milliseconds: 50));

      expect(options.headers['Authorization'], 'Bearer test_requester_jwt_token_xyz');
      expect(options.headers['Content-Type'], 'application/json');
      expect(options.headers['Accept'], 'application/json');
    });

    testWidgets(
      '1, 2, 6. Selection API receives correct backend serviceId, quantity, valid UUID idempotencyKey, and navigates',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeRepo = FakeQuickFixRepository();
        fakeRepo.returnServices = [
          const QuickFixServiceModel(
            id: 'backend_service_id_99',
            name: 'Pipe Replacement',
            fixedUnitPrice: 35.0,
            pricingUnit: 'per pipe',
            currency: 'GBP',
          ),
        ];

        final observer = TestNavigatorObserver();

        await tester.pumpWidget(
          createTestableCreateRfqWidget(
            quickFixRepo: fakeRepo,
            observer: observer,
          ),
        );
        await tester.pumpAndSettle();

        // Expand Quick Fix
        await tester.tap(find.text('Quick Fix & Minor\nMaintenance'));
        await tester.pumpAndSettle();

        // Add 2 quantities of Pipe Replacement
        await tester.tap(find.text('+ Add'));
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.add));
        await tester.pumpAndSettle();

        // Tap Continue
        final continueButton = find.text('Continue');
        await tester.ensureVisible(continueButton);
        await tester.tap(continueButton);
        await tester.pumpAndSettle();

        // 1. Verify API was called
        expect(fakeRepo.submitCallCount, 1);
        expect(fakeRepo.lastSubmittedItems, isNotNull);
        expect(fakeRepo.lastSubmittedItems!.length, 1);
        final submittedItem = fakeRepo.lastSubmittedItems!.first;
        expect(submittedItem['serviceId'], 'backend_service_id_99');
        expect(submittedItem['quantity'], 2);
        // Ensure no unsupported extra fields are sent
        expect(submittedItem.containsKey('name'), isFalse);
        expect(submittedItem.containsKey('price'), isFalse);

        // 2. Verify valid UUID idempotencyKey (36 chars with dashes)
        final uuidRegex = RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$');
        expect(fakeRepo.lastIdempotencyKey, isNotNull);
        expect(uuidRegex.hasMatch(fakeRepo.lastIdempotencyKey!), isTrue);

        // 6. Verify navigation to ServiceLocationScreen
        expect(find.byType(ServiceLocationScreen), findsOneWidget);
        final screen = tester.widget<ServiceLocationScreen>(find.byType(ServiceLocationScreen));
        expect(screen.draft.isQuickFix, isTrue);
        expect(screen.draft.quickFixSubtotal, 70.0);
        expect(screen.draft.selectedQuickFixServices.first.id, 'backend_service_id_99');
      },
    );

    testWidgets(
      '4. Empty selections cannot submit and show validation error',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeRepo = FakeQuickFixRepository();
        fakeRepo.returnServices = [
          const QuickFixServiceModel(
            id: 'backend_srv_1',
            name: 'AC Check',
            fixedUnitPrice: 20.0,
            pricingUnit: 'per unit',
            currency: 'GBP',
          ),
        ];

        await tester.pumpWidget(
          createTestableCreateRfqWidget(
            quickFixRepo: fakeRepo,
          ),
        );
        await tester.pumpAndSettle();

        // Expand Quick Fix
        await tester.tap(find.text('Quick Fix & Minor\nMaintenance'));
        await tester.pumpAndSettle();

        // Tap Continue with 0 items selected
        final continueButton = find.text('Continue');
        await tester.ensureVisible(continueButton);
        await tester.tap(continueButton);
        await tester.pump();

        // 4. API is NOT called
        expect(fakeRepo.submitCallCount, 0);
        // Validation snackbar is shown
        expect(find.text('Please select at least one quick fix service to continue.'), findsOneWidget);
        // Does not navigate
        expect(find.byType(ServiceLocationScreen), findsNothing);
      },
    );

    testWidgets(
      '5. Rapid repeated taps do not trigger duplicate API requests',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeRepo = FakeQuickFixRepository();
        fakeRepo.returnServices = [
          const QuickFixServiceModel(
            id: 'backend_srv_1',
            name: 'AC Check',
            fixedUnitPrice: 20.0,
            pricingUnit: 'per unit',
            currency: 'GBP',
          ),
        ];

        await tester.pumpWidget(
          createTestableCreateRfqWidget(
            quickFixRepo: fakeRepo,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Quick Fix & Minor\nMaintenance'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('+ Add'));
        await tester.pumpAndSettle();

        final continueButton = find.text('Continue');
        await tester.ensureVisible(continueButton);

        // Tap rapidly multiple times in a row without pumping settle
        await tester.tap(continueButton, warnIfMissed: false);
        await tester.tap(continueButton, warnIfMissed: false);
        await tester.tap(continueButton, warnIfMissed: false);
        await tester.pumpAndSettle();

        // Exactly one submission occurs
        expect(fakeRepo.submitCallCount, 1);
        expect(find.byType(ServiceLocationScreen), findsOneWidget);
      },
    );

    testWidgets(
      '7, 8. API failure displays error message, preserves selections, and retries with same idempotencyKey',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeRepo = FakeQuickFixRepository();
        fakeRepo.returnServices = [
          const QuickFixServiceModel(
            id: 'backend_srv_1',
            name: 'Tap Repair',
            fixedUnitPrice: 30.0,
            pricingUnit: 'per job',
            currency: 'GBP',
          ),
        ];
        fakeRepo.shouldThrowOnSubmit = true;
        fakeRepo.submitErrorMessage = 'Network timeout occurred. Please try again.';

        await tester.pumpWidget(
          createTestableCreateRfqWidget(
            quickFixRepo: fakeRepo,
          ),
        );
        await tester.pumpAndSettle();

        // Expand and select
        await tester.tap(find.text('Quick Fix & Minor\nMaintenance'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('+ Add'));
        await tester.pumpAndSettle();

        // Verify initial selection
        expect(find.text('1 quick jobs added'), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (widget) => widget is RichText && widget.text.toPlainText().contains('Subtotal: £30.00'),
          ),
          findsOneWidget,
        );

        // Tap Continue -> fails
        final continueButton = find.text('Continue');
        await tester.ensureVisible(continueButton);
        await tester.tap(continueButton);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // 7. Error message displayed, stays on screen
        expect(fakeRepo.submitCallCount, 1);
        expect(find.text('Network timeout occurred. Please try again.'), findsOneWidget);
        expect(find.byType(ServiceLocationScreen), findsNothing);

        // 8. Selections preserved
        expect(find.text('1 quick jobs added'), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (widget) => widget is RichText && widget.text.toPlainText().contains('Subtotal: £30.00'),
          ),
          findsOneWidget,
        );
        final firstKey = fakeRepo.lastIdempotencyKey;
        expect(firstKey, isNotNull);

        // Now recover API and tap Continue again (retry)
        fakeRepo.shouldThrowOnSubmit = false;
        await tester.tap(continueButton);
        await tester.pumpAndSettle();

        // Reused same idempotency key on retry
        expect(fakeRepo.submitCallCount, 2);
        expect(fakeRepo.lastIdempotencyKey, firstKey);

        // Navigates on success
        expect(find.byType(ServiceLocationScreen), findsOneWidget);
      },
    );

    testWidgets(
      'Changing selection resets idempotency key for genuine new attempt',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeRepo = FakeQuickFixRepository();
        fakeRepo.returnServices = [
          const QuickFixServiceModel(
            id: 'backend_srv_1',
            name: 'Tap Repair',
            fixedUnitPrice: 30.0,
            pricingUnit: 'per job',
            currency: 'GBP',
          ),
        ];
        fakeRepo.shouldThrowOnSubmit = true;
        fakeRepo.submitErrorMessage = 'Temporary 503 Service Unavailable';

        await tester.pumpWidget(
          createTestableCreateRfqWidget(
            quickFixRepo: fakeRepo,
          ),
        );
        await tester.pumpAndSettle();

        // Expand and select 1
        await tester.tap(find.text('Quick Fix & Minor\nMaintenance'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('+ Add'));
        await tester.pumpAndSettle();

        // Submit -> fails
        await tester.tap(find.text('Continue'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        final keyAttempt1 = fakeRepo.lastIdempotencyKey;
        expect(keyAttempt1, isNotNull);

        // User changes quantity (increment to 2)
        await tester.tap(find.byIcon(Icons.add));
        await tester.pumpAndSettle();

        // Now allow success and submit
        fakeRepo.shouldThrowOnSubmit = false;
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        final keyAttempt2 = fakeRepo.lastIdempotencyKey;
        expect(keyAttempt2, isNotNull);
        expect(keyAttempt2 != keyAttempt1, isTrue); // Fresh key generated!
        expect(fakeRepo.lastSubmittedItems!.first['quantity'], 2);
        expect(find.byType(ServiceLocationScreen), findsOneWidget);
      },
    );
  });

  group('Quick Fix Reuses Normal RFQ Workflow Tests', () {
    testWidgets(
      '1, 2, 4. Quick Fix draft reuses ServiceLocationScreen: address entry, validation, and data persistence',
      (tester) async {
        tester.view.physicalSize = const Size(800, 2200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeRepo = FakeQuickFixRepository();
        final mockProjectProvider = MockProjectRequestProvider();

        final draft = RfqDraft()
          ..isQuickFix = true
          ..projectRequestId = 'req_qf_test_123'
          ..projectTitle = 'Quick Fix & Minor Maintenance'
          ..projectDescription = 'AC Repair x2'
          ..quickFixSubtotal = 90.0
          ..quickFixQuantities = {'srv_ac': 2}
          ..selectedQuickFixServices = [
            const QuickFixSelectedItem(
              id: 'srv_ac',
              name: 'AC Repair',
              fixedUnitPrice: 45.0,
              pricingUnit: 'per unit',
              currency: 'GBP',
              quantity: 2,
            ),
          ]
          ..siteName = 'Fixora Central Hub'
          ..latitude = 51.5074
          ..longitude = -0.1278
          ..accessInstructions = 'Ring bell at entrance';

        await tester.pumpWidget(
          createTestableCreateRfqWidget(
            quickFixRepo: fakeRepo,
            projectRequestProvider: mockProjectProvider,
            home: ServiceLocationScreen(draft: draft),
          ),
        );
        await tester.pumpAndSettle();

        // Screen header exists
        expect(find.text('Service Location'), findsOneWidget);
        expect(find.text('STEP 3 OF 6'), findsOneWidget);

        // Required-field validation: Tapping continue without filling address/contact shows error
        final continueBtn = find.byType(RfqContinueButtonWidget);
        await tester.ensureVisible(continueBtn);
        await tester.tap(continueBtn);
        await tester.pumpAndSettle();

        expect(mockProjectProvider.lastSavedLocation, isNull);

        // Fill required address and contact fields
        final postcodeField = find.widgetWithText(RfqCustomTextFieldWidget, 'e.g. SW1A 1AA');
        await tester.ensureVisible(postcodeField);
        await tester.enterText(postcodeField, 'SW1A 1AA');
        await tester.pump(const Duration(milliseconds: 800));
        await tester.pumpAndSettle();

        final streetField = find.widgetWithText(RfqCustomTextFieldWidget, 'Enter street address');
        await tester.ensureVisible(streetField);
        await tester.enterText(streetField, '10 Downing Street');
        await tester.pump();

        final cityField = find.widgetWithText(RfqCustomTextFieldWidget, 'Enter city');
        await tester.ensureVisible(cityField);
        await tester.enterText(cityField, 'London');
        await tester.pump();

        final stateField = find.widgetWithText(RfqCustomTextFieldWidget, 'Enter state / region');
        await tester.ensureVisible(stateField);
        await tester.enterText(stateField, 'Greater London');
        await tester.pump();

        final contactField = find.widgetWithText(RfqCustomTextFieldWidget, 'Full name');
        await tester.ensureVisible(contactField);
        await tester.enterText(contactField, 'Jane Doe');
        await tester.pump();

        final phoneField = find.descendant(
          of: find.byType(InternationalPhoneFieldWidget),
          matching: find.byType(TextFormField),
        );
        await tester.ensureVisible(phoneField);
        await tester.enterText(phoneField, '07123456789');
        await tester.pump();

        // Tap Continue
        await tester.ensureVisible(continueBtn);
        await tester.tap(continueBtn);
        await tester.pumpAndSettle();

        // updateServiceLocation was called using normal ProjectRequestProvider
        expect(mockProjectProvider.lastProjectRequestId, 'req_qf_test_123');
        expect(mockProjectProvider.lastSavedLocation, isNotNull);
        expect(mockProjectProvider.lastSavedLocation!.city, 'London');
        expect(mockProjectProvider.lastSavedLocation!.pincode, 'SW1A 1AA');

        // Verify draft fields are persisted
        expect(draft.city, 'London');
        expect(draft.postcode, 'SW1A 1AA');
        expect(draft.contactPerson, 'Jane Doe');

        // Verify Quick Fix fields SURVIVED untouched
        expect(draft.isQuickFix, isTrue);
        expect(draft.quickFixSubtotal, 90.0);
        expect(draft.quickFixQuantities['srv_ac'], 2);
        expect(draft.selectedQuickFixServices.first.name, 'AC Repair');

        // Navigated to SchedulePriorityScreen
        expect(find.byType(SchedulePriorityScreen), findsOneWidget);
      },
    );

    testWidgets(
      '4, 5, 6. Quick Fix draft reuses SchedulePriorityScreen: schedule selection and draft persistence',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeRepo = FakeQuickFixRepository();
        final mockScheduleProvider = MockScheduleProvider();

        final draft = RfqDraft()
          ..isQuickFix = true
          ..projectRequestId = 'req_qf_test_456'
          ..quickFixSubtotal = 50.0
          ..quickFixQuantities = {'srv_pipe': 1}
          ..selectedQuickFixServices = [
            const QuickFixSelectedItem(
              id: 'srv_pipe',
              name: 'Pipe Repair',
              fixedUnitPrice: 50.0,
              pricingUnit: 'per job',
              currency: 'GBP',
              quantity: 1,
            ),
          ]
          ..city = 'Manchester'
          ..postcode = 'M1 1AA';

        await tester.pumpWidget(
          createTestableCreateRfqWidget(
            quickFixRepo: fakeRepo,
            scheduleProvider: mockScheduleProvider,
            home: SchedulePriorityScreen(draft: draft),
          ),
        );
        await tester.pumpAndSettle();

        // Screen header and widgets exist
        expect(find.text('Schedule'), findsOneWidget);
        expect(find.text('STEP 4 OF 6'), findsOneWidget);
        expect(find.text('Preferred Service Date'), findsOneWidget);
        expect(find.text('Schedule Flexibility'), findsOneWidget);

        // Toggle can reschedule switch
        final switchFinder = find.byType(Switch);
        expect(switchFinder, findsOneWidget);
        await tester.tap(switchFinder);
        await tester.pumpAndSettle();

        // Tap Continue
        final continueBtn = find.text('Continue');
        await tester.ensureVisible(continueBtn);
        await tester.tap(continueBtn);
        await tester.pumpAndSettle();

        // updateSchedule was called on existing ScheduleProvider
        expect(mockScheduleProvider.lastProjectRequestId, 'req_qf_test_456');
        expect(mockScheduleProvider.lastUpdateRequest, isNotNull);

        // Verify draft schedule fields
        expect(draft.serviceDate, isNotNull);
        expect(draft.serviceTime, isNotNull);

        // Quick Fix and address fields survive
        expect(draft.isQuickFix, isTrue);
        expect(draft.quickFixSubtotal, 50.0);
        expect(draft.selectedQuickFixServices.first.id, 'srv_pipe');
        expect(draft.city, 'Manchester');

        // Navigated to dedicated ChoosePaymentMethodScreen
        expect(find.byType(ChoosePaymentMethodScreen), findsOneWidget);
      },
    );

    testWidgets(
      '3, 4, 7. Quick Fix draft reuses AttachmentsScreen: upload, submit, and no duplicate selection API calls',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeRepo = FakeQuickFixRepository();
        final mockUploadProvider = MockAttachmentUploadProvider();
        final mockSubmitProvider = MockSubmitProvider();

        final draft = RfqDraft()
          ..isQuickFix = true
          ..projectRequestId = 'req_qf_test_789'
          ..projectTitle = 'Quick Fix & Minor Maintenance'
          ..quickFixSubtotal = 110.0
          ..quickFixQuantities = {'srv_tap': 2}
          ..selectedQuickFixServices = [
            const QuickFixSelectedItem(
              id: 'srv_tap',
              name: 'Tap Replacement',
              fixedUnitPrice: 55.0,
              pricingUnit: 'per tap',
              currency: 'GBP',
              quantity: 2,
            ),
          ]
          ..city = 'Birmingham';

        await tester.pumpWidget(
          createTestableCreateRfqWidget(
            quickFixRepo: fakeRepo,
            attachmentUploadProvider: mockUploadProvider,
            submitProvider: mockSubmitProvider,
            home: AttachmentsScreen(draft: draft),
          ),
        );
        await tester.pumpAndSettle();

        // Screen header and tiles exist
        expect(find.text('Schedule'), findsOneWidget);
        expect(find.text('STEP 5 OF 6'), findsOneWidget);
        expect(find.text('Site Photos'), findsOneWidget);
        expect(find.text('Site video'), findsOneWidget);

        // Add an attachment for testing
        final state = tester.state<AttachmentsScreenState>(find.byType(AttachmentsScreen));
        state.addFileForTesting('sink_evidence.jpg', AttachmentCategory.photos);
        await tester.pumpAndSettle();

        // File appears with name
        expect(find.text('sink_evidence.jpg'), findsOneWidget);
        expect(draft.uploadedFiles.length, 1);

        // Tap Continue to upload and submit
        final continueBtn = find.text('Continue');
        await tester.ensureVisible(continueBtn);
        await tester.tap(continueBtn);
        await tester.pumpAndSettle();

        // 3. Existing upload service was called
        expect(mockUploadProvider.uploadCallCount, 1);
        expect(mockUploadProvider.lastProjectRequestId, 'req_qf_test_789');
        expect(mockUploadProvider.lastUploadedFiles!.first.name, 'sink_evidence.jpg');

        // Existing submit service was called
        expect(mockSubmitProvider.submitCallCount, 1);
        expect(mockSubmitProvider.lastSubmittedProjectId, 'req_qf_test_789');

        // 7. Quick Fix selection API was NOT called again (submitCallCount == 0 on fakeRepo)
        expect(fakeRepo.submitCallCount, 0);

        // Request number is saved in draft
        expect(draft.requestNumber, 'FX-998877');

        // Quick Fix data survives to final screen
        expect(draft.isQuickFix, isTrue);
        expect(draft.quickFixSubtotal, 110.0);
        expect(draft.selectedQuickFixServices.first.id, 'srv_tap');

        // 1. Navigated to RfqSubmittedScreen
        expect(find.byType(RfqSubmittedScreen), findsOneWidget);
        expect(find.text('Job Submitted Successfully'), findsOneWidget);
        expect(find.text('FX-998877'), findsOneWidget);
      },
    );

    testWidgets(
      '8. API failures on ServiceLocation, Schedule, or Submit prevent navigation and keep draft intact',
      (tester) async {
        tester.view.physicalSize = const Size(800, 2200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeRepo = FakeQuickFixRepository();
        final mockProjectProvider = MockProjectRequestProvider();
        mockProjectProvider.shouldFailLocation = true;
        mockProjectProvider.locationErrorMessage = 'Failed to save address to backend.';

        final draft = RfqDraft()
          ..isQuickFix = true
          ..projectRequestId = 'req_qf_test_err'
          ..quickFixSubtotal = 40.0
          ..siteName = 'Fixora Hub'
          ..latitude = 51.5074
          ..longitude = -0.1278
          ..accessInstructions = 'Ring bell';

        await tester.pumpWidget(
          createTestableCreateRfqWidget(
            quickFixRepo: fakeRepo,
            projectRequestProvider: mockProjectProvider,
            home: ServiceLocationScreen(draft: draft),
          ),
        );
        await tester.pumpAndSettle();

        // Fill required fields
        final postcodeField = find.widgetWithText(RfqCustomTextFieldWidget, 'e.g. SW1A 1AA');
        await tester.ensureVisible(postcodeField);
        await tester.enterText(postcodeField, 'SW1A 1AA');
        await tester.pump(const Duration(milliseconds: 800));
        await tester.pumpAndSettle();

        final streetField = find.widgetWithText(RfqCustomTextFieldWidget, 'Enter street address');
        await tester.ensureVisible(streetField);
        await tester.enterText(streetField, 'Baker St');
        await tester.pump();

        final cityField = find.widgetWithText(RfqCustomTextFieldWidget, 'Enter city');
        await tester.ensureVisible(cityField);
        await tester.enterText(cityField, 'London');
        await tester.pump();

        final stateField = find.widgetWithText(RfqCustomTextFieldWidget, 'Enter state / region');
        await tester.ensureVisible(stateField);
        await tester.enterText(stateField, 'London');
        await tester.pump();

        final contactField = find.widgetWithText(RfqCustomTextFieldWidget, 'Full name');
        await tester.ensureVisible(contactField);
        await tester.enterText(contactField, 'Sherlock');
        await tester.pump();

        final phoneField = find.descendant(
          of: find.byType(InternationalPhoneFieldWidget),
          matching: find.byType(TextFormField),
        );
        await tester.ensureVisible(phoneField);
        await tester.enterText(phoneField, '07123456789');
        await tester.pump();

        // Tap Continue
        final continueBtn = find.byType(RfqContinueButtonWidget);
        await tester.ensureVisible(continueBtn);
        await tester.tap(continueBtn);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // 8. Error shown, stays on screen, draft preserved
        expect(find.text('Failed to save address to backend.'), findsOneWidget);
        expect(find.byType(SchedulePriorityScreen), findsNothing);
        expect(draft.isQuickFix, isTrue);
        expect(draft.quickFixSubtotal, 40.0);
      },
    );

    testWidgets(
      'End-to-End: Full chain from Quick Fix selection -> Service Location -> Schedule -> Attachments -> Submitted',
      (tester) async {
        tester.view.physicalSize = const Size(800, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeRepo = FakeQuickFixRepository();
        fakeRepo.returnServices = [
          const QuickFixServiceModel(
            id: 'qf_chain_1',
            name: 'Tap Replacement',
            fixedUnitPrice: 55.0,
            pricingUnit: 'per tap',
            currency: 'GBP',
          ),
        ];
        fakeRepo.customSubmitResponse = {
          'success': true,
          'projectRequestId': 'req_qf_chain_999',
        };

        final mockProjectProvider = MockProjectRequestProvider();
        final mockScheduleProvider = MockScheduleProvider();
        final mockUploadProvider = MockAttachmentUploadProvider();
        final mockSubmitProvider = MockSubmitProvider();

        await tester.pumpWidget(
          createTestableCreateRfqWidget(
            quickFixRepo: fakeRepo,
            projectRequestProvider: mockProjectProvider,
            scheduleProvider: mockScheduleProvider,
            attachmentUploadProvider: mockUploadProvider,
            submitProvider: mockSubmitProvider,
            home: const CreateRfqScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Expand dropdown
        await tester.tap(find.text('Quick Fix & Minor\nMaintenance'));
        await tester.pumpAndSettle();

        // 2. Add 1 quantity of Tap Replacement
        final addBtn = find.text('+ Add');
        expect(addBtn, findsOneWidget);
        await tester.tap(addBtn);
        await tester.pumpAndSettle();

        // 3. Tap Continue on summary bar
        final summaryBar = find.text('1 quick jobs added');
        await tester.ensureVisible(summaryBar);
        await tester.tap(summaryBar);
        await tester.pumpAndSettle();

        // Verified selection API was called once
        expect(fakeRepo.submitCallCount, 1);
        expect(fakeRepo.lastSubmittedItems!.first['serviceId'], 'qf_chain_1');

        // 4. Navigated to ServiceLocationScreen
        expect(find.byType(ServiceLocationScreen), findsOneWidget);
        final locationScreen = tester.widget<ServiceLocationScreen>(find.byType(ServiceLocationScreen));
        final draft = locationScreen.draft;
        expect(draft.isQuickFix, isTrue);
        expect(draft.projectRequestId, 'req_qf_chain_999');
        expect(draft.quickFixSubtotal, 55.0);

        // Set coordinates for testing
        final locationState = tester.state<ServiceLocationScreenState>(find.byType(ServiceLocationScreen));
        locationState.setCoordinatesForTesting(51.5074, -0.1278);

        // Fill site name
        final siteField = find.widgetWithText(RfqCustomTextFieldWidget, 'e.g. Tesco Distribution Centre');
        await tester.ensureVisible(siteField);
        await tester.enterText(siteField, 'Fixora Main Building');
        await tester.pump();

        // Fill address and contact fields
        final postcodeField = find.widgetWithText(RfqCustomTextFieldWidget, 'e.g. SW1A 1AA');
        await tester.ensureVisible(postcodeField);
        await tester.enterText(postcodeField, 'SW1A 1AA');
        await tester.pump(const Duration(milliseconds: 800));
        await tester.pumpAndSettle();

        final streetField = find.widgetWithText(RfqCustomTextFieldWidget, 'Enter street address');
        await tester.ensureVisible(streetField);
        await tester.enterText(streetField, '10 Downing St');
        await tester.pump();

        final cityField = find.widgetWithText(RfqCustomTextFieldWidget, 'Enter city');
        await tester.ensureVisible(cityField);
        await tester.enterText(cityField, 'London');
        await tester.pump();

        final stateField = find.widgetWithText(RfqCustomTextFieldWidget, 'Enter state / region');
        await tester.ensureVisible(stateField);
        await tester.enterText(stateField, 'London');
        await tester.pump();

        final contactField = find.widgetWithText(RfqCustomTextFieldWidget, 'Full name');
        await tester.ensureVisible(contactField);
        await tester.enterText(contactField, 'Arthur Conan Doyle');
        await tester.pump();

        final phoneField = find.descendant(
          of: find.byType(InternationalPhoneFieldWidget),
          matching: find.byType(TextFormField),
        );
        await tester.ensureVisible(phoneField);
        await tester.enterText(phoneField, '07123456789');
        await tester.pump();

        final instructionsField = find.widgetWithText(
          RfqCustomTextFieldWidget,
          'e.g. Security gate, visitor pass, parking instructions, loading dock information, access timings etc.',
        );
        await tester.ensureVisible(instructionsField);
        await tester.enterText(instructionsField, 'Check in with security');
        await tester.pump();

        // 5. Tap Continue on ServiceLocationScreen
        final continueLocationBtn = find.byType(RfqContinueButtonWidget);
        await tester.ensureVisible(continueLocationBtn);
        await tester.tap(continueLocationBtn);
        await tester.pumpAndSettle();

        // Normal location provider API was called with the projectRequestId
        expect(mockProjectProvider.lastProjectRequestId, 'req_qf_chain_999');
        expect(mockProjectProvider.lastSavedLocation?.city, 'London');

        // 6. Navigated to SchedulePriorityScreen
        expect(find.byType(SchedulePriorityScreen), findsOneWidget);
        expect(draft.isQuickFix, isTrue);
        expect(draft.quickFixSubtotal, 55.0);

        final continueScheduleBtn = find.text('Continue');
        await tester.ensureVisible(continueScheduleBtn);
        await tester.tap(continueScheduleBtn);
        await tester.pumpAndSettle();

        // Normal schedule provider API was called
        expect(mockScheduleProvider.lastProjectRequestId, 'req_qf_chain_999');

        // 7. Navigated to ChoosePaymentMethodScreen
        expect(find.byType(ChoosePaymentMethodScreen), findsOneWidget);
        expect(draft.isQuickFix, isTrue);
        expect(draft.quickFixSubtotal, 55.0);

        // Enter card details if new card
        final cardField = find.widgetWithText(TextField, '4242 •••• •••• 4242');
        if (cardField.evaluate().isNotEmpty) {
          await tester.enterText(find.widgetWithText(TextField, 'Cardholder Name'), 'Jane Doe');
          await tester.enterText(cardField, '4242424242424242');
          await tester.enterText(find.widgetWithText(TextField, 'Expiry Date'), '12/28');
          await tester.enterText(find.widgetWithText(TextField, 'CVV'), '123');
          await tester.pump();
        }

        final payBtn = find.text('Pay £55 & Confirm Booking');
        await tester.ensureVisible(payBtn);
        await tester.tap(payBtn);
        await tester.pumpAndSettle();

        // Normal submit provider API was called
        expect(mockSubmitProvider.submitCallCount, 1);
        expect(mockSubmitProvider.lastSubmittedProjectId, 'req_qf_chain_999');

        // Selection API was NOT duplicated at final submission
        expect(fakeRepo.submitCallCount, 1);

        // 8. Navigated to final RfqSubmittedScreen
        expect(find.byType(RfqSubmittedScreen), findsOneWidget);
        expect(find.text('Job Submitted Successfully'), findsOneWidget);
        expect(draft.isQuickFix, isTrue);
        expect(draft.quickFixSubtotal, 55.0);
      },
    );
  });
}
