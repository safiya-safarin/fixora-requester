import 'package:country_picker/country_picker.dart';
import 'package:flutter/services.dart';

/// Representation of country phone details.
class PhoneCountryInfo {
  final String name;
  final String countryCode; // ISO 3166-1 alpha-2, e.g. "IN", "GB", "US"
  final String dialCode; // e.g. "+91", "+44", "+1"
  final String flagEmoji;
  final String example;

  const PhoneCountryInfo({
    required this.name,
    required this.countryCode,
    required this.dialCode,
    required this.flagEmoji,
    required this.example,
  });

  String get cleanDialCode => dialCode.replaceAll('+', '').trim();
}

/// Global utilities for international phone formatting, validation, and API normalization.
class PhoneNumberUtils {
  static const Map<String, PhoneCountryInfo> _knownCountries = {
    'IN': PhoneCountryInfo(
      name: 'India',
      countryCode: 'IN',
      dialCode: '+91',
      flagEmoji: '🇮🇳',
      example: '+91 00000 00000',
    ),
    'GB': PhoneCountryInfo(
      name: 'United Kingdom',
      countryCode: 'GB',
      dialCode: '+44',
      flagEmoji: '🇬🇧',
      example: '+44 0000 000000',
    ),
    'US': PhoneCountryInfo(
      name: 'United States',
      countryCode: 'US',
      dialCode: '+1',
      flagEmoji: '🇺🇸',
      example: '+1 000 000 0000',
    ),
    'CA': PhoneCountryInfo(
      name: 'Canada',
      countryCode: 'CA',
      dialCode: '+1',
      flagEmoji: '🇨🇦',
      example: '+1 000 000 0000',
    ),
    'AU': PhoneCountryInfo(
      name: 'Australia',
      countryCode: 'AU',
      dialCode: '+61',
      flagEmoji: '🇦🇺',
      example: '+61 000 000 000',
    ),
    'AE': PhoneCountryInfo(
      name: 'United Arab Emirates',
      countryCode: 'AE',
      dialCode: '+971',
      flagEmoji: '🇦🇪',
      example: '+971 00 000 0000',
    ),
    'DE': PhoneCountryInfo(
      name: 'Germany',
      countryCode: 'DE',
      dialCode: '+49',
      flagEmoji: '🇩🇪',
      example: '+49 0000 000000',
    ),
    'FR': PhoneCountryInfo(
      name: 'France',
      countryCode: 'FR',
      dialCode: '+33',
      flagEmoji: '🇫🇷',
      example: '+33 0 00 00 00 00',
    ),
  };

  /// Resolve country info from country name, ISO code, or phone dial code.
  static PhoneCountryInfo getCountryInfo(
    String? countryNameOrCode, {
    String defaultCountry = 'United Kingdom',
  }) {
    if (countryNameOrCode == null || countryNameOrCode.trim().isEmpty) {
      countryNameOrCode = defaultCountry;
    }

    final query = countryNameOrCode.trim();

    // Check uppercase ISO code directly
    final upper = query.toUpperCase();
    if (_knownCountries.containsKey(upper)) {
      return _knownCountries[upper]!;
    }

    // Check known countries by name or dial code
    for (final info in _knownCountries.values) {
      if (info.name.toLowerCase() == query.toLowerCase() ||
          info.dialCode == query ||
          info.dialCode == '+$query' ||
          info.cleanDialCode == query.replaceAll('+', '')) {
        return info;
      }
    }

    // Fall back to country_picker CountryParser
    try {
      Country? parsed;
      if (query.length == 2) {
        parsed = CountryParser.tryParseCountryCode(query);
      }
      parsed ??= CountryParser.tryParseCountryName(query);
      if (parsed == null && query.startsWith('+')) {
        parsed = CountryParser.tryParsePhoneCode(query.replaceAll('+', ''));
      }
      if (parsed != null) {
        return PhoneCountryInfo(
          name: parsed.name,
          countryCode: parsed.countryCode,
          dialCode: '+${parsed.phoneCode}',
          flagEmoji: _countryCodeToEmoji(parsed.countryCode),
          example: formatExample(parsed.countryCode, '+${parsed.phoneCode}'),
        );
      }
    } catch (_) {}

    // Default fallback
    return _knownCountries['GB']!;
  }

  static String _countryCodeToEmoji(String countryCode) {
    if (countryCode.length != 2) return '🌐';
    final int first = countryCode.codeUnitAt(0) - 0x41 + 0x1F1E6;
    final int second = countryCode.codeUnitAt(1) - 0x41 + 0x1F1E6;
    return String.fromCharCode(first) + String.fromCharCode(second);
  }

  /// Example format for placeholder/hint
  static String formatExample(String countryCode, String dialCode) {
    final cCode = countryCode.toUpperCase();
    if (cCode == 'IN') return '$dialCode 00000 00000';
    if (cCode == 'GB') return '$dialCode 0000 000000';
    if (cCode == 'US' || cCode == 'CA') return '$dialCode 000 000 0000';
    if (cCode == 'AU') return '$dialCode 000 000 000';
    if (cCode == 'AE') return '$dialCode 00 000 0000';
    if (cCode == 'FR') return '$dialCode 0 00 00 00 00';
    return '$dialCode 0000 000000';
  }

  static String normalizeDialCode(String dialCode) {
    final digits = dialCode.replaceAll(RegExp(r'\D'), '').trim();
    return digits.isEmpty ? '' : '+$digits';
  }

  /// Extracts national digits by removing spaces, dashes, parentheses, and the dial code if present.
  static String extractNationalDigits(
    String rawInput, {
    required String dialCode,
  }) {
    if (rawInput.trim().isEmpty) return '';

    final cleanDial = normalizeDialCode(dialCode).replaceAll(RegExp(r'\D'), '');
    final normalizedRaw = rawInput.replaceAll(RegExp(r'\+{2,}'), '+');
    // Remove all non-digits
    var digitsOnly = normalizedRaw.replaceAll(RegExp(r'\D'), '');

    // If text begins with the dial code digits, strip it once
    if (cleanDial.isNotEmpty && digitsOnly.startsWith(cleanDial)) {
      digitsOnly = digitsOnly.substring(cleanDial.length);
    }

    // Special handling for UK leading zero (e.g. 07000... -> 7000...)
    if (cleanDial == '44' && digitsOnly.startsWith('0')) {
      digitsOnly = digitsOnly.substring(1);
    }

    return digitsOnly;
  }

  /// Formats national digits according to country rules.
  static String formatNationalNumber(
    String nationalDigits, {
    required String countryCode,
    required String dialCode,
  }) {
    if (nationalDigits.isEmpty) return '';

    final cCode = countryCode.toUpperCase();
    final cleanDial = dialCode.replaceAll(RegExp(r'\D'), '');

    if (cCode == 'IN' || cleanDial == '91') {
      // Format: 5 5 (e.g. 98765 43210)
      if (nationalDigits.length <= 5) {
        return nationalDigits;
      } else {
        final part1 = nationalDigits.substring(0, 5);
        final part2 = nationalDigits.substring(
          5,
          nationalDigits.length.clamp(5, 10),
        );
        return '$part1 $part2';
      }
    } else if (cCode == 'GB' || cleanDial == '44') {
      // Format: 4 6 (e.g. 0000 000000)
      if (nationalDigits.length <= 4) {
        return nationalDigits;
      } else {
        final part1 = nationalDigits.substring(0, 4);
        final part2 = nationalDigits.substring(
          4,
          nationalDigits.length.clamp(4, 10),
        );
        return '$part1 $part2';
      }
    } else if (cCode == 'US' || cCode == 'CA' || cleanDial == '1') {
      // Format: 3 3 4 (e.g. 000 000 0000)
      if (nationalDigits.length <= 3) {
        return nationalDigits;
      } else if (nationalDigits.length <= 6) {
        return '${nationalDigits.substring(0, 3)} ${nationalDigits.substring(3)}';
      } else {
        final part1 = nationalDigits.substring(0, 3);
        final part2 = nationalDigits.substring(3, 6);
        final part3 = nationalDigits.substring(
          6,
          nationalDigits.length.clamp(6, 10),
        );
        return '$part1 $part2 $part3';
      }
    } else if (cCode == 'AU' || cleanDial == '61') {
      // Format: 3 3 3 (e.g. 000 000 000)
      if (nationalDigits.length <= 3) {
        return nationalDigits;
      } else if (nationalDigits.length <= 6) {
        return '${nationalDigits.substring(0, 3)} ${nationalDigits.substring(3)}';
      } else {
        final part1 = nationalDigits.substring(0, 3);
        final part2 = nationalDigits.substring(3, 6);
        final part3 = nationalDigits.substring(
          6,
          nationalDigits.length.clamp(6, 9),
        );
        return '$part1 $part2 $part3';
      }
    } else if (cCode == 'AE' || cleanDial == '971') {
      // Format: 2 3 4 (e.g. 00 000 0000)
      if (nationalDigits.length <= 2) {
        return nationalDigits;
      } else if (nationalDigits.length <= 5) {
        return '${nationalDigits.substring(0, 2)} ${nationalDigits.substring(2)}';
      } else {
        final part1 = nationalDigits.substring(0, 2);
        final part2 = nationalDigits.substring(2, 5);
        final part3 = nationalDigits.substring(
          5,
          nationalDigits.length.clamp(5, 9),
        );
        return '$part1 $part2 $part3';
      }
    } else {
      // General fallback grouping: blocks of 3-4
      if (nationalDigits.length <= 4) {
        return nationalDigits;
      } else if (nationalDigits.length <= 8) {
        return '${nationalDigits.substring(0, 4)} ${nationalDigits.substring(4)}';
      } else {
        final part1 = nationalDigits.substring(0, 3);
        final part2 = nationalDigits.substring(3, 6);
        final part3 = nationalDigits.substring(
          6,
          nationalDigits.length.clamp(6, 10),
        );
        final rest = nationalDigits.length > 10
            ? ' ${nationalDigits.substring(10)}'
            : '';
        return '$part1 $part2 $part3$rest';
      }
    }
  }

  /// Full formatted display with dial code (e.g. "+91 98765 43210")
  static String formatFullDisplay(
    String rawInput, {
    required String dialCode,
    String? countryCode,
  }) {
    if (rawInput.trim().isEmpty) return '';

    final cleanDial = normalizeDialCode(dialCode);
    final cCode = countryCode ?? '';
    final digits = extractNationalDigits(rawInput, dialCode: cleanDial);
    if (digits.isEmpty) return '';

    final formattedNational = formatNationalNumber(
      digits,
      countryCode: cCode,
      dialCode: cleanDial,
    );
    return '$cleanDial $formattedNational';
  }

  /// Normalizes for API payload: always `+<dialCode><nationalDigits>` with NO SPACES.
  /// E.g. "+919876543210"
  static String normalizeForApi(String rawInput, {required String dialCode}) {
    final cleanDial = normalizeDialCode(dialCode);
    final digits = extractNationalDigits(rawInput, dialCode: cleanDial);
    if (digits.isEmpty) return '';
    return '$cleanDial$digits';
  }

  /// Country-aware phone validation.
  /// Returns null if valid, or a descriptive error message if invalid.
  static String? validatePhoneNumber(
    String? rawInput, {
    required String dialCode,
    String? countryCode,
    String? countryName,
    bool isRequired = true,
  }) {
    final input = rawInput?.trim() ?? '';
    if (input.isEmpty) {
      return isRequired ? 'Phone number is required.' : null;
    }

    final digits = extractNationalDigits(input, dialCode: dialCode);
    if (digits.isEmpty) {
      return isRequired ? 'Phone number is required.' : null;
    }

    final cCode = countryCode?.toUpperCase() ?? '';
    final cleanDial = dialCode.replaceAll(RegExp(r'\D'), '');
    final name = countryName ?? 'the selected country';

    if (cCode == 'IN' || cleanDial == '91') {
      if (digits.length != 10) {
        return 'Enter a valid 10-digit phone number for India.';
      }
      if (!RegExp(r'^[6-9]\d{9}$').hasMatch(digits)) {
        return 'Indian mobile numbers must start with 6, 7, 8, or 9.';
      }
    } else if (cCode == 'GB' || cleanDial == '44') {
      if (digits.length != 10) {
        return 'Enter a valid 10-digit phone number for UK.';
      }
    } else if (cCode == 'US' || cCode == 'CA' || cleanDial == '1') {
      if (digits.length != 10) {
        return 'Enter a valid 10-digit phone number for $name.';
      }
    } else if (cCode == 'AU' || cleanDial == '61') {
      if (digits.length != 9) {
        return 'Enter a valid 9-digit phone number for Australia.';
      }
    } else if (cCode == 'AE' || cleanDial == '971') {
      if (digits.length != 9) {
        return 'Enter a valid 9-digit phone number for UAE.';
      }
    } else {
      if (digits.length < 7 || digits.length > 15) {
        return 'Enter a valid phone number (7 to 15 digits).';
      }
    }

    return null;
  }

  /// Detects country from prefilled phone number if it begins with known dial codes.
  static PhoneCountryInfo? detectCountryFromPhone(String phone) {
    final clean = phone.trim().replaceAll(RegExp(r'\+{2,}'), '+');
    final cleanedDigits = clean.replaceAll(RegExp(r'[^\d+]'), '');
    if (!cleanedDigits.startsWith('+')) return null;

    final afterPlus = cleanedDigits.substring(1);
    for (final info in _knownCountries.values) {
      final d = info.cleanDialCode;
      if (afterPlus.startsWith(d)) {
        return info;
      }
    }
    return null;
  }
}

/// An interactive TextInputFormatter that automatically keeps dial code & country spacing.
class InternationalPhoneInputFormatter extends TextInputFormatter {
  final String dialCode;
  final String countryCode;

  InternationalPhoneInputFormatter({
    required this.dialCode,
    required this.countryCode,
  });

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final newText = newValue.text;
    if (newText.isEmpty) {
      return newValue;
    }

    final nationalDigits = PhoneNumberUtils.extractNationalDigits(
      newText,
      dialCode: dialCode,
    );

    if (nationalDigits.isEmpty) {
      return TextEditingValue(
        text: '$dialCode ',
        selection: TextSelection.collapsed(offset: '$dialCode '.length),
      );
    }

    final formatted = PhoneNumberUtils.formatNationalNumber(
      nationalDigits,
      countryCode: countryCode,
      dialCode: dialCode,
    );

    final fullText = '$dialCode $formatted';

    return TextEditingValue(
      text: fullText,
      selection: TextSelection.collapsed(offset: fullText.length),
    );
  }
}
