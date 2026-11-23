import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fixora_requester/requester/models/rfq_draft.dart';
import 'package:fixora_requester/requester/models/service_location_request_model.dart';
import 'package:fixora_requester/requester/providers/project_request_provider.dart';
import 'package:fixora_requester/requester/providers/profile_provider.dart';
import 'package:fixora_requester/requester/screens/create_rfq/service_location_screen.dart';
import 'package:fixora_requester/requester/services/address_lookup_service.dart';
import 'package:fixora_requester/requester/widgets/create_rfq/rfq_custom_textfield_widget.dart';
import 'package:fixora_requester/requester/widgets/create_rfq/rfq_country_dropdown_widget.dart';
import 'package:fixora_requester/requester/widgets/create_rfq/rfq_continue_button_widget.dart';
import 'package:fixora_requester/shared/widgets/international_phone_field_widget.dart';
import 'package:fixora_requester/requester/providers/schedule_provider.dart';

class MockScheduleProvider extends ChangeNotifier implements ScheduleProvider {
  @override
  bool get isLoading => false;
  @override
  String? get errorMessage => null;
  @override
  Future<bool> updateSchedule(String projectRequestId, dynamic request) async => true;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockProjectRequestProvider extends ChangeNotifier implements ProjectRequestProvider {
  ServiceLocationRequestModel? lastSavedLocation;

  @override
  bool get isLoading => false;

  @override
  String? get errorMessage => null;

  @override
  Future<bool> updateServiceLocation(String projectRequestId, dynamic request) async {
    if (request is ServiceLocationRequestModel) {
      lastSavedLocation = request;
    }
    return true;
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
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

typedef LookupHandler = Future<AddressLookupResult> Function(String postcode, String? country);

class FakeAddressLookupService extends AddressLookupService {
  AddressLookupResult? nextResult;
  LookupHandler? customHandler;
  int lookupCount = 0;
  String? lastLookedUpPostcode;
  String? lastLookedUpCountry;

  @override
  Future<AddressLookupResult> lookupPostcode({
    required String postcode,
    String? country,
  }) async {
    lookupCount++;
    lastLookedUpPostcode = postcode;
    lastLookedUpCountry = country;

    if (customHandler != null) {
      return customHandler!(postcode, country);
    }

    if (nextResult != null) {
      return nextResult!;
    }

    final upperPostcode = postcode.replaceAll(' ', '').toUpperCase();

    if (upperPostcode.contains('SW1A1AA') || upperPostcode.contains('SW1A')) {
      return const AddressLookupResult(
        success: true,
        street: 'Buckingham Palace Rd',
        city: 'London',
        state: 'England',
        country: 'United Kingdom',
        postcode: 'SW1A 1AA',
        latitude: 51.501,
        longitude: -0.141,
        candidates: [
          AddressCandidate(
            formattedAddress: 'London, England, SW1A 1AA, United Kingdom',
            street: 'Buckingham Palace Rd',
            city: 'London',
            state: 'England',
            country: 'United Kingdom',
            postcode: 'SW1A 1AA',
            latitude: 51.501,
            longitude: -0.141,
          ),
        ],
      );
    } else if (upperPostcode.contains('M11AE') || upperPostcode.contains('M1')) {
      return const AddressLookupResult(
        success: true,
        street: 'Market St',
        city: 'Manchester',
        state: 'Greater Manchester',
        country: 'United Kingdom',
        postcode: 'M1 1AE',
        latitude: 53.480,
        longitude: -2.242,
        candidates: [
          AddressCandidate(
            formattedAddress: 'Manchester, M1 1AE, United Kingdom',
            street: 'Market St',
            city: 'Manchester',
            state: 'Greater Manchester',
            country: 'United Kingdom',
            postcode: 'M1 1AE',
            latitude: 53.480,
            longitude: -2.242,
          ),
        ],
      );
    } else if (upperPostcode == 'EH11AA' || upperPostcode == 'NOSTREET') {
      // Valid postcode with NO street address returned (centroid/area)
      return const AddressLookupResult(
        success: true,
        street: null,
        city: 'Edinburgh',
        state: 'Scotland',
        country: 'United Kingdom',
        postcode: 'EH1 1AA',
        latitude: 55.953,
        longitude: -3.188,
        candidates: [
          AddressCandidate(
            formattedAddress: 'Edinburgh, Scotland, EH1 1AA, United Kingdom',
            street: null,
            city: 'Edinburgh',
            state: 'Scotland',
            country: 'United Kingdom',
            postcode: 'EH1 1AA',
            latitude: 55.953,
            longitude: -3.188,
          ),
        ],
      );
    } else if (upperPostcode == '678623') {
      return const AddressLookupResult(
        success: true,
        street: 'Main Road',
        city: 'Palakkad',
        state: 'Kerala',
        country: 'India',
        postcode: '678623',
        latitude: 10.786,
        longitude: 76.654,
        candidates: [
          AddressCandidate(
            formattedAddress: 'Palakkad, Kerala, 678623, India',
            street: 'Main Road',
            city: 'Palakkad',
            state: 'Kerala',
            country: 'India',
            postcode: '678623',
            latitude: 10.786,
            longitude: 76.654,
          ),
        ],
      );
    } else if (upperPostcode == '90210') {
      return const AddressLookupResult(
        success: true,
        street: 'Wilshire Blvd',
        city: 'Beverly Hills',
        state: 'California',
        country: 'United States',
        postcode: '90210',
        latitude: 34.0736,
        longitude: -118.4004,
        candidates: [
          AddressCandidate(
            formattedAddress: 'Beverly Hills, CA 90210, United States',
            street: 'Wilshire Blvd',
            city: 'Beverly Hills',
            state: 'California',
            country: 'United States',
            postcode: '90210',
            latitude: 34.0736,
            longitude: -118.4004,
          ),
        ],
      );
    } else if (upperPostcode == '01001' || upperPostcode == 'AMBIGUOUS') {
      return const AddressLookupResult(
        success: true,
        isMultiple: true,
        candidates: [
          AddressCandidate(
            formattedAddress: 'Agawam, MA 01001, United States',
            city: 'Agawam',
            state: 'Massachusetts',
            country: 'United States',
            postcode: '01001',
          ),
          AddressCandidate(
            formattedAddress: 'Bourg-en-Bresse, 01001, France',
            city: 'Bourg-en-Bresse',
            state: 'Ain',
            country: 'France',
            postcode: '01001',
          ),
        ],
      );
    }

    return AddressLookupResult.failure('No reliable address match found. Please enter your address manually.');
  }
}

Widget createTestableServiceLocationWidget({
  required RfqDraft draft,
  AddressLookupService? lookupService,
  MockProjectRequestProvider? projectRequestProvider,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<ProjectRequestProvider>(
        create: (_) => projectRequestProvider ?? MockProjectRequestProvider(),
      ),
      ChangeNotifierProvider<ProfileProvider>(
        create: (_) => MockProfileProvider(),
      ),
      ChangeNotifierProvider<ScheduleProvider>(
        create: (_) => MockScheduleProvider(),
      ),
    ],
    child: MaterialApp(
      home: ServiceLocationScreen(
        draft: draft,
        addressLookupService: lookupService,
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('AddressLookupService Unit Tests', () {
    test('Validates UK postcode formats correctly', () {
      expect(AddressLookupService.validatePostcode('SW1A 1AA', 'United Kingdom').isValid, isTrue);
      expect(AddressLookupService.validatePostcode('ec1a1bb', 'United Kingdom').isValid, isTrue);
      expect(AddressLookupService.validatePostcode('W1A 0AX', 'United Kingdom').isValid, isTrue);
      expect(AddressLookupService.validatePostcode('M1 1AE', 'United Kingdom').isValid, isTrue);

      final invalidShort = AddressLookupService.validatePostcode('SW', 'United Kingdom');
      expect(invalidShort.isValid, isFalse);
    });

    test('Validates US ZIP code formats correctly', () {
      expect(AddressLookupService.validatePostcode('90210', 'United States').isValid, isTrue);
      expect(AddressLookupService.validatePostcode('10001-1234', 'United States').isValid, isTrue);

      final invalid = AddressLookupService.validatePostcode('902', 'United States');
      expect(invalid.isValid, isFalse);
    });

    test('Validates Australian postcode formats correctly', () {
      expect(AddressLookupService.validatePostcode('2000', 'Australia').isValid, isTrue);
      expect(AddressLookupService.validatePostcode('3000', 'Australia').isValid, isTrue);
      expect(AddressLookupService.validatePostcode('200', 'Australia').isValid, isFalse);
    });

    test('Validates Indian PIN code formats correctly', () {
      expect(AddressLookupService.validatePostcode('560001', 'India').isValid, isTrue);
      expect(AddressLookupService.validatePostcode('110001', 'India').isValid, isTrue);
      expect(AddressLookupService.validatePostcode('560', 'India').isValid, isFalse);
    });

    test('Does not reject valid Indian PIN code when UK is currently selected', () {
      // Key requirement: 678623 should be recognized as a valid PIN code format even when UK is selected
      final res = AddressLookupService.validatePostcode('678623', 'United Kingdom');
      expect(res.isValid, isTrue);
      final candidates = AddressLookupService.detectCandidateCountries('678623', preferredCountry: 'United Kingdom');
      expect(candidates, contains('India'));
    });

    test('Detects candidate countries accurately across formats', () {
      expect(AddressLookupService.detectCandidateCountries('SW1A 1AA'), contains('United Kingdom'));
      expect(AddressLookupService.detectCandidateCountries('678623'), contains('India'));
      expect(AddressLookupService.detectCandidateCountries('90210'), contains('United States'));
      expect(AddressLookupService.detectCandidateCountries('K1A 0B1'), contains('Canada'));
      expect(AddressLookupService.detectCandidateCountries('2000'), contains('Australia'));
    });

    test('Empty postcode returns required message', () {
      final res = AddressLookupService.validatePostcode('   ', 'United Kingdom');
      expect(res.isValid, isFalse);
      expect(res.errorMessage, equals('Postcode is required'));
    });

    test('Normalizes postcodes appropriately for country', () {
      expect(AddressLookupService.normalizePostcode('sw1a 1aa', 'United Kingdom'), equals('SW1A1AA'));
      expect(AddressLookupService.normalizePostcode('90210-1234', 'United States'), equals('90210'));
      expect(AddressLookupService.normalizePostcode(' 678 623 ', 'India'), equals('678623'));
      expect(AddressLookupService.normalizePostcode('k1a  0b1', 'Canada'), equals('K1A0B1'));
    });

    test('isMatchingCandidate validates genuine postal matches across allowed countries', () {
      const candidateMatching = AddressCandidate(
        formattedAddress: 'London, UK',
        postcode: 'SW1A 1AA',
        country: 'United Kingdom',
      );
      expect(
        AddressLookupService.isMatchingCandidate(
          candidate: candidateMatching,
          requestedPostcode: 'sw1a1aa',
          allowedCountries: ['United Kingdom'],
        ),
        isTrue,
      );

      const candidateIndia = AddressCandidate(
        formattedAddress: 'Palakkad, Kerala, India',
        postcode: '678623',
        country: 'India',
      );
      expect(
        AddressLookupService.isMatchingCandidate(
          candidate: candidateIndia,
          requestedPostcode: '678623',
          allowedCountries: ['India'],
        ),
        isTrue,
      );

      // Mismatched country rejected
      expect(
        AddressLookupService.isMatchingCandidate(
          candidate: candidateIndia,
          requestedPostcode: '678623',
          allowedCountries: ['United Kingdom'],
        ),
        isFalse,
      );
    });

    test('Rejects unrelated Google Geocoding response that only returns country-level fallback', () async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            return handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'status': 'OK',
                  'results': [
                    {
                      'types': ['country', 'political'],
                      'formatted_address': 'United Kingdom',
                      'address_components': [
                        {
                          'long_name': 'United Kingdom',
                          'short_name': 'GB',
                          'types': ['country', 'political'],
                        }
                      ],
                    }
                  ],
                },
              ),
            );
          },
        ),
      );

      final service = AddressLookupService(dio: dio);
      final result = await service.lookupPostcode(
        postcode: '678623',
        country: 'United Kingdom',
      );

      expect(result.success, isFalse);
      expect(
        result.errorMessage,
        equals('No reliable address match found. Please enter your address manually.'),
      );
    });
  });

  group('Service Location Screen Widget Tests', () {
    testWidgets('1. A six-digit Indian PIN code is not rejected solely because UK is currently selected', (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final draft = RfqDraft();
      final fakeLookup = FakeAddressLookupService();

      await tester.pumpWidget(createTestableServiceLocationWidget(
        draft: draft,
        lookupService: fakeLookup,
      ));
      await tester.pumpAndSettle();

      // Country starts as default United Kingdom
      expect(find.text('United Kingdom'), findsWidgets);

      // User enters 6-digit Indian PIN code 678623
      final postcodeInput = find.widgetWithText(RfqCustomTextFieldWidget, 'e.g. SW1A 1AA');
      await tester.enterText(postcodeInput, '678623');
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pumpAndSettle();

      // Must NOT display "Please enter a valid UK postcode"
      expect(find.text('Please enter a valid UK postcode (e.g. SW1A 1AA)'), findsNothing);

      // Verified lookup auto-populates Palakkad, Kerala, and auto-updates country to India
      expect(find.text('Palakkad'), findsOneWidget);
      expect(find.text('Kerala'), findsOneWidget);
      expect(find.text('India'), findsWidgets);
      expect(find.text('Address details auto-filled'), findsOneWidget);
    });

    testWidgets('2. A valid UK postcode still works', (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final draft = RfqDraft();
      final fakeLookup = FakeAddressLookupService();

      await tester.pumpWidget(createTestableServiceLocationWidget(
        draft: draft,
        lookupService: fakeLookup,
      ));
      await tester.pumpAndSettle();

      final postcodeInput = find.widgetWithText(RfqCustomTextFieldWidget, 'e.g. SW1A 1AA');
      await tester.enterText(postcodeInput, 'SW1A 1AA');
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pumpAndSettle();

      expect(find.text('Buckingham Palace Rd'), findsOneWidget);
      expect(find.text('London'), findsOneWidget);
      expect(find.text('England'), findsOneWidget);
      expect(find.text('Address details auto-filled'), findsOneWidget);
    });

    testWidgets('3. A US ZIP code can be resolved when a reliable matching result is available', (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final draft = RfqDraft();
      final fakeLookup = FakeAddressLookupService();

      await tester.pumpWidget(createTestableServiceLocationWidget(
        draft: draft,
        lookupService: fakeLookup,
      ));
      await tester.pumpAndSettle();

      final postcodeInput = find.widgetWithText(RfqCustomTextFieldWidget, 'e.g. SW1A 1AA');
      await tester.enterText(postcodeInput, '90210');
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pumpAndSettle();

      expect(find.text('Beverly Hills'), findsOneWidget);
      expect(find.text('California'), findsOneWidget);
      expect(find.text('United States'), findsWidgets);
      expect(find.text('Address details auto-filled'), findsOneWidget);
    });

    testWidgets('4. The country is populated only after a verified lookup result', (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final draft = RfqDraft();
      final completer = Completer<AddressLookupResult>();
      final fakeLookup = FakeAddressLookupService()
        ..customHandler = (postcode, country) => completer.future;

      await tester.pumpWidget(createTestableServiceLocationWidget(
        draft: draft,
        lookupService: fakeLookup,
      ));
      await tester.pumpAndSettle();

      // Default country is United Kingdom
      expect(find.text('United Kingdom'), findsWidgets);

      final postcodeInput = find.widgetWithText(RfqCustomTextFieldWidget, 'e.g. SW1A 1AA');
      await tester.enterText(postcodeInput, '678623');
      await tester.pump(const Duration(milliseconds: 800));

      // Before lookup result arrives, country must NOT change
      expect(find.text('United Kingdom'), findsWidgets);
      expect(find.text('India'), findsNothing);

      // Now complete lookup with verified India result
      completer.complete(const AddressLookupResult(
        success: true,
        city: 'Palakkad',
        state: 'Kerala',
        country: 'India',
        postcode: '678623',
      ));
      await tester.pumpAndSettle();

      // Only now is country updated to India
      expect(find.text('India'), findsWidgets);
      expect(find.text('Palakkad'), findsOneWidget);
    });

    testWidgets('5. Ambiguous postcodes do not silently select the wrong country', (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final draft = RfqDraft();
      final fakeLookup = FakeAddressLookupService();

      await tester.pumpWidget(createTestableServiceLocationWidget(
        draft: draft,
        lookupService: fakeLookup,
      ));
      await tester.pumpAndSettle();

      final postcodeInput = find.widgetWithText(RfqCustomTextFieldWidget, 'e.g. SW1A 1AA');
      await tester.enterText(postcodeInput, '01001');
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pumpAndSettle();

      // Disambiguation bottom sheet should be presented to user
      expect(find.text('Multiple Locations Found'), findsOneWidget);
      expect(find.text('Please select your specific address:'), findsOneWidget);
      expect(find.text('Agawam, MA 01001, United States'), findsOneWidget);
      expect(find.text('Bourg-en-Bresse, 01001, France'), findsOneWidget);

      // Tap the US option to disambiguate
      await tester.tap(find.text('Agawam, MA 01001, United States'));
      await tester.pumpAndSettle();

      // Selected country becomes United States
      expect(find.text('United States'), findsWidgets);
      expect(find.text('Agawam'), findsOneWidget);
    });

    testWidgets('6. Invalid or unresolved postcodes allow manual address entry', (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final draft = RfqDraft();
      final fakeLookup = FakeAddressLookupService()
        ..nextResult = AddressLookupResult.failure(
          'No reliable address match found. Please enter your address manually.',
        );

      await tester.pumpWidget(createTestableServiceLocationWidget(
        draft: draft,
        lookupService: fakeLookup,
      ));
      await tester.pumpAndSettle();

      final postcodeInput = find.widgetWithText(RfqCustomTextFieldWidget, 'e.g. SW1A 1AA');
      await tester.enterText(postcodeInput, 'SW1A 9ZZ');
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pumpAndSettle();

      expect(
        find.text('No reliable address match found. Please enter your address manually.'),
        findsOneWidget,
      );

      // Verify user can enter fields manually
      final streetInput = find.widgetWithText(RfqCustomTextFieldWidget, 'Enter street address');
      await tester.enterText(streetInput, 'Manual Street 42');
      await tester.pump();

      final cityInput = find.widgetWithText(RfqCustomTextFieldWidget, 'Enter city');
      await tester.enterText(cityInput, 'Manual City');
      await tester.pump();

      final stateInput = find.widgetWithText(RfqCustomTextFieldWidget, 'Enter state / region');
      await tester.enterText(stateInput, 'Manual Region');
      await tester.pump();

      expect(find.text('Manual Street 42'), findsOneWidget);
      expect(find.text('Manual City'), findsOneWidget);
      expect(find.text('Manual Region'), findsOneWidget);
    });

    testWidgets('7. Missing street data leaves Street Address empty', (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final draft = RfqDraft();
      final fakeLookup = FakeAddressLookupService();

      await tester.pumpWidget(createTestableServiceLocationWidget(
        draft: draft,
        lookupService: fakeLookup,
      ));
      await tester.pumpAndSettle();

      final postcodeInput = find.widgetWithText(RfqCustomTextFieldWidget, 'e.g. SW1A 1AA');

      // 1. Enter SW1A 1AA -> populates Buckingham Palace Rd
      await tester.enterText(postcodeInput, 'SW1A 1AA');
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pumpAndSettle();
      expect(find.text('Buckingham Palace Rd'), findsOneWidget);

      // 2. Enter EH1 1AA -> returns Edinburgh with street: null
      await tester.enterText(postcodeInput, 'EH1 1AA');
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pumpAndSettle();

      expect(find.text('Edinburgh'), findsOneWidget);
      expect(find.text('Buckingham Palace Rd'), findsNothing);
    });

    testWidgets('8. Stale lookup responses cannot overwrite newer results', (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final draft = RfqDraft();
      final completer1 = Completer<AddressLookupResult>();

      final fakeLookup = FakeAddressLookupService()
        ..customHandler = (postcode, country) async {
          if (postcode.contains('SW1A')) {
            return completer1.future;
          } else {
            return const AddressLookupResult(
              success: true,
              street: 'Market St',
              city: 'Manchester',
              state: 'Greater Manchester',
              country: 'United Kingdom',
              postcode: 'M1 1AE',
            );
          }
        };

      await tester.pumpWidget(createTestableServiceLocationWidget(
        draft: draft,
        lookupService: fakeLookup,
      ));
      await tester.pumpAndSettle();

      final postcodeInput = find.widgetWithText(RfqCustomTextFieldWidget, 'e.g. SW1A 1AA');

      // 1. User types SW1A 1AA
      await tester.enterText(postcodeInput, 'SW1A 1AA');
      await tester.pump(const Duration(milliseconds: 800));

      // 2. User edits to M1 1AE before first completes
      await tester.enterText(postcodeInput, 'M1 1AE');
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pumpAndSettle();

      expect(find.text('Manchester'), findsOneWidget);
      expect(find.text('Market St'), findsOneWidget);

      // 3. Stale SW1A 1AA response arrives
      completer1.complete(const AddressLookupResult(
        success: true,
        street: 'Buckingham Palace Rd',
        city: 'London',
        state: 'England',
        country: 'United Kingdom',
        postcode: 'SW1A 1AA',
      ));
      await tester.pumpAndSettle();

      // Manchester remains, stale London response ignored
      expect(find.text('Manchester'), findsOneWidget);
      expect(find.text('London'), findsNothing);
    });

    testWidgets('Postcode appears first in the Address section in exact required order', (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final draft = RfqDraft();
      final fakeLookup = FakeAddressLookupService();

      await tester.pumpWidget(createTestableServiceLocationWidget(
        draft: draft,
        lookupService: fakeLookup,
      ));
      await tester.pumpAndSettle();

      final postcodeFinder = find.widgetWithText(RfqCustomTextFieldWidget, 'e.g. SW1A 1AA');
      final streetFinder = find.widgetWithText(RfqCustomTextFieldWidget, 'Enter street address');
      final cityFinder = find.widgetWithText(RfqCustomTextFieldWidget, 'Enter city');
      final buildingFinder = find.widgetWithText(RfqCustomTextFieldWidget, 'e.g. Unit 4, Orion Park');
      final stateFinder = find.widgetWithText(RfqCustomTextFieldWidget, 'Enter state / region');
      final countryFinder = find.byType(RfqCountryDropdownWidget);

      expect(postcodeFinder, findsOneWidget);
      expect(streetFinder, findsOneWidget);
      expect(cityFinder, findsOneWidget);
      expect(buildingFinder, findsOneWidget);
      expect(stateFinder, findsOneWidget);
      expect(countryFinder, findsOneWidget);

      final postcY = tester.getTopLeft(postcodeFinder).dy;
      final streetY = tester.getTopLeft(streetFinder).dy;
      final cityY = tester.getTopLeft(cityFinder).dy;
      final buildingY = tester.getTopLeft(buildingFinder).dy;
      final stateY = tester.getTopLeft(stateFinder).dy;
      final countryY = tester.getTopLeft(countryFinder).dy;

      expect(postcY < streetY, isTrue);
      expect(streetY < cityY, isTrue);
      expect(cityY < buildingY, isTrue);
      expect(buildingY < stateY, isTrue);
      expect(stateY < countryY, isTrue);
    });

    testWidgets('Final RFQ draft contains valid address and updated country upon continue', (tester) async {
      tester.view.physicalSize = const Size(800, 2200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final draft = RfqDraft()..projectRequestId = 'PR-TEST-123';
      final fakeLookup = FakeAddressLookupService();
      final mockProvider = MockProjectRequestProvider();

      await tester.pumpWidget(createTestableServiceLocationWidget(
        draft: draft,
        lookupService: fakeLookup,
        projectRequestProvider: mockProvider,
      ));
      await tester.pumpAndSettle();

      // Enter site name
      final siteInput = find.widgetWithText(RfqCustomTextFieldWidget, 'e.g. Tesco Distribution Centre');
      await tester.enterText(siteInput, 'Fixora Central Hub');
      await tester.pump();

      // Enter 678623 -> resolves to India
      final postcodeInput = find.widgetWithText(RfqCustomTextFieldWidget, 'e.g. SW1A 1AA');
      await tester.enterText(postcodeInput, '678623');
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pumpAndSettle();

      expect(find.text('Palakkad'), findsOneWidget);
      expect(find.text('India'), findsWidgets);

      // Contact person
      final contactInput = find.widgetWithText(RfqCustomTextFieldWidget, 'Full name');
      await tester.enterText(contactInput, 'John Doe');
      await tester.pump();

      // Phone
      final phoneInput = find.descendant(
        of: find.byType(InternationalPhoneFieldWidget),
        matching: find.byType(TextFormField),
      );
      await tester.enterText(phoneInput, '9876543210');
      await tester.pump();

      // Access instructions
      final instructionsInput = find.widgetWithText(
        RfqCustomTextFieldWidget,
        'e.g. Security gate, visitor pass, parking instructions, loading dock information, access timings etc.',
      );
      await tester.enterText(instructionsInput, 'Buzz unit 4 at reception');
      await tester.pump();

      // Tap Continue
      final continueButton = find.byType(RfqContinueButtonWidget);
      await tester.ensureVisible(continueButton);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(continueButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(draft.postcode, equals('678623'));
      expect(draft.city, equals('Palakkad'));
      expect(draft.state, equals('Kerala'));
      expect(draft.country, equals('India'));
      expect(mockProvider.lastSavedLocation?.pincode, equals('678623'));
      expect(mockProvider.lastSavedLocation?.city, equals('Palakkad'));
      expect(mockProvider.lastSavedLocation?.country, equals('India'));
    });
  });
}
