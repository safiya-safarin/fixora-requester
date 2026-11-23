import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fixora_requester/requester/screens/create_rfq/create_rfq_screen.dart';
import 'package:fixora_requester/requester/screens/create_rfq/recently_booked_services_screen.dart';
import 'package:fixora_requester/requester/widgets/create_rfq/recent_item_widget.dart';
import 'package:fixora_requester/requester/models/rfq_list_model.dart';
import 'package:fixora_requester/requester/models/service_category_model.dart';
import 'package:fixora_requester/requester/providers/category_provider.dart';
import 'package:fixora_requester/requester/providers/rfq_list_provider.dart';
import 'package:fixora_requester/requester/repositories/category_repository.dart';

class MockCategoryRepository implements CategoryRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<List<ServiceCategoryModel>> getCategories() async {
    return [
      ServiceCategoryModel(id: '1', name: 'Cleaning', icon: '', isActive: true),
      ServiceCategoryModel(id: '3', name: 'Electrician', icon: '', isActive: true),
      ServiceCategoryModel(id: '4', name: 'HVAC', icon: '', isActive: true),
      ServiceCategoryModel(id: '5', name: 'Plumbing', icon: '', isActive: true),
    ];
  }
}

class FakeRfqListProvider extends ChangeNotifier implements RfqListProvider {
  bool _isLoading = false;
  @override
  bool get isLoading => _isLoading;

  bool _hasLoadedRfqs = false;
  @override
  bool get hasLoadedRfqs => _hasLoadedRfqs;

  String? _errorMessage;
  @override
  String? get errorMessage => _errorMessage;

  List<RfqListModel> _allRfqs = [];
  @override
  List<RfqListModel> get allRfqs => _allRfqs;

  int fetchCount = 0;

  void setMockData({
    required List<RfqListModel> rfqs,
    bool isLoading = false,
    String? errorMessage,
  }) {
    _allRfqs = rfqs;
    _isLoading = isLoading;
    _errorMessage = errorMessage;
    _hasLoadedRfqs = true;
    notifyListeners();
  }

  void setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void setError(String? error) {
    _errorMessage = error;
    _isLoading = false;
    notifyListeners();
  }

  @override
  Future<void> fetchRfqs({bool force = false}) async {
    fetchCount++;
    notifyListeners();
  }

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

Widget createTestableWidget({
  required NavigatorObserver observer,
  required FakeRfqListProvider rfqProvider,
}) {
  final catRepo = MockCategoryRepository();
  final catProvider = CategoryProvider(catRepo);

  return MultiProvider(
    providers: [
      ChangeNotifierProvider<CategoryProvider>.value(value: catProvider),
      ChangeNotifierProvider<RfqListProvider>.value(value: rfqProvider),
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

  group('Recently Booked Services & View All Tests', () {
    final sampleRfqs = [
      RfqListModel(
        rfqId: 'rfq-1',
        service: 'Deep Cleaning',
        projectTitle: 'Full house deep clean',
        status: 'completed',
        sentAt: DateTime(2026, 10, 20),
      ),
      RfqListModel(
        rfqId: 'rfq-2',
        service: 'Wiring Repair',
        projectTitle: 'Main board inspection',
        status: 'open',
        sentAt: DateTime(2026, 10, 19),
      ),
      RfqListModel(
        rfqId: 'rfq-3',
        service: 'Plumbing',
        projectTitle: 'Pipe replacement',
        status: 'pending',
        sentAt: DateTime(2026, 10, 18),
      ),
      RfqListModel(
        rfqId: 'rfq-4',
        service: 'HVAC',
        projectTitle: 'AC tune-up',
        status: 'cancelled',
        sentAt: DateTime(2026, 10, 17),
      ),
      RfqListModel(
        rfqId: 'rfq-5',
        service: 'Electrician',
        projectTitle: 'Socket installation',
        status: null, // missing status
        sentAt: DateTime(2026, 10, 16),
      ),
    ];

    test('1. Status completion logic: only completed status evaluates to true', () {
      expect(RecentBookingCardWidget.isCompleted(sampleRfqs[0]), isTrue); // completed
      expect(RecentBookingCardWidget.isCompleted(sampleRfqs[1]), isFalse); // open
      expect(RecentBookingCardWidget.isCompleted(sampleRfqs[2]), isFalse); // pending
      expect(RecentBookingCardWidget.isCompleted(sampleRfqs[3]), isFalse); // cancelled
      expect(RecentBookingCardWidget.isCompleted(sampleRfqs[4]), isFalse); // missing / null status

      // Extra case insensitivity check
      final upperCompleted = RfqListModel(rfqId: '6', status: 'COMPLETED');
      expect(RecentBookingCardWidget.isCompleted(upperCompleted), isTrue);

      final otherStatus = RfqListModel(rfqId: '7', status: 'in-progress');
      expect(RecentBookingCardWidget.isCompleted(otherStatus), isFalse);
    });

    testWidgets('2. Completed request renders light teal checkmark badge; non-completed does not', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                RecentBookingCardWidget(rfq: sampleRfqs[0]), // completed
                RecentBookingCardWidget(rfq: sampleRfqs[1]), // open
              ],
            ),
          ),
        ),
      );

      // Only 1 checkmark icon for sampleRfqs[0]
      expect(find.byIcon(Icons.check), findsOneWidget);
    });

    testWidgets('3. Homepage preview displays at most 2 items from real user booking history', (tester) async {
      final observer = TestNavigatorObserver();
      final rfqProvider = FakeRfqListProvider()
        ..setMockData(rfqs: sampleRfqs);

      await tester.pumpWidget(createTestableWidget(
        observer: observer,
        rfqProvider: rfqProvider,
      ));
      await tester.pumpAndSettle();

      // Header is rendered
      expect(find.text('Recently booked Services'), findsOneWidget);
      expect(find.text('Most booked this week'), findsOneWidget);

      // Only the first 2 items sorted by date appear in preview
      expect(find.text('Deep Cleaning'), findsOneWidget);
      expect(find.text('Wiring Repair'), findsOneWidget);
      expect(find.text('Plumbing'), findsNothing); // 3rd item not in preview
      expect(find.text('HVAC'), findsNothing);

      // Completed request has the light teal checkmark
      expect(find.byIcon(Icons.check), findsOneWidget);
    });

    testWidgets('4. View All opens dedicated booking-history screen displaying all bookings', (tester) async {
      final observer = TestNavigatorObserver();
      final rfqProvider = FakeRfqListProvider()
        ..setMockData(rfqs: sampleRfqs);

      await tester.pumpWidget(createTestableWidget(
        observer: observer,
        rfqProvider: rfqProvider,
      ));
      await tester.pumpAndSettle();

      // Tap 'View all'
      final viewAll = find.text('View all');
      expect(viewAll, findsOneWidget);
      await tester.tap(viewAll);
      await tester.pumpAndSettle();

      // Navigated to RecentlyBookedServicesScreen
      expect(find.byType(RecentlyBookedServicesScreen), findsOneWidget);
      expect(find.text('Booking History'), findsOneWidget);

      // All 5 bookings appear in the list
      expect(find.text('Deep Cleaning'), findsOneWidget);
      expect(find.text('Wiring Repair'), findsOneWidget);
      expect(find.text('Plumbing'), findsOneWidget);
      expect(find.text('HVAC'), findsOneWidget);
      expect(find.text('Electrician'), findsOneWidget);

      // Check that only completed request has checkmark badge in View All
      expect(find.byIcon(Icons.check), findsOneWidget);
    });

    testWidgets('5. Tapping a booking card in View All returns to CreateRfqScreen and selects matching service', (tester) async {
      final observer = TestNavigatorObserver();
      final rfqProvider = FakeRfqListProvider()
        ..setMockData(rfqs: sampleRfqs);

      await tester.pumpWidget(createTestableWidget(
        observer: observer,
        rfqProvider: rfqProvider,
      ));
      await tester.pumpAndSettle();

      // Tap View all
      await tester.tap(find.text('View all'));
      await tester.pumpAndSettle();

      // In View All, tap 'Deep Cleaning'
      await tester.tap(find.text('Deep Cleaning'));
      await tester.pumpAndSettle();

      // Returned to CreateRfqScreen with Cleaning selected and SELECTED SERVICE banner displayed
      expect(find.byType(RecentlyBookedServicesScreen), findsNothing);
      expect(find.text('SELECTED SERVICE'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Cleaning'), findsOneWidget);
    });

    testWidgets('6. Loading, empty, and API error states with Retry on View All screen', (tester) async {
      final rfqProvider = FakeRfqListProvider();

      // 1. Loading state
      rfqProvider.setMockData(rfqs: [], isLoading: true);
      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<RfqListProvider>.value(
            value: rfqProvider,
            child: const RecentlyBookedServicesScreen(),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // 2. Error state with Retry
      rfqProvider.setMockData(rfqs: [], errorMessage: 'Server timeout error');
      await tester.pumpAndSettle();

      expect(find.text('Failed to load booking history'), findsOneWidget);
      expect(find.text('Server timeout error'), findsOneWidget);
      final retryBtn = find.text('Retry');
      expect(retryBtn, findsOneWidget);

      await tester.tap(retryBtn);
      await tester.pump();
      expect(rfqProvider.fetchCount, greaterThan(0));

      // 3. Empty state
      rfqProvider.setMockData(rfqs: [], isLoading: false, errorMessage: null);
      await tester.pumpAndSettle();

      expect(find.text('No previous bookings'), findsOneWidget);
      expect(find.text('You have not booked any services yet.'), findsOneWidget);
    });

    testWidgets('7. Homepage preview handles empty and error states gracefully', (tester) async {
      final observer = TestNavigatorObserver();
      final rfqProvider = FakeRfqListProvider();

      // 1. Empty state
      rfqProvider.setMockData(rfqs: []);
      await tester.pumpWidget(createTestableWidget(
        observer: observer,
        rfqProvider: rfqProvider,
      ));
      await tester.pumpAndSettle();

      expect(find.text('Recently booked Services'), findsOneWidget);
      expect(find.text('No previous bookings found'), findsOneWidget);

      // 2. Error state
      rfqProvider.setError('Network failure');
      await tester.pumpAndSettle();

      expect(find.text('Network failure'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });
  });
}
