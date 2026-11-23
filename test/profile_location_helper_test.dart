import 'package:flutter_test/flutter_test.dart';
import 'package:fixora_requester/requester/models/profile_model.dart';
import 'package:fixora_requester/shared/utils/profile_location_helper.dart';
import 'package:fixora_requester/shared/utils/phone_number_utils.dart';

void main() {
  test(
    'PhoneNumberUtils normalizes an API string into one country dial code plus and strips duplicate plus signs',
    () {
      final normalized = PhoneNumberUtils.normalizeForApi(
        '+ +91 71234 56789',
        dialCode: '+91',
      );
      expect(normalized, '+917123456789');
      expect(normalized.contains('++'), isFalse);
    },
  );

  group('Proposal Card Data Mapping Tests (Requirement 11)', () {
    test(
      '1. City, State, and Country present -> City, Country & Fixed Price',
      () {
        final profile = ProfileModel(
          city: 'Palakkad',
          state: 'Kerala',
          country: 'India',
          notificationPreferences: NotificationPreferences(),
        );

        final location = formatProfileLocation(profile);
        final terms = formatProposalTerms();

        expect(location, equals('Palakkad, India'));
        expect(terms, equals('Fixed Price'));
      },
    );

    test('2. City null, State and Country present -> State, Country', () {
      final profile = ProfileModel(
        city: null,
        state: 'Kerala',
        country: 'India',
        notificationPreferences: NotificationPreferences(),
      );

      final location = formatProfileLocation(profile);
      expect(location, equals('Kerala, India'));
    });

    test('3. City null, State null, Country present -> Country', () {
      final profile = ProfileModel(
        city: null,
        state: null,
        country: 'India',
        notificationPreferences: NotificationPreferences(),
      );

      final location = formatProfileLocation(profile);
      expect(location, equals('India'));
    });

    test('4. Country null, Address present -> Address', () {
      final profile = ProfileModel(
        city: null,
        state: null,
        country: null,
        address: '1st block, manali rd',
        notificationPreferences: NotificationPreferences(),
      );

      final location = formatProfileLocation(profile);
      expect(location, equals('1st block, manali rd'));
    });

    test('5. All location fields null or empty -> N/A', () {
      final profile = ProfileModel(
        city: '   ',
        state: 'null',
        country: '',
        address: null,
        notificationPreferences: NotificationPreferences(),
      );

      final location = formatProfileLocation(profile);
      expect(location, equals('N/A'));
    });

    test('6. Null profile -> N/A', () {
      final location = formatProfileLocation(null);
      expect(location, equals('N/A'));
    });

    test('7. Whitespace trimming and no invalid string concatenation', () {
      final profile = ProfileModel(
        city: '  Palakkad  ',
        country: '  India  ',
        notificationPreferences: NotificationPreferences(),
      );

      final location = formatProfileLocation(profile);
      expect(location, equals('Palakkad, India'));
    });

    test('8. Terms formatting strictly returns Fixed Price', () {
      expect(formatProposalTerms(null), equals('Fixed Price'));
      expect(formatProposalTerms(''), equals('Fixed Price'));
      expect(formatProposalTerms('N/A'), equals('Fixed Price'));
      expect(formatProposalTerms('Fixed'), equals('Fixed Price'));
      expect(formatProposalTerms('fixed price'), equals('Fixed Price'));
      expect(formatProposalTerms('unknown'), equals('Fixed Price'));
    });
  });
}
