import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:easy_localization/src/localization.dart';
import 'package:easy_localization/src/translations.dart';
import 'package:fixora_requester/requester/models/property_model.dart';
import 'package:fixora_requester/requester/providers/domestic_property_provider.dart';
import 'package:fixora_requester/requester/providers/profile_provider.dart';
import 'package:fixora_requester/requester/screens/profile/domestic/profile/domestic_profile_screen.dart';
import 'package:fixora_requester/requester/screens/profile/domestic/properties/my_properties_screen.dart';
import 'package:fixora_requester/requester/screens/profile/domestic/properties/add_edit_property_screen.dart';
import 'package:fixora_requester/requester/screens/profile/shared/dialogs/remove_property_dialog.dart';

Widget buildPropertiesTestWrapper({
  required Widget child,
  DomesticPropertyProvider? propertyProvider,
  ProfileProvider? profileProvider,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<DomesticPropertyProvider>.value(
        value: propertyProvider ?? DomesticPropertyProvider(),
      ),
      ChangeNotifierProvider<ProfileProvider>.value(
        value: profileProvider ?? ProfileProvider(),
      ),
    ],
    child: MaterialApp(
      theme: ThemeData(splashFactory: InkRipple.splashFactory),
      home: child,
    ),
  );
}

void initTestLocalization(String langCode) {
  try {
    final file = File('assets/translations/$langCode.json');
    if (file.existsSync()) {
      final map = json.decode(file.readAsStringSync()) as Map<String, dynamic>;
      final stringMap = map.map((k, v) => MapEntry(k, v.toString()));
      Localization.load(Locale(langCode), translations: Translations(stringMap));
    }
  } catch (_) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'auth_token': 'test-jwt-token',
      'account_type': 'Home',
      'user_name': 'Jane Doe',
      'user_email': 'jane@example.com',
      'is_logged_in': true,
    });
    initTestLocalization('en');
  });

  group('Domestic Property Model & Provider Tests', () {
    test('PropertyModel serializes, deserializes and formats fullAddress', () {
      final prop = PropertyModel(
        id: 'prop-1',
        name: 'Main Home',
        type: 'House',
        addressLine: '123 Maple St',
        city: 'London',
        postcode: 'SW1A 1AA',
        country: 'UK',
        isDefault: true,
        ownershipStatus: 'Primary Residence',
      );

      expect(prop.fullAddress, '123 Maple St, London, SW1A 1AA, UK');

      final json = prop.toJson();
      expect(json['id'], 'prop-1');
      expect(json['name'], 'Main Home');
      expect(json['type'], 'House');
      expect(json['isDefault'], true);

      final fromJson = PropertyModel.fromJson(json);
      expect(fromJson.id, 'prop-1');
      expect(fromJson.name, 'Main Home');
      expect(fromJson.isDefault, true);
    });

    test(
      'DomesticPropertyProvider performs CRUD and manages default property',
      () async {
        final provider = DomesticPropertyProvider();
        provider.setPropertiesForTesting([
          PropertyModel(
            id: 'prop-1',
            name: 'Main Home',
            type: 'House',
            addressLine: '123 Maple St',
            city: 'London',
            postcode: 'SW1A 1AA',
            country: 'UK',
            isDefault: true,
          ),
          PropertyModel(
            id: 'prop-2',
            name: 'Summer House',
            type: 'Villa',
            addressLine: '456 Oak Ave',
            city: 'Manchester',
            postcode: 'M1 1BE',
            country: 'UK',
            isDefault: false,
          ),
        ]);

        expect(provider.properties.length, 2);
        expect(provider.defaultProperty?.name, 'Main Home');

        // Add a third property
        final newProp = PropertyModel(
          id: 'prop-3',
          name: 'City Apartment',
          type: 'Apartment',
          addressLine: '78 High St',
          city: 'Birmingham',
          postcode: 'B1 1BB',
          country: 'UK',
        );
        final addResult = await provider.addProperty(newProp);
        expect(addResult, isTrue);
        expect(provider.properties.length, 3);

        // Update property
        final updated = newProp.copyWith(name: 'Downtown Flat');
        final updateResult = await provider.updateProperty(updated);
        expect(updateResult, isTrue);
        expect(
          provider.properties.any((p) => p.name == 'Downtown Flat'),
          isTrue,
        );

        // Set default
        final defaultResult = await provider.setDefaultProperty('prop-3');
        expect(defaultResult, isTrue);
        expect(provider.defaultProperty?.name, 'Downtown Flat');

        // Delete property
        final deleteResult = await provider.deleteProperty('prop-3');
        expect(deleteResult, isTrue);
        expect(provider.properties.length, 2);
      },
    );
  });

  group('Domestic Profile Navigation to My Properties List Tests', () {
    testWidgets(
      'Domestic Profile My Properties section renders View All and + Add Property',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final provider = DomesticPropertyProvider();
        provider.setPropertiesForTesting([
          PropertyModel(
            id: 'prop-1',
            name: 'Main Home',
            type: 'House',
            addressLine: '123 Maple St',
            city: 'London',
            postcode: 'SW1A 1AA',
            country: 'UK',
            isDefault: true,
          ),
          PropertyModel(
            id: 'prop-2',
            name: 'Summer House',
            type: 'Villa',
            addressLine: '456 Oak Ave',
            city: 'Manchester',
            postcode: 'M1 1BE',
            country: 'UK',
            isDefault: false,
          ),
        ]);

        await tester.pumpWidget(
          buildPropertiesTestWrapper(
            propertyProvider: provider,
            child: const DomesticProfileScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Verify My Properties section in Domestic Profile
        expect(find.text('view_all'.tr()), findsOneWidget);
        expect(find.text('+ ${'add_property'.tr()}'), findsOneWidget);
        expect(find.text('View all properties'), findsOneWidget);
      },
    );

    testWidgets(
      'Tapping View All in Domestic Profile navigates to MyPropertiesScreen',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final provider = DomesticPropertyProvider();
        provider.setPropertiesForTesting([
          PropertyModel(
            id: 'prop-1',
            name: 'Main Home',
            type: 'House',
            addressLine: '123 Maple St',
            city: 'London',
            postcode: 'SW1A 1AA',
            country: 'UK',
            isDefault: true,
          ),
          PropertyModel(
            id: 'prop-2',
            name: 'Summer House',
            type: 'Villa',
            addressLine: '456 Oak Ave',
            city: 'Manchester',
            postcode: 'M1 1BE',
            country: 'UK',
            isDefault: false,
          ),
        ]);

        await tester.pumpWidget(
          buildPropertiesTestWrapper(
            propertyProvider: provider,
            child: const DomesticProfileScreen(),
          ),
        );
        await tester.pumpAndSettle();

        final viewAllBtn = find.text('view_all'.tr());
        await tester.tap(viewAllBtn);
        await tester.pumpAndSettle();

        expect(find.byType(MyPropertiesScreen), findsOneWidget);
        expect(find.text('My Properties'), findsOneWidget);
        expect(find.text('Manage your residential properties'), findsOneWidget);
      },
    );
  });

  group('Full My Properties List Screen Tests (Reference Image 1)', () {
    testWidgets(
      'Renders header, cards, default badges and Add New Property button',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final provider = DomesticPropertyProvider();
        provider.setPropertiesForTesting([
          PropertyModel(
            id: 'prop-1',
            name: 'Main Home',
            type: 'House',
            addressLine: '123 Maple St',
            city: 'London',
            postcode: 'SW1A 1AA',
            country: 'UK',
            isDefault: true,
          ),
          PropertyModel(
            id: 'prop-2',
            name: 'Summer House',
            type: 'Villa',
            addressLine: '456 Oak Ave',
            city: 'Manchester',
            postcode: 'M1 1BE',
            country: 'UK',
            isDefault: false,
          ),
        ]);

        await tester.pumpWidget(
          buildPropertiesTestWrapper(
            propertyProvider: provider,
            child: const MyPropertiesScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Header
        expect(find.text('My Properties'), findsOneWidget);
        expect(find.text('Manage your residential properties'), findsOneWidget);
        expect(find.byIcon(Icons.arrow_back_ios_new), findsOneWidget);

        // 2. Card 1 (Main Home)
        expect(find.text('Main Home'), findsOneWidget);
        expect(find.text('DEFAULT'), findsOneWidget);
        expect(find.text('123 Maple St, London, SW1A 1AA, UK'), findsOneWidget);
        expect(find.text('House'), findsOneWidget);

        // 3. Card 2 (Summer House)
        expect(find.text('Summer House'), findsOneWidget);
        expect(
          find.text('456 Oak Ave, Manchester, M1 1BE, UK'),
          findsOneWidget,
        );
        expect(find.text('Villa'), findsOneWidget);

        // 4. Action buttons on cards
        expect(find.text('Edit'), findsNWidgets(2));
        expect(find.byIcon(Icons.delete_outline), findsNWidgets(2));

        // 5. Bottom Add New Property button
        expect(find.text('Add New Property'), findsOneWidget);
      },
    );

    testWidgets(
      'Tapping Edit navigates to AddEditPropertyScreen with pre-filled data',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final provider = DomesticPropertyProvider();
        provider.setPropertiesForTesting([
          PropertyModel(
            id: 'prop-1',
            name: 'Main Home',
            type: 'House',
            addressLine: '123 Maple St',
            city: 'London',
            postcode: 'SW1A 1AA',
            country: 'UK',
            isDefault: true,
          ),
        ]);

        await tester.pumpWidget(
          buildPropertiesTestWrapper(
            propertyProvider: provider,
            child: const MyPropertiesScreen(),
          ),
        );
        await tester.pumpAndSettle();

        final editBtn = find.text('Edit').first;
        await tester.tap(editBtn);
        await tester.pumpAndSettle();

        expect(find.byType(AddEditPropertyScreen), findsOneWidget);
        expect(find.text('Edit Property'), findsOneWidget);
        expect(find.text('Main Home'), findsOneWidget);
        expect(find.text('123 Maple St'), findsOneWidget);
      },
    );

    testWidgets(
      'Tapping Add New Property navigates to AddEditPropertyScreen for new property',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final provider = DomesticPropertyProvider();
        provider.setPropertiesForTesting([]);

        await tester.pumpWidget(
          buildPropertiesTestWrapper(
            propertyProvider: provider,
            child: const MyPropertiesScreen(),
          ),
        );
        await tester.pumpAndSettle();

        final addBtn = find.text('Add New Property');
        await tester.tap(addBtn);
        await tester.pumpAndSettle();

        expect(find.byType(AddEditPropertyScreen), findsOneWidget);
        expect(find.text('Add Property'), findsOneWidget);
      },
    );

    testWidgets('Tapping Delete opens RemovePropertyDialog', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final provider = DomesticPropertyProvider();
      provider.setPropertiesForTesting([
        PropertyModel(
          id: 'prop-1',
          name: 'Main Home',
          type: 'House',
          addressLine: '123 Maple St',
          city: 'London',
          postcode: 'SW1A 1AA',
          country: 'UK',
          isDefault: true,
        ),
      ]);

      await tester.pumpWidget(
        buildPropertiesTestWrapper(
          propertyProvider: provider,
          child: const MyPropertiesScreen(),
        ),
      );
      await tester.pumpAndSettle();

      final deleteIcon = find.byIcon(Icons.delete_outline).first;
      await tester.tap(deleteIcon);
      await tester.pumpAndSettle();

      expect(find.byType(RemovePropertyDialog), findsOneWidget);
      expect(find.text('Remove Property?'), findsOneWidget);
      expect(find.text('Remove'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
    });
  });
}
