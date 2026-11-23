import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fixora_requester/requester/models/property_model.dart';
import 'package:fixora_requester/requester/providers/domestic_property_provider.dart';
import 'package:fixora_requester/shared/widgets/profile_avatar_with_indicator.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ProfileAvatarWithIndicator Widget Tests', () {
    testWidgets(
      'displays fallback initial from fallbackText when image is null',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: ProfileAvatarWithIndicator(
                fallbackText: 'Alex Johnson',
                radius: 40,
              ),
            ),
          ),
        );

        expect(find.text('A'), findsOneWidget);
      },
    );

    testWidgets(
      'displays fallback initial from name when fallbackText is omitted',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: ProfileAvatarWithIndicator(name: 'John Doe', radius: 40),
            ),
          ),
        );

        expect(find.text('J'), findsOneWidget);
      },
    );

    testWidgets('shows camera badge when showCameraBadge is true', (
      tester,
    ) async {
      bool cameraTapped = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ProfileAvatarWithIndicator(
              fallbackText: 'Alex',
              showCameraBadge: true,
              onCameraTap: () => cameraTapped = true,
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.camera_alt), findsOneWidget);
      await tester.tap(find.byIcon(Icons.camera_alt));
      await tester.pump();
      expect(cameraTapped, isTrue);
    });
  });

  group('DomesticPropertyProvider & PropertyModel Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('PropertyModel serialization and copyWith works properly', () {
      final property = PropertyModel(
        id: 'prop_1',
        name: 'Main Home',
        type: 'House',
        addressLine: '123 Maple St',
        city: 'London',
        postcode: 'SW1A 1AA',
        country: 'UK',
        isDefault: true,
      );

      final json = property.toJson();
      expect(json['id'], 'prop_1');
      expect(json['name'], 'Main Home');
      expect(json['type'], 'House');

      final fromJson = PropertyModel.fromJson(json);
      expect(fromJson.name, 'Main Home');
      expect(fromJson.isDefault, true);
      expect(fromJson.fullAddress, '123 Maple St, London, SW1A 1AA, UK');

      final updated = property.copyWith(name: 'Updated Home');
      expect(updated.name, 'Updated Home');
      expect(updated.addressLine, '123 Maple St');
    });

    test(
      'DomesticPropertyProvider loads default properties and performs CRUD',
      () async {
        final provider = DomesticPropertyProvider();
        await provider.loadProperties();

        expect(provider.properties.length, 2);
        expect(provider.defaultProperty?.name, 'Main Home');

        // Add a property
        final newProp = PropertyModel(
          id: 'prop_test',
          name: 'Country Cottage',
          type: 'Cottage',
          addressLine: '789 Pine Rd',
          city: 'Bristol',
          postcode: 'BS1 4PB',
          country: 'UK',
        );
        final addResult = await provider.addProperty(newProp);
        expect(addResult, isTrue);
        expect(provider.properties.length, 3);
        expect(
          provider.properties.any((p) => p.name == 'Country Cottage'),
          isTrue,
        );

        // Update the property
        final updatedProp = newProp.copyWith(name: 'Updated Country Cottage');
        final updateResult = await provider.updateProperty(updatedProp);
        expect(updateResult, isTrue);
        expect(
          provider.properties.any((p) => p.name == 'Updated Country Cottage'),
          isTrue,
        );

        // Delete the property
        final deleteResult = await provider.deleteProperty('prop_test');
        expect(deleteResult, isTrue);
        expect(provider.properties.length, 2);
      },
    );
  });
}
