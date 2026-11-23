import 'package:flutter/foundation.dart';
import '../../requester/models/profile_model.dart';

/// Cleans and trims location strings, treating null, empty, and literal 'null'/'undefined' as null.
String? _cleanLocationField(String? value) {
  if (value == null) return null;
  final trimmed = value.trim();
  if (trimmed.isEmpty ||
      trimmed.toLowerCase() == 'null' ||
      trimmed.toLowerCase() == 'undefined') {
    return null;
  }
  return trimmed;
}

/// Dynamically formats the location from the logged-in user's [ProfileModel].
///
/// Hierarchy:
/// 1. City, Country (e.g. Palakkad, India)
/// 2. If city unavailable: State, Country (e.g. Kerala, India)
/// 3. If state unavailable: Country (e.g. India)
/// 4. If country unavailable: Address
/// 5. If all location fields unavailable: N/A
String formatProfileLocation(ProfileModel? profile) {
  final city = _cleanLocationField(profile?.city);
  final state = _cleanLocationField(profile?.state);
  final country = _cleanLocationField(profile?.country);
  final address = _cleanLocationField(profile?.address);

  // Safe debug logging required by specification
  debugPrint('PROFILE LOCATION:');
  debugPrint('city=$city');
  debugPrint('state=$state');
  debugPrint('country=$country');

  String displayLocation;
  if (city != null && country != null) {
    displayLocation = '$city, $country';
  } else if (state != null && country != null) {
    displayLocation = '$state, $country';
  } else if (country != null) {
    displayLocation = country;
  } else if (city != null && state != null) {
    displayLocation = '$city, $state';
  } else if (city != null) {
    displayLocation = city;
  } else if (state != null) {
    displayLocation = state;
  } else if (address != null) {
    displayLocation = address;
  } else {
    displayLocation = 'N/A';
  }

  debugPrint('DISPLAY LOCATION:');
  debugPrint(displayLocation);

  return displayLocation;
}

/// Formats the proposal terms, ensuring it displays 'Fixed Price' as required.
String formatProposalTerms([dynamic pricingType, dynamic fallback]) {
  debugPrint('TERMS:');
  debugPrint('Fixed Price');

  if (pricingType != null) {
    final str = pricingType.toString().trim();
    if (str.isNotEmpty &&
        str.toLowerCase() != 'null' &&
        str.toLowerCase() != 'undefined') {
      if (str.toLowerCase().contains('fixed')) {
        return 'Fixed Price';
      }
    }
  }

  // Fallback as strictly required: "For this proposal card, the displayed Terms should be exactly: Fixed Price"
  return 'Fixed Price';
}
