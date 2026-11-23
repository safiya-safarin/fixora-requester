import 'dart:async';
import 'package:dio/dio.dart';
import 'package:geocoding/geocoding.dart';
import '../../shared/utils/phone_number_utils.dart';

/// Represents a single address candidate returned from a postcode lookup.
class AddressCandidate {
  final String formattedAddress;
  final String? street;
  final String? city;
  final String? state;
  final String? country;
  final String? postcode;
  final double? latitude;
  final double? longitude;

  const AddressCandidate({
    required this.formattedAddress,
    this.street,
    this.city,
    this.state,
    this.country,
    this.postcode,
    this.latitude,
    this.longitude,
  });

  @override
  String toString() => formattedAddress;
}

/// Result of an address lookup from a postcode.
class AddressLookupResult {
  final bool success;
  final String? street;
  final String? city;
  final String? state;
  final String? country;
  final String? postcode;
  final double? latitude;
  final double? longitude;
  final String? errorMessage;
  final bool isMultiple;
  final List<AddressCandidate> candidates;

  const AddressLookupResult({
    required this.success,
    this.street,
    this.city,
    this.state,
    this.country,
    this.postcode,
    this.latitude,
    this.longitude,
    this.errorMessage,
    this.isMultiple = false,
    this.candidates = const [],
  });

  factory AddressLookupResult.failure(String message) {
    return AddressLookupResult(success: false, errorMessage: message);
  }

  factory AddressLookupResult.single({required AddressCandidate candidate}) {
    return AddressLookupResult(
      success: true,
      street: candidate.street,
      city: candidate.city,
      state: candidate.state,
      country: candidate.country,
      postcode: candidate.postcode,
      latitude: candidate.latitude,
      longitude: candidate.longitude,
      candidates: [candidate],
    );
  }

  factory AddressLookupResult.multiple({
    required List<AddressCandidate> candidates,
  }) {
    return AddressLookupResult(
      success: true,
      isMultiple: true,
      candidates: candidates,
    );
  }
}

/// Validation result for country-aware postcode.
class PostcodeValidation {
  final bool isValid;
  final String? errorMessage;
  final String? example;

  const PostcodeValidation({
    required this.isValid,
    this.errorMessage,
    this.example,
  });
}

/// Service providing postcode validation and address auto-fill lookups.
class AddressLookupService {
  final Dio _dio;
  static const String _defaultGoogleApiKey =
      "AIzaSyDmZquu7oN4Z3vMXBq_9go84gL3Mo1VzRU";
  final String googleApiKey;

  AddressLookupService({Dio? dio, String? apiKey})
    : _dio = dio ?? Dio(),
      googleApiKey = apiKey ?? _defaultGoogleApiKey;

  /// Validates a postcode string against formatting rules for [countryNameOrCode].
  static final RegExp _ukPostcodeRegex = RegExp(
    r'^[A-Z]{1,2}[0-9][A-Z0-9]?\s?[0-9][A-Z]{2}$',
    caseSensitive: false,
  );
  static final RegExp _usZipRegex = RegExp(r'^\d{5}(-\d{4})?$');
  static final RegExp _caPostalRegex = RegExp(
    r'^[A-Z]\d[A-Z]\s?\d[A-Z]\d$',
    caseSensitive: false,
  );
  static final RegExp _auPostcodeRegex = RegExp(r'^\d{4}$');
  static final RegExp _inPinRegex = RegExp(r'^\d{6}$');
  static final RegExp _fiveDigitRegex = RegExp(r'^\d{5}$');

  /// Detects all supported candidate countries whose postcode format matches [rawPostcode].
  static List<String> detectCandidateCountries(
    String rawPostcode, {
    String? preferredCountry,
  }) {
    final postcode = rawPostcode.trim();
    if (postcode.isEmpty) return const [];

    final candidates = <String>[];

    // 1. UK format: e.g. SW1A 1AA, M1 1AE
    if (_ukPostcodeRegex.hasMatch(postcode)) {
      candidates.add('United Kingdom');
    }

    // 2. Canadian format: e.g. K1A 0B1
    if (_caPostalRegex.hasMatch(postcode)) {
      candidates.add('Canada');
    }

    // 3. Indian PIN code: 6 digits (e.g. 678623, 560001)
    if (_inPinRegex.hasMatch(postcode)) {
      candidates.add('India');
    }

    // 4. US ZIP code: 5 digits or ZIP+4 (e.g. 90210, 10001-1234)
    if (_usZipRegex.hasMatch(postcode)) {
      if (!candidates.contains('United States')) {
        candidates.add('United States');
      }
    }

    // 5. 5-digit postal codes (Germany, France, Spain, Italy)
    if (_fiveDigitRegex.hasMatch(postcode)) {
      if (!candidates.contains('United States')) {
        candidates.add('United States');
      }
      for (final c in ['Germany', 'France', 'Spain', 'Italy']) {
        if (!candidates.contains(c)) candidates.add(c);
      }
    }

    // 6. Australian postcode: 4 digits (e.g. 2000)
    if (_auPostcodeRegex.hasMatch(postcode)) {
      candidates.add('Australia');
    }

    // If preferredCountry matches the format, prioritize it first
    if (preferredCountry != null && preferredCountry.trim().isNotEmpty) {
      final preferredInfo = PhoneNumberUtils.getCountryInfo(preferredCountry);
      final preferredName = preferredInfo.name;

      final idx = candidates.indexWhere(
        (c) => c.toLowerCase() == preferredName.toLowerCase(),
      );
      if (idx > 0) {
        final match = candidates.removeAt(idx);
        candidates.insert(0, match);
      }
    }

    return candidates;
  }

  /// Validates a postcode string across all supported formats and candidate countries.
  /// Does not reject a postcode solely because its format does not match [countryNameOrCode].
  static PostcodeValidation validatePostcode(
    String rawPostcode, [
    String? countryNameOrCode,
  ]) {
    final postcode = rawPostcode.trim();
    if (postcode.isEmpty) {
      return const PostcodeValidation(
        isValid: false,
        errorMessage: 'Postcode is required',
        example: null,
      );
    }

    final candidates = detectCandidateCountries(
      postcode,
      preferredCountry: countryNameOrCode,
    );

    if (candidates.isNotEmpty) {
      return PostcodeValidation(
        isValid: true,
        example: _getExampleForCountry(candidates.first),
      );
    }

    // Check custom country rules (e.g. UAE alphanumeric)
    if (countryNameOrCode != null && countryNameOrCode.trim().isNotEmpty) {
      final countryInfo = PhoneNumberUtils.getCountryInfo(countryNameOrCode);
      if (countryInfo.countryCode.toUpperCase() == 'AE') {
        if (RegExp(r'^[A-Za-z0-9\s-]{3,10}$').hasMatch(postcode)) {
          return const PostcodeValidation(isValid: true, example: '00000');
        }
      }
    }

    // Format does not match any supported country
    if (countryNameOrCode != null && countryNameOrCode.trim().isNotEmpty) {
      final countryInfo = PhoneNumberUtils.getCountryInfo(countryNameOrCode);
      switch (countryInfo.countryCode.toUpperCase()) {
        case 'GB':
          return const PostcodeValidation(
            isValid: false,
            errorMessage: 'Please enter a valid UK postcode (e.g. SW1A 1AA)',
            example: 'SW1A 1AA',
          );
        case 'US':
          return const PostcodeValidation(
            isValid: false,
            errorMessage:
                'Please enter a valid 5-digit US ZIP code (e.g. 90210)',
            example: '90210',
          );
        case 'CA':
          return const PostcodeValidation(
            isValid: false,
            errorMessage:
                'Please enter a valid Canadian postal code (e.g. K1A 0B1)',
            example: 'K1A 0B1',
          );
        case 'AU':
          return const PostcodeValidation(
            isValid: false,
            errorMessage:
                'Please enter a valid 4-digit Australian postcode (e.g. 2000)',
            example: '2000',
          );
        case 'IN':
          return const PostcodeValidation(
            isValid: false,
            errorMessage: 'Please enter a valid 6-digit PIN code (e.g. 560001)',
            example: '560001',
          );
        default:
          return const PostcodeValidation(
            isValid: false,
            errorMessage: 'Please enter a valid postal code',
          );
      }
    }

    return const PostcodeValidation(
      isValid: false,
      errorMessage: 'Please enter a valid postal code',
    );
  }

  static String? _getExampleForCountry(String country) {
    final info = PhoneNumberUtils.getCountryInfo(country);
    switch (info.countryCode.toUpperCase()) {
      case 'GB':
        return 'SW1A 1AA';
      case 'US':
        return '90210';
      case 'CA':
        return 'K1A 0B1';
      case 'AU':
        return '2000';
      case 'IN':
        return '560001';
      case 'DE':
        return '10115';
      case 'FR':
        return '75008';
      default:
        return null;
    }
  }

  /// Normalizes a postcode string for comparison based on the country.
  static String normalizePostcode(String raw, [String? countryNameOrCode]) {
    final clean = raw.replaceAll(RegExp(r'\s+'), '').toUpperCase();
    if (countryNameOrCode != null && countryNameOrCode.trim().isNotEmpty) {
      final info = PhoneNumberUtils.getCountryInfo(countryNameOrCode);
      final code = info.countryCode.toUpperCase();
      if (code == 'US') {
        if (clean.contains('-')) {
          return clean.split('-').first;
        }
        if (clean.length > 5 && RegExp(r'^\d+$').hasMatch(clean)) {
          return clean.substring(0, 5);
        }
      }
    }
    return clean;
  }

  /// Verifies whether an [AddressCandidate] genuinely matches the [requestedPostcode]
  /// and belongs to an allowed country candidate.
  static bool isMatchingCandidate({
    required AddressCandidate candidate,
    required String requestedPostcode,
    String? expectedCountry,
    List<String> allowedCountries = const [],
  }) {
    final candidatePostcode = candidate.postcode;
    if (candidatePostcode == null || candidatePostcode.trim().isEmpty) {
      return false;
    }

    if (candidate.country == null || candidate.country!.trim().isEmpty) {
      return false;
    }

    final candCountry = candidate.country!.trim().toUpperCase();
    final candCountryInfo = PhoneNumberUtils.getCountryInfo(candCountry);
    final candCode = candCountryInfo.countryCode.toUpperCase();

    // Check candidate country against allowed or expected countries
    if (allowedCountries.isNotEmpty) {
      final matchesAnyAllowed = allowedCountries.any((ac) {
        final acInfo = PhoneNumberUtils.getCountryInfo(ac);
        final acCode = acInfo.countryCode.toUpperCase();
        final acName = acInfo.name.toUpperCase();
        return candCode == acCode ||
            candCountry == acName ||
            candCountry.contains(acName) ||
            acName.contains(candCountry);
      });

      if (!matchesAnyAllowed) {
        return false;
      }
    } else if (expectedCountry != null && expectedCountry.trim().isNotEmpty) {
      final expectedInfo = PhoneNumberUtils.getCountryInfo(expectedCountry);
      final expectedCode = expectedInfo.countryCode.toUpperCase();
      final expectedName = expectedInfo.name.toUpperCase();

      final matchesCountry =
          candCode == expectedCode ||
          candCountry == expectedName ||
          candCountry.contains(expectedName) ||
          expectedName.contains(candCountry);

      if (!matchesCountry) {
        return false;
      }
    }

    // Compare normalized postcodes using candidate's country code
    final normCandidate = normalizePostcode(candidatePostcode, candCode);
    final normRequested = normalizePostcode(requestedPostcode, candCode);

    return normCandidate == normRequested;
  }

  /// Looks up address details from the given [postcode], auto-detecting the country
  /// or prioritizing [country] if provided.
  Future<AddressLookupResult> lookupPostcode({
    required String postcode,
    String? country,
  }) async {
    final cleanPostcode = postcode.trim();
    if (cleanPostcode.isEmpty) {
      return AddressLookupResult.failure('Postcode is required');
    }

    final candidateCountries = detectCandidateCountries(
      cleanPostcode,
      preferredCountry: country,
    );
    final allowedCountryCodes = candidateCountries
        .map(
          (c) => PhoneNumberUtils.getCountryInfo(c).countryCode.toUpperCase(),
        )
        .toList();

    // 1. Primary: Google Geocoding API
    try {
      final resultsToInspect = <dynamic>[];

      // Step A: If preferred country is in candidate countries, query with its country component first
      if (country != null && country.trim().isNotEmpty) {
        final preferredInfo = PhoneNumberUtils.getCountryInfo(country);
        final preferredCode = preferredInfo.countryCode.toUpperCase();
        if (allowedCountryCodes.contains(preferredCode)) {
          final prefResp = await _dio.get(
            'https://maps.googleapis.com/maps/api/geocode/json',
            queryParameters: {
              'address': cleanPostcode,
              'components': 'country:$preferredCode',
              'key': googleApiKey,
            },
          );
          if (prefResp.data is Map<String, dynamic> &&
              prefResp.data['status'] == 'OK') {
            final items = prefResp.data['results'] as List?;
            if (items != null) resultsToInspect.addAll(items);
          }
        }
      }

      // Step B: If no results yet, query with candidate country components or globally
      if (resultsToInspect.isEmpty && candidateCountries.isNotEmpty) {
        for (final cand in candidateCountries.take(2)) {
          final candCode = PhoneNumberUtils.getCountryInfo(
            cand,
          ).countryCode.toUpperCase();
          final candResp = await _dio.get(
            'https://maps.googleapis.com/maps/api/geocode/json',
            queryParameters: {
              'address': cleanPostcode,
              'components': 'country:$candCode',
              'key': googleApiKey,
            },
          );
          if (candResp.data is Map<String, dynamic> &&
              candResp.data['status'] == 'OK') {
            final items = candResp.data['results'] as List?;
            if (items != null && items.isNotEmpty) {
              resultsToInspect.addAll(items);
              break;
            }
          }
        }
      }

      // Step C: Global query if components query didn't find anything
      if (resultsToInspect.isEmpty) {
        final globalResp = await _dio.get(
          'https://maps.googleapis.com/maps/api/geocode/json',
          queryParameters: {'address': cleanPostcode, 'key': googleApiKey},
        );
        if (globalResp.data is Map<String, dynamic> &&
            globalResp.data['status'] == 'OK') {
          final items = globalResp.data['results'] as List?;
          if (items != null) resultsToInspect.addAll(items);
        }
      }

      if (resultsToInspect.isNotEmpty) {
        final matchingCandidates = <AddressCandidate>[];
        for (final item in resultsToInspect) {
          final candidate = _parseGoogleGeocodeResult(
            item,
            countryFallback:
                country ??
                (candidateCountries.isNotEmpty ? candidateCountries.first : ''),
            requestedPostcode: cleanPostcode,
            allowedCountryCodes: allowedCountryCodes,
          );
          if (candidate != null &&
              isMatchingCandidate(
                candidate: candidate,
                requestedPostcode: cleanPostcode,
                allowedCountries: candidateCountries,
              )) {
            // Avoid duplicate formatted addresses
            if (!matchingCandidates.any(
              (c) => c.formattedAddress == candidate.formattedAddress,
            )) {
              matchingCandidates.add(candidate);
            }
          }
        }

        if (matchingCandidates.isNotEmpty) {
          // Check if candidates belong to MULTIPLE different countries
          final distinctCountries = matchingCandidates
              .map((c) => c.country?.toUpperCase())
              .where((c) => c != null && c.isNotEmpty)
              .toSet();

          if (distinctCountries.length > 1) {
            // Ambiguous multiple countries: require user disambiguation
            return AddressLookupResult.multiple(candidates: matchingCandidates);
          }

          if (matchingCandidates.length == 1) {
            return AddressLookupResult.single(
              candidate: matchingCandidates.first,
            );
          } else {
            final first = matchingCandidates.first;
            final allSameArea = matchingCandidates.every(
              (c) =>
                  (c.city == null || c.city == first.city) &&
                  (c.state == null || c.state == first.state) &&
                  (c.country == null || c.country == first.country),
            );

            if (allSameArea) {
              return AddressLookupResult(
                success: true,
                street: first.street,
                city: first.city,
                state: first.state,
                country: first.country ?? country,
                postcode: first.postcode ?? cleanPostcode,
                latitude: first.latitude,
                longitude: first.longitude,
                candidates: matchingCandidates,
              );
            } else {
              return AddressLookupResult.multiple(
                candidates: matchingCandidates,
              );
            }
          }
        }
      }
    } catch (_) {
      // Continue to secondary fallbacks
    }

    // 2. Secondary for UK: api.postcodes.io
    final isUkCandidate =
        candidateCountries.any(
          (c) => c.toLowerCase().contains('united kingdom'),
        ) ||
        (country != null && country.toLowerCase().contains('united kingdom'));
    if (isUkCandidate) {
      try {
        final formattedForUk = cleanPostcode.replaceAll(' ', '');
        final ukResp = await _dio.get(
          'https://api.postcodes.io/postcodes/$formattedForUk',
        );
        if (ukResp.statusCode == 200 &&
            ukResp.data != null &&
            ukResp.data['result'] != null) {
          final res = ukResp.data['result'];
          final city =
              (res['admin_district'] ??
                      res['parish'] ??
                      res['admin_ward'] ??
                      '')
                  .toString();
          final state =
              (res['region'] ??
                      res['admin_county'] ??
                      res['european_electoral_region'] ??
                      'England')
                  .toString();
          final lat = (res['latitude'] as num?)?.toDouble();
          final lng = (res['longitude'] as num?)?.toDouble();
          final candPostcode = res['postcode']?.toString() ?? cleanPostcode;

          final candidate = AddressCandidate(
            formattedAddress: '$city, $state, $candPostcode, United Kingdom',
            city: city.isNotEmpty ? city : null,
            state: state.isNotEmpty ? state : null,
            country: 'United Kingdom',
            postcode: candPostcode,
            latitude: lat,
            longitude: lng,
          );

          if (isMatchingCandidate(
            candidate: candidate,
            requestedPostcode: cleanPostcode,
            allowedCountries: ['United Kingdom'],
          )) {
            return AddressLookupResult.single(candidate: candidate);
          }
        }
      } catch (_) {}
    }

    // 3. Fallback: native Geocoding plugin
    try {
      final targetCountry = candidateCountries.isNotEmpty
          ? candidateCountries.first
          : country;
      final query = targetCountry != null
          ? '$cleanPostcode, $targetCountry'
          : cleanPostcode;
      final locations = await Geocoding().locationFromAddress(query);
      if (locations.isNotEmpty) {
        final loc = locations.first;
        final placemarks = await Geocoding().placemarkFromCoordinates(
          loc.latitude,
          loc.longitude,
        );
        if (placemarks.isNotEmpty) {
          final p = placemarks.first;
          final candidate = AddressCandidate(
            formattedAddress: [
              p.street,
              p.locality ?? p.subLocality,
              p.administrativeArea,
              p.country ?? targetCountry,
            ].where((e) => e != null && e.isNotEmpty).join(', '),
            street: p.thoroughfare ?? p.street,
            city: p.locality ?? p.subLocality,
            state: p.administrativeArea,
            country: p.country ?? targetCountry,
            postcode: p.postalCode,
            latitude: loc.latitude,
            longitude: loc.longitude,
          );

          if (isMatchingCandidate(
            candidate: candidate,
            requestedPostcode: cleanPostcode,
            allowedCountries: candidateCountries,
          )) {
            return AddressLookupResult.single(candidate: candidate);
          }
        }
      }
    } catch (_) {}

    return AddressLookupResult.failure(
      'No reliable address match found. Please enter your address manually.',
    );
  }

  /// Parses a Google Geocoding result JSON into [AddressCandidate].
  AddressCandidate? _parseGoogleGeocodeResult(
    dynamic item, {
    required String countryFallback,
    required String requestedPostcode,
    List<String> allowedCountryCodes = const [],
  }) {
    if (item is! Map<String, dynamic>) return null;

    final itemTypes =
        (item['types'] as List?)?.map((e) => e.toString()).toList() ?? [];
    // Reject broad geographic types that do not represent a postal code area or place
    if (itemTypes.contains('country') || itemTypes.contains('continent')) {
      return null;
    }

    final formattedAddress = item['formatted_address']?.toString() ?? '';
    final addressComponents = item['address_components'] as List? ?? [];

    String? street;
    String? streetNumber;
    String? locality;
    String? postalTown;
    String? sublocality;
    String? adminArea3;
    String? adminArea2;
    String? adminArea1;
    String? postcode;
    String? country;
    String? candidateCountryCode;

    for (final comp in addressComponents) {
      if (comp is! Map<String, dynamic>) continue;
      final types =
          (comp['types'] as List?)?.map((e) => e.toString()).toList() ?? [];
      final longName = comp['long_name']?.toString() ?? '';
      final shortName = comp['short_name']?.toString() ?? '';

      if (types.contains('street_number')) {
        streetNumber = longName;
      } else if (types.contains('route')) {
        street = longName;
      } else if (types.contains('postal_town')) {
        postalTown = longName;
      } else if (types.contains('locality')) {
        locality = longName;
      } else if (types.contains('sublocality') ||
          types.contains('sublocality_level_1')) {
        sublocality = longName;
      } else if (types.contains('administrative_area_level_3')) {
        adminArea3 = longName;
      } else if (types.contains('administrative_area_level_2')) {
        adminArea2 = longName;
      } else if (types.contains('administrative_area_level_1')) {
        adminArea1 = longName;
      } else if (types.contains('postal_code')) {
        postcode = longName;
      } else if (types.contains('country')) {
        country = longName;
        candidateCountryCode = shortName.toUpperCase();
      }
    }

    // Must contain a postal code component
    if (postcode == null || postcode.trim().isEmpty) {
      return null;
    }

    // If allowedCountryCodes is specified, verify candidate country matches
    if (allowedCountryCodes.isNotEmpty && candidateCountryCode != null) {
      if (!allowedCountryCodes.contains(candidateCountryCode)) {
        return null;
      }
    }

    String? fullStreet;
    if (streetNumber != null && street != null) {
      fullStreet = '$streetNumber $street';
    } else if (street != null) {
      fullStreet = street;
    }

    // City preference: postal_town -> locality -> sublocality -> adminArea3 -> adminArea2
    final resolvedCity =
        postalTown ?? locality ?? sublocality ?? adminArea3 ?? adminArea2;
    final resolvedState = adminArea1 ?? adminArea2;

    double? lat;
    double? lng;
    if (item['geometry'] != null && item['geometry'] is Map<String, dynamic>) {
      final geom = item['geometry'] as Map<String, dynamic>;
      if (geom['location'] != null &&
          geom['location'] is Map<String, dynamic>) {
        final loc = geom['location'] as Map<String, dynamic>;
        lat = (loc['lat'] as num?)?.toDouble();
        lng = (loc['lng'] as num?)?.toDouble();
      }
    }

    final resolvedCountry =
        country ?? (countryFallback.isNotEmpty ? countryFallback : null);
    if (resolvedCountry == null) {
      return null;
    }

    return AddressCandidate(
      formattedAddress: formattedAddress,
      street: fullStreet,
      city: resolvedCity,
      state: resolvedState,
      country: resolvedCountry,
      postcode: postcode,
      latitude: lat,
      longitude: lng,
    );
  }
}
