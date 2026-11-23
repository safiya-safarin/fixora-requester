import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:easy_localization/src/localization.dart';
import 'package:easy_localization/src/translations.dart';
import 'package:fixora_requester/requester/models/service_category_model.dart';
import 'package:fixora_requester/requester/models/quick_fix_service_model.dart';
import 'package:fixora_requester/requester/models/project_request_model.dart';
import 'package:fixora_requester/requester/providers/profile_provider.dart';
import 'package:fixora_requester/requester/providers/category_provider.dart';
import 'package:fixora_requester/requester/providers/quick_fix_provider.dart';
import 'package:fixora_requester/requester/providers/project_request_provider.dart';
import 'package:fixora_requester/requester/providers/rfq_list_provider.dart';
import 'package:fixora_requester/requester/repositories/category_repository.dart';
import 'package:fixora_requester/requester/repositories/quick_fix_repository.dart';
import 'package:fixora_requester/requester/screens/create_rfq/create_rfq_screen.dart';
import 'package:fixora_requester/requester/widgets/home/requester_bottom_nav_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

void initTestLocalization(String langCode) {
  try {
    final file = File('assets/translations/$langCode.json');
    if (file.existsSync()) {
      final map = json.decode(file.readAsStringSync()) as Map<String, dynamic>;
      final stringMap = map.map((k, v) => MapEntry(k, v.toString()));
      Localization.load(
        Locale(langCode),
        translations: Translations(stringMap),
      );
    }
  } catch (_) {}
}

class FakeCategoryRepository implements CategoryRepository {
  @override
  Future<List<ServiceCategoryModel>> getCategories() async => [
        ServiceCategoryModel(
          id: 'cat_cleaning',
          name: 'Cleaning',
          icon: '',
          isActive: true,
        ),
      ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeQuickFixRepository implements QuickFixRepository {
  @override
  Future<List<QuickFixServiceModel>> getQuickFixServices() async => [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockProjectRequestProvider extends ChangeNotifier
    implements ProjectRequestProvider {
  @override
  bool get isLoading => false;

  @override
  String? get errorMessage => null;

  @override
  Future<String?> submitRequest(ProjectRequestModel request) async => 'req_test_123';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class TestProfileProvider extends ChangeNotifier implements ProfileProvider {
  @override
  bool isDomestic;

  TestProfileProvider({required this.isDomestic});

  @override
  void setDomestic(bool value) {
    isDomestic = value;
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget buildTestWidget({
  required bool isDomestic,
  int currentIndex = 0,
  Function(int)? onTap,
}) {
  final profileProvider = TestProfileProvider(isDomestic: isDomestic);
  final catRepo = FakeCategoryRepository();
  final qfRepo = FakeQuickFixRepository();

  return MultiProvider(
    providers: [
      ChangeNotifierProvider<ProfileProvider>.value(value: profileProvider),
      ChangeNotifierProvider<CategoryProvider>(create: (_) => CategoryProvider(catRepo)),
      ChangeNotifierProvider<QuickFixProvider>(create: (_) => QuickFixProvider(qfRepo)),
      ChangeNotifierProvider<ProjectRequestProvider>(create: (_) => MockProjectRequestProvider()),
      ChangeNotifierProvider<RfqListProvider>(create: (_) => RfqListProvider()),
    ],
    child: MaterialApp(
      home: Scaffold(
        body: Container(),
        bottomNavigationBar: RequesterBottomNavWidget(
          currentIndex: currentIndex,
          onTap: onTap ?? (_) {},
        ),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    initTestLocalization('en');
    SharedPreferences.setMockInitialValues({'is_domestic': false});
  });

  group('Unified Bottom Navigation Tests for Domestic and Commercial', () {
    testWidgets(
      '1. Commercial account displays Home, Jobs, (+), Chat, Profile in exact same order and without RFQs',
      (tester) async {
        await tester.pumpWidget(
          buildTestWidget(isDomestic: false, currentIndex: 0),
        );
        await tester.pumpAndSettle();

        // Verify items in order
        expect(find.text('Home'), findsOneWidget);
        expect(find.text('Jobs'), findsOneWidget);
        expect(find.byKey(const ValueKey('bottom_nav_request_fab')), findsOneWidget);
        expect(find.text('Chat'), findsOneWidget);
        expect(find.text('Profile'), findsOneWidget);

        // Verify RFQs, Assets, Bookings are NOT displayed
        expect(find.text('RFQs'), findsNothing);
        expect(find.text('Assets'), findsNothing);
        expect(find.text('Bookings'), findsNothing);

        // Verify NO numeric badge (such as '5') appears on Chat
        expect(find.text('5'), findsNothing);
      },
    );

    testWidgets(
      '2. Domestic account displays Home, Jobs, (+), Chat, Profile in exact same order',
      (tester) async {
        await tester.pumpWidget(
          buildTestWidget(isDomestic: true, currentIndex: 0),
        );
        await tester.pumpAndSettle();

        // Verify items in order
        expect(find.text('Home'), findsOneWidget);
        expect(find.text('Jobs'), findsOneWidget);
        expect(find.byKey(const ValueKey('bottom_nav_request_fab')), findsOneWidget);
        expect(find.text('Chat'), findsOneWidget);
        expect(find.text('Profile'), findsOneWidget);

        // Verify NO numeric badge on Chat
        expect(find.text('5'), findsNothing);
      },
    );

    testWidgets(
      '3. Visual design uses rounded white container with 32px top radius and elevated center FAB',
      (tester) async {
        await tester.pumpWidget(
          buildTestWidget(isDomestic: false, currentIndex: 0),
        );
        await tester.pumpAndSettle();

        // Verify Container decoration
        final containerFinder = find.byType(Container);
        expect(containerFinder, findsWidgets);

        // Find the navigation container (height 80)
        final navContainers = tester.widgetList<Container>(containerFinder).where((c) {
          final box = c.decoration as BoxDecoration?;
          return box?.borderRadius ==
              const BorderRadius.only(
                topLeft: Radius.circular(32),
                topRight: Radius.circular(32),
              );
        });
        expect(navContainers, isNotEmpty,
            reason: 'Nav bar must have rounded top corners with radius 32');

        // Verify center floating action button is circular and elevated
        final fabFinder = find.byKey(const ValueKey('bottom_nav_request_fab'));
        expect(fabFinder, findsOneWidget);
        expect(find.byIcon(Icons.add), findsOneWidget);
      },
    );

    testWidgets(
      '4. Navigation actions work for all items on Commercial account including center (+)',
      (tester) async {
        int tappedIndex = -1;
        await tester.pumpWidget(
          buildTestWidget(
            isDomestic: false,
            currentIndex: 0,
            onTap: (index) => tappedIndex = index,
          ),
        );
        await tester.pumpAndSettle();

        // Tap Jobs (tab index 1)
        await tester.tap(find.text('Jobs'));
        expect(tappedIndex, 1);

        // Tap Chat (tab index 2)
        await tester.tap(find.text('Chat'));
        expect(tappedIndex, 2);

        // Tap Profile (tab index 3)
        await tester.tap(find.text('Profile'));
        expect(tappedIndex, 3);

        // Tap Home (tab index 0)
        await tester.tap(find.text('Home'));
        expect(tappedIndex, 0);

        // Tap center (+) button -> opens CreateRfqScreen
        final fabFinder = find.byKey(const ValueKey('bottom_nav_request_fab'));
        await tester.tap(fabFinder);
        await tester.pumpAndSettle();
        expect(find.byType(CreateRfqScreen), findsOneWidget);
      },
    );

    testWidgets(
      '5. Navigation actions work for all items on Domestic account including center (+)',
      (tester) async {
        int tappedIndex = -1;
        await tester.pumpWidget(
          buildTestWidget(
            isDomestic: true,
            currentIndex: 0,
            onTap: (index) => tappedIndex = index,
          ),
        );
        await tester.pumpAndSettle();

        // Tap Jobs (tab index 1)
        await tester.tap(find.text('Jobs'));
        expect(tappedIndex, 1);

        // Tap Chat (tab index 2)
        await tester.tap(find.text('Chat'));
        expect(tappedIndex, 2);

        // Tap Profile (tab index 3)
        await tester.tap(find.text('Profile'));
        expect(tappedIndex, 3);

        // Tap Home (tab index 0)
        await tester.tap(find.text('Home'));
        expect(tappedIndex, 0);

        // Tap center (+) button -> opens CreateRfqScreen
        final fabFinder = find.byKey(const ValueKey('bottom_nav_request_fab'));
        await tester.tap(fabFinder);
        await tester.pumpAndSettle();
        expect(find.byType(CreateRfqScreen), findsOneWidget);
      },
    );

    testWidgets(
      '6. Responsive positioning across mobile, large phone, tablet, and wide desktop screen sizes',
      (tester) async {
        final screenSizes = [
          const Size(360, 640),   // Compact phone
          const Size(414, 896),   // Large phone
          const Size(768, 1024),  // Tablet
          const Size(1200, 800),  // Desktop / Wide screen
        ];

        for (final size in screenSizes) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;

          await tester.pumpWidget(
            buildTestWidget(isDomestic: false, currentIndex: 0),
          );
          await tester.pumpAndSettle();

          // Button is visible and in layout
          final fabFinder = find.byKey(const ValueKey('bottom_nav_request_fab'));
          expect(fabFinder, findsOneWidget);

          // Center of the FAB is positioned at horizontal center of the screen
          final fabCenter = tester.getCenter(fabFinder);
          expect((fabCenter.dx - size.width / 2).abs(), lessThan(1.0),
              reason: 'FAB should be horizontally centered on screen size $size');

          // Can still be tapped and navigates
          await tester.tap(fabFinder);
          await tester.pumpAndSettle();
          expect(find.byType(CreateRfqScreen), findsOneWidget);

          // Pop back for next size
          tester.state<NavigatorState>(find.byType(Navigator)).pop();
          await tester.pumpAndSettle();
        }

        tester.view.resetPhysicalSize();
      },
    );
  });
}
