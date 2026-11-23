import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:dio/dio.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geocoding/geocoding.dart';
import 'package:provider/provider.dart';

import '../../models/rfq_draft.dart';
import '../../models/service_location_request_model.dart';
import '../../providers/project_request_provider.dart';
import '../../providers/profile_provider.dart';
import '../../models/profile_model.dart';
import '../../widgets/create_rfq/rfq_step_header_widget.dart';
import '../../widgets/create_rfq/rfq_section_card_widget.dart';
import '../../widgets/create_rfq/rfq_section_header_widget.dart';
import '../../widgets/create_rfq/rfq_custom_textfield_widget.dart';
import '../../widgets/create_rfq/rfq_country_dropdown_widget.dart';
import '../../widgets/create_rfq/rfq_continue_button_widget.dart';
import '../../../shared/constants/app_colors.dart';
import '../../services/address_lookup_service.dart';
import '../../../shared/widgets/international_phone_field_widget.dart';
import '../../../shared/utils/phone_number_utils.dart';
import '../auth/map_selection_screen.dart';
import 'schedule_priority_screen.dart';

class ServiceLocationScreen extends StatefulWidget {
  final RfqDraft draft;
  final AddressLookupService? addressLookupService;

  const ServiceLocationScreen({
    super.key,
    required this.draft,
    this.addressLookupService,
  });

  @override
  State<ServiceLocationScreen> createState() => ServiceLocationScreenState();
}

class ServiceLocationScreenState extends State<ServiceLocationScreen> {
  final TextEditingController _siteNameController = TextEditingController();
  final TextEditingController _buildingController = TextEditingController();
  final TextEditingController _streetController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _stateController = TextEditingController();
  final TextEditingController _postcodeController = TextEditingController();
  final TextEditingController _contactPersonController =
      TextEditingController();
  final TextEditingController _jobTitleController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _instructionsController = TextEditingController();

  // GlobalKeys for auto-scrolling to invalid fields
  final GlobalKey _siteNameKey = GlobalKey();
  final GlobalKey _locationKey = GlobalKey();
  final GlobalKey _buildingKey = GlobalKey();
  final GlobalKey _streetKey = GlobalKey();
  final GlobalKey _cityKey = GlobalKey();
  final GlobalKey _stateKey = GlobalKey();
  final GlobalKey _postcodeKey = GlobalKey();
  final GlobalKey _contactPersonKey = GlobalKey();
  final GlobalKey _phoneKey = GlobalKey();
  final GlobalKey _instructionsKey = GlobalKey();

  // Error map for field validation
  final Map<String, bool> _fieldErrors = {};
  String? _phoneErrorMessage;

  String _selectedCountry = 'United Kingdom';
  Timer? _debounce;
  double? _latitude;
  double? _longitude;
  GoogleMapController? _mapController;

  late final AddressLookupService _addressLookupService;
  Timer? _postcodeDebounce;
  bool _isLookingUpPostcode = false;
  String? _postcodeErrorMessage;
  String? _postcodeStatusMessage;
  String _lastLookedUpPostcode = '';
  String _lastLookedUpCountry = '';
  bool _isAutoFilledSuccess = false;

  int _lookupRequestId = 0;
  bool _hasAutoFilledAddress = false;
  String? _lastAutoFilledStreet;
  String? _lastAutoFilledCity;
  String? _lastAutoFilledState;
  String? _lastAutoFilledCountry;

  @visibleForTesting
  void setCoordinatesForTesting(double lat, double lng) {
    setState(() {
      _latitude = lat;
      _longitude = lng;
      _fieldErrors['location'] = false;
    });
  }

  /// Resolves field value according to strict priority:
  /// 1. Existing request/draft value (highest priority)
  /// 2. Profile value
  /// 3. Empty string
  String _resolveValue(String? requestOrDraftValue, String? profileValue) {
    if (requestOrDraftValue != null && requestOrDraftValue.trim().isNotEmpty) {
      final val = requestOrDraftValue.trim();
      if (val.toLowerCase() != 'null' && val.toLowerCase() != 'undefined') {
        return val;
      }
    }
    if (profileValue != null && profileValue.trim().isNotEmpty) {
      final val = profileValue.trim();
      if (val.toLowerCase() != 'null' && val.toLowerCase() != 'undefined') {
        return val;
      }
    }
    return '';
  }

  void _initializeControllers(ProfileModel? profile) {
    // 1. Site Details: Only from request/draft. Never companyName.
    _siteNameController.text = _resolveValue(widget.draft.siteName, null);

    // 2. Address Details
    _buildingController.text = _resolveValue(widget.draft.building, null);
    _streetController.text = _resolveValue(
      widget.draft.street,
      profile?.address,
    );
    _cityController.text = _resolveValue(widget.draft.city, profile?.city);
    _stateController.text = _resolveValue(widget.draft.state, profile?.state);
    _postcodeController.text = _resolveValue(
      widget.draft.postcode,
      profile?.pincode,
    );
    if (_postcodeController.text.isNotEmpty) {
      _lastLookedUpPostcode = _postcodeController.text.trim();
    }

    // Country
    final resolvedCountry = _resolveValue(
      widget.draft.country,
      profile?.country,
    );
    if (resolvedCountry.isNotEmpty) {
      _selectedCountry = resolvedCountry;
    }

    // 3. Site Contact
    _contactPersonController.text = _resolveValue(
      widget.draft.contactPerson,
      profile?.fullName,
    );
    _jobTitleController.text = _resolveValue(widget.draft.jobTitle, null);

    // Phone Number & Country formatting
    final rawPhone = _resolveValue(
      widget.draft.phoneNumber,
      profile?.phoneNumber,
    );
    if (rawPhone.isNotEmpty) {
      final detected = PhoneNumberUtils.detectCountryFromPhone(rawPhone);
      if (detected != null && resolvedCountry.isEmpty) {
        _selectedCountry = detected.name;
      }
      final countryInfo = PhoneNumberUtils.getCountryInfo(_selectedCountry);
      final digits = PhoneNumberUtils.extractNationalDigits(
        rawPhone,
        dialCode: countryInfo.dialCode,
      );
      _phoneController.text = PhoneNumberUtils.formatNationalNumber(
        digits,
        countryCode: countryInfo.countryCode,
        dialCode: countryInfo.dialCode,
      );
    } else {
      _phoneController.text = '';
    }

    _emailController.text = _resolveValue(
      widget.draft.emailAddress,
      profile?.email,
    );
    _instructionsController.text = _resolveValue(
      widget.draft.accessInstructions,
      null,
    );

    _latitude = widget.draft.latitude;
    _longitude = widget.draft.longitude;
  }

  /// If profile was loaded asynchronously, fills only fields that remain empty and had no draft value
  void _fillFromProfileIfEmpty(ProfileModel? profile) {
    if (profile == null) return;

    bool addressUpdated = false;

    if (_streetController.text.trim().isEmpty &&
        (widget.draft.street == null || widget.draft.street!.trim().isEmpty)) {
      final val = _resolveValue(null, profile.address);
      if (val.isNotEmpty) {
        _streetController.text = val;
        addressUpdated = true;
      }
    }

    if (_cityController.text.trim().isEmpty &&
        (widget.draft.city == null || widget.draft.city!.trim().isEmpty)) {
      final val = _resolveValue(null, profile.city);
      if (val.isNotEmpty) {
        _cityController.text = val;
        addressUpdated = true;
      }
    }

    if (_stateController.text.trim().isEmpty &&
        (widget.draft.state == null || widget.draft.state!.trim().isEmpty)) {
      final val = _resolveValue(null, profile.state);
      if (val.isNotEmpty) {
        _stateController.text = val;
        addressUpdated = true;
      }
    }

    if (_postcodeController.text.trim().isEmpty &&
        (widget.draft.postcode == null ||
            widget.draft.postcode!.trim().isEmpty)) {
      final val = _resolveValue(null, profile.pincode);
      if (val.isNotEmpty) {
        _postcodeController.text = val;
        _lastLookedUpPostcode = val;
        addressUpdated = true;
        if (_cityController.text.trim().isEmpty ||
            _stateController.text.trim().isEmpty) {
          _triggerPostcodeLookup(force: true);
        }
      }
    }

    if (widget.draft.country == null || widget.draft.country!.trim().isEmpty) {
      final val = _resolveValue(null, profile.country);
      if (val.isNotEmpty) {
        setState(() {
          _selectedCountry = val;
        });
      }
    }

    if (_contactPersonController.text.trim().isEmpty &&
        (widget.draft.contactPerson == null ||
            widget.draft.contactPerson!.trim().isEmpty)) {
      final val = _resolveValue(null, profile.fullName);
      if (val.isNotEmpty) {
        _contactPersonController.text = val;
      }
    }

    if (_phoneController.text.trim().isEmpty &&
        (widget.draft.phoneNumber == null ||
            widget.draft.phoneNumber!.trim().isEmpty)) {
      final rawPhone = _resolveValue(null, profile.phoneNumber);
      if (rawPhone.isNotEmpty) {
        final detected = PhoneNumberUtils.detectCountryFromPhone(rawPhone);
        if (detected != null &&
            (profile.country == null || profile.country!.trim().isEmpty)) {
          setState(() {
            _selectedCountry = detected.name;
          });
        }
        final countryInfo = PhoneNumberUtils.getCountryInfo(_selectedCountry);
        final digits = PhoneNumberUtils.extractNationalDigits(
          rawPhone,
          dialCode: countryInfo.dialCode,
        );
        _phoneController.text = PhoneNumberUtils.formatNationalNumber(
          digits,
          countryCode: countryInfo.countryCode,
          dialCode: countryInfo.dialCode,
        );
      }
    }

    if (_emailController.text.trim().isEmpty &&
        (widget.draft.emailAddress == null ||
            widget.draft.emailAddress!.trim().isEmpty)) {
      final val = _resolveValue(null, profile.email);
      if (val.isNotEmpty) {
        _emailController.text = val;
      }
    }

    if (addressUpdated && _latitude == null && _longitude == null) {
      _performForwardGeocoding();
    }
  }

  @override
  void initState() {
    super.initState();

    ProfileModel? profile;
    try {
      final profileProvider = Provider.of<ProfileProvider>(
        context,
        listen: false,
      );
      profile = profileProvider.profile;
      if (profile == null) {
        profileProvider.fetchProfile().then((_) {
          if (mounted) {
            _fillFromProfileIfEmpty(profileProvider.profile);
          }
        });
      }
    } catch (_) {
      profile = null;
    }

    // Initialize all controllers once with priority rules
    _addressLookupService =
        widget.addressLookupService ?? AddressLookupService();
    _initializeControllers(profile);

    if ((_latitude == null || _longitude == null) &&
        (_streetController.text.isNotEmpty ||
            _cityController.text.isNotEmpty ||
            _postcodeController.text.isNotEmpty)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _performForwardGeocoding();
      });
    }

    if (_postcodeController.text.isNotEmpty &&
        (_cityController.text.isEmpty || _stateController.text.isEmpty)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _triggerPostcodeLookup(force: true);
      });
    }

    // Address listeners for forward geocoding
    _buildingController.addListener(_onAddressChanged);
    _streetController.addListener(_onAddressChanged);
    _cityController.addListener(_onAddressChanged);
    _stateController.addListener(_onAddressChanged);
    _postcodeController.addListener(_onAddressChanged);
    _postcodeController.addListener(_onPostcodeControllerInput);

    // Error clearing listeners
    _siteNameController.addListener(
      () => _clearErrorIfValid('siteName', _siteNameController.text),
    );
    _streetController.addListener(
      () => _clearErrorIfValid('street', _streetController.text),
    );
    _buildingController.addListener(
      () => _clearErrorIfValid(
        'street',
        '${_buildingController.text}${_streetController.text}',
      ),
    );
    _cityController.addListener(
      () => _clearErrorIfValid('city', _cityController.text),
    );
    _stateController.addListener(
      () => _clearErrorIfValid('state', _stateController.text),
    );
    _postcodeController.addListener(
      () => _clearErrorIfValid('postcode', _postcodeController.text),
    );
    _contactPersonController.addListener(
      () => _clearErrorIfValid('contactPerson', _contactPersonController.text),
    );
    _phoneController.addListener(_onPhoneChanged);
    _instructionsController.addListener(
      () => _clearErrorIfValid('instructions', _instructionsController.text),
    );
  }

  void _onPhoneChanged() {
    if (_fieldErrors['phone'] == true) {
      final countryInfo = PhoneNumberUtils.getCountryInfo(_selectedCountry);
      final err = PhoneNumberUtils.validatePhoneNumber(
        _phoneController.text,
        dialCode: countryInfo.dialCode,
        countryCode: countryInfo.countryCode,
        countryName: countryInfo.name,
        isRequired: true,
      );
      if (err == null) {
        setState(() {
          _fieldErrors['phone'] = false;
          _phoneErrorMessage = null;
        });
      }
    }
  }

  void _clearErrorIfValid(String fieldKey, String text) {
    if (_fieldErrors[fieldKey] == true && text.trim().isNotEmpty) {
      setState(() {
        _fieldErrors[fieldKey] = false;
      });
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _postcodeDebounce?.cancel();
    _buildingController.removeListener(_onAddressChanged);
    _streetController.removeListener(_onAddressChanged);
    _cityController.removeListener(_onAddressChanged);
    _stateController.removeListener(_onAddressChanged);
    _postcodeController.removeListener(_onAddressChanged);
    _postcodeController.removeListener(_onPostcodeControllerInput);

    _siteNameController.dispose();
    _buildingController.dispose();
    _streetController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _postcodeController.dispose();
    _contactPersonController.dispose();
    _jobTitleController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _instructionsController.dispose();
    super.dispose();
  }

  void _onAddressChanged() {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 800), () {
      _performForwardGeocoding();
    });
  }

  Future<void> _performForwardGeocoding() async {
    String address = [
      _buildingController.text,
      _streetController.text,
      _cityController.text,
      _stateController.text,
      _postcodeController.text,
      _selectedCountry,
    ].where((s) => s.trim().isNotEmpty).join(', ');

    if (address.split(',').length < 2 && address.length < 5) return;

    try {
      List<Location> locations = await Geocoding().locationFromAddress(address);
      if (locations.isNotEmpty) {
        final loc = locations.first;
        if (!mounted) return;
        setState(() {
          _latitude = loc.latitude;
          _longitude = loc.longitude;
          _fieldErrors['location'] = false;
        });
        _moveMapCamera();
      }
    } catch (e) {
      // Handle not found silently to not interrupt typing
    }
  }

  static const String _googleMapsApiKey =
      "AIzaSyDmZquu7oN4Z3vMXBq_9go84gL3Mo1VzRU";

  Future<void> _performReverseGeocoding(double lat, double lng) async {
    try {
      List<Placemark> placemarks = await Geocoding().placemarkFromCoordinates(
        lat,
        lng,
      );
      if (placemarks.isNotEmpty) {
        Placemark place = placemarks.first;
        if (!mounted) return;

        setState(() {
          _buildingController.removeListener(_onAddressChanged);
          _streetController.removeListener(_onAddressChanged);
          _cityController.removeListener(_onAddressChanged);
          _stateController.removeListener(_onAddressChanged);
          _postcodeController.removeListener(_onAddressChanged);

          String building = place.subThoroughfare ?? place.name ?? '';
          String street = place.thoroughfare ?? '';
          if (building == street) {
            building = '';
          }

          _buildingController.text = building;
          _streetController.text = street;
          _cityController.text = place.locality ?? '';
          _stateController.text = place.administrativeArea ?? '';
          _postcodeController.text = place.postalCode ?? '';
          _lastLookedUpPostcode = _postcodeController.text.trim();
          _postcodeErrorMessage = null;
          _postcodeStatusMessage = 'Address details auto-filled';
          _isAutoFilledSuccess = true;

          if (place.country != null && place.country!.isNotEmpty) {
            _selectedCountry = place.country!;
          }

          _fieldErrors['street'] = false;
          _fieldErrors['city'] = false;
          _fieldErrors['state'] = false;
          _fieldErrors['postcode'] = false;
          _fieldErrors['location'] = false;

          _buildingController.addListener(_onAddressChanged);
          _streetController.addListener(_onAddressChanged);
          _cityController.addListener(_onAddressChanged);
          _stateController.addListener(_onAddressChanged);
          _postcodeController.addListener(_onAddressChanged);
        });
        return;
      }
    } catch (e) {
      // Handle error silently and fallback
    }

    // Fallback to Google Maps API
    try {
      final response = await Dio().get(
        'https://maps.googleapis.com/maps/api/geocode/json',
        queryParameters: {'latlng': '$lat,$lng', 'key': _googleMapsApiKey},
      );

      if (response.data['status'] == 'OK' &&
          (response.data['results'] as List).isNotEmpty) {
        final addressComponents =
            response.data['results'][0]['address_components'] as List;

        String building = '';
        String street = '';
        String locality = '';
        String state = '';
        String postcode = '';
        String country = '';

        for (var component in addressComponents) {
          List types = component['types'];
          if (types.contains('street_number')) {
            building = component['long_name'];
          } else if (types.contains('route')) {
            street = component['long_name'];
          } else if (types.contains('locality') ||
              types.contains('postal_town')) {
            locality = component['long_name'];
          } else if (types.contains('administrative_area_level_1')) {
            state = component['long_name'];
          } else if (types.contains('postal_code')) {
            postcode = component['long_name'];
          } else if (types.contains('country')) {
            country = component['long_name'];
          }
        }

        if (building == street) {
          building = '';
        }

        if (!mounted) return;
        setState(() {
          _buildingController.removeListener(_onAddressChanged);
          _streetController.removeListener(_onAddressChanged);
          _cityController.removeListener(_onAddressChanged);
          _stateController.removeListener(_onAddressChanged);
          _postcodeController.removeListener(_onAddressChanged);

          _buildingController.text = building;
          _streetController.text = street;
          _cityController.text = locality;
          _stateController.text = state;
          _postcodeController.text = postcode;
          _lastLookedUpPostcode = postcode;
          _postcodeErrorMessage = null;
          _postcodeStatusMessage = 'Address details auto-filled';
          _isAutoFilledSuccess = true;
          if (country.isNotEmpty) _selectedCountry = country;

          _fieldErrors['street'] = false;
          _fieldErrors['city'] = false;
          _fieldErrors['state'] = false;
          _fieldErrors['postcode'] = false;
          _fieldErrors['location'] = false;

          _buildingController.addListener(_onAddressChanged);
          _streetController.addListener(_onAddressChanged);
          _cityController.addListener(_onAddressChanged);
          _stateController.addListener(_onAddressChanged);
          _postcodeController.addListener(_onAddressChanged);
        });
      }
    } catch (e) {
      // Ignore fallback errors
    }
  }

  void _clearAutoFilledAddressFieldsIfAny() {
    if (!_hasAutoFilledAddress) return;

    _buildingController.removeListener(_onAddressChanged);
    _streetController.removeListener(_onAddressChanged);
    _cityController.removeListener(_onAddressChanged);
    _stateController.removeListener(_onAddressChanged);
    _postcodeController.removeListener(_onAddressChanged);

    if (_lastAutoFilledStreet != null &&
        _streetController.text == _lastAutoFilledStreet) {
      _streetController.text = '';
    }
    if (_lastAutoFilledCity != null &&
        _cityController.text == _lastAutoFilledCity) {
      _cityController.text = '';
    }
    if (_lastAutoFilledState != null &&
        _stateController.text == _lastAutoFilledState) {
      _stateController.text = '';
    }
    if (_lastAutoFilledCountry != null &&
        _selectedCountry == _lastAutoFilledCountry) {
      final draftCountry = widget.draft.country;
      _selectedCountry =
          (draftCountry != null && draftCountry.trim().isNotEmpty)
          ? draftCountry.trim()
          : 'United Kingdom';
    }

    _hasAutoFilledAddress = false;
    _lastAutoFilledStreet = null;
    _lastAutoFilledCity = null;
    _lastAutoFilledState = null;
    _lastAutoFilledCountry = null;

    _buildingController.addListener(_onAddressChanged);
    _streetController.addListener(_onAddressChanged);
    _cityController.addListener(_onAddressChanged);
    _stateController.addListener(_onAddressChanged);
    _postcodeController.addListener(_onAddressChanged);
  }

  void _onCountryChanged(String newCountry) {
    if (_selectedCountry == newCountry) return;

    _lookupRequestId++;
    _postcodeDebounce?.cancel();

    _clearAutoFilledAddressFieldsIfAny();

    setState(() {
      _selectedCountry = newCountry;
      _isAutoFilledSuccess = false;
      _postcodeStatusMessage = null;
      _postcodeErrorMessage = null;
      _fieldErrors['postcode'] = false;
    });

    if (_postcodeController.text.trim().isNotEmpty) {
      _triggerPostcodeLookup(force: true);
    } else {
      _onAddressChanged();
    }
  }

  void _onPostcodeControllerInput() {
    final text = _postcodeController.text;

    // Keystroke invalidates any pending in-flight lookup
    _lookupRequestId++;
    _postcodeDebounce?.cancel();

    // Clear previous success indicator & status while new lookup is pending or user edits
    if (_isAutoFilledSuccess || _postcodeStatusMessage != null) {
      setState(() {
        _isAutoFilledSuccess = false;
        _postcodeStatusMessage = null;
      });
    }

    // Clear stale auto-filled address fields from previous postcode
    _clearAutoFilledAddressFieldsIfAny();

    if (_fieldErrors['postcode'] == true && text.trim().isNotEmpty) {
      setState(() {
        _fieldErrors['postcode'] = false;
        _postcodeErrorMessage = null;
      });
    }

    if (text.trim().isEmpty) {
      if (_isLookingUpPostcode || _postcodeErrorMessage != null) {
        setState(() {
          _isLookingUpPostcode = false;
          _postcodeErrorMessage = null;
        });
      }
      return;
    }

    _postcodeDebounce = Timer(const Duration(milliseconds: 700), () {
      _triggerPostcodeLookup();
    });
  }

  Future<void> _triggerPostcodeLookup({bool force = false}) async {
    final text = _postcodeController.text.trim();
    if (text.isEmpty) return;

    final currentCountry = _selectedCountry;

    final validation = AddressLookupService.validatePostcode(
      text,
      currentCountry,
    );
    if (!validation.isValid) {
      if (mounted) {
        setState(() {
          _postcodeErrorMessage = validation.errorMessage;
          _fieldErrors['postcode'] = true;
          _postcodeStatusMessage = null;
          _isAutoFilledSuccess = false;
          _isLookingUpPostcode = false;
        });
      }
      return;
    }

    if (!force &&
        _lastLookedUpPostcode.toUpperCase() == text.toUpperCase() &&
        _lastLookedUpCountry.toUpperCase() == currentCountry.toUpperCase()) {
      return;
    }

    final requestId = ++_lookupRequestId;

    _clearAutoFilledAddressFieldsIfAny();

    if (mounted) {
      setState(() {
        _isLookingUpPostcode = true;
        _postcodeErrorMessage = null;
        _postcodeStatusMessage = null;
        _fieldErrors['postcode'] = false;
        _isAutoFilledSuccess = false;
      });
    }

    try {
      final result = await _addressLookupService.lookupPostcode(
        postcode: text,
        country: currentCountry,
      );

      // Async safety: verify response matches current active request, postcode, and country
      if (!mounted ||
          requestId != _lookupRequestId ||
          _postcodeController.text.trim().toUpperCase() != text.toUpperCase() ||
          _selectedCountry.toUpperCase() != currentCountry.toUpperCase()) {
        return;
      }

      _lastLookedUpPostcode = text;
      _lastLookedUpCountry = currentCountry;

      if (result.success) {
        if (result.isMultiple && result.candidates.isNotEmpty) {
          setState(() {
            _isLookingUpPostcode = false;
          });
          _showMultipleLocationsSheet(result.candidates, requestId: requestId);
        } else if (result.candidates.isNotEmpty) {
          _applyCandidateAddress(result.candidates.first);
        } else {
          final candidate = AddressCandidate(
            formattedAddress: [
              result.street,
              result.city,
              result.state,
              result.country,
            ].where((e) => e != null && e.isNotEmpty).join(', '),
            street: result.street,
            city: result.city,
            state: result.state,
            country: result.country ?? currentCountry,
            postcode: result.postcode ?? text,
            latitude: result.latitude,
            longitude: result.longitude,
          );
          _applyCandidateAddress(candidate);
        }
      } else {
        setState(() {
          _isLookingUpPostcode = false;
          _postcodeErrorMessage =
              result.errorMessage ??
              'No reliable address match found. Please enter your address manually.';
          _isAutoFilledSuccess = false;
        });
      }
    } catch (_) {
      if (!mounted || requestId != _lookupRequestId) return;
      setState(() {
        _isLookingUpPostcode = false;
        _postcodeErrorMessage =
            'No reliable address match found. Please enter your address manually.';
        _isAutoFilledSuccess = false;
      });
    }
  }

  void _applyCandidateAddress(AddressCandidate candidate) {
    setState(() {
      _buildingController.removeListener(_onAddressChanged);
      _streetController.removeListener(_onAddressChanged);
      _cityController.removeListener(_onAddressChanged);
      _stateController.removeListener(_onAddressChanged);
      _postcodeController.removeListener(_onAddressChanged);
      _postcodeController.removeListener(_onPostcodeControllerInput);

      // Explicitly set street: if new lookup returns no street, keep it empty. Never retain previous.
      _streetController.text = candidate.street ?? '';
      _cityController.text = candidate.city ?? '';
      _stateController.text = candidate.state ?? '';
      if (candidate.country != null && candidate.country!.isNotEmpty) {
        _selectedCountry = candidate.country!;
      }
      _lastLookedUpPostcode =
          candidate.postcode ?? _postcodeController.text.trim();
      _lastLookedUpCountry = _selectedCountry;

      if (candidate.latitude != null && candidate.longitude != null) {
        _latitude = candidate.latitude;
        _longitude = candidate.longitude;
        _fieldErrors['location'] = false;
        _moveMapCamera();
      }

      _hasAutoFilledAddress = true;
      _lastAutoFilledStreet = _streetController.text;
      _lastAutoFilledCity = _cityController.text;
      _lastAutoFilledState = _stateController.text;
      _lastAutoFilledCountry = _selectedCountry;

      _fieldErrors['street'] = false;
      _fieldErrors['city'] = false;
      _fieldErrors['state'] = false;
      _fieldErrors['postcode'] = false;

      _isLookingUpPostcode = false;
      _postcodeErrorMessage = null;
      _postcodeStatusMessage = 'Address details auto-filled';
      _isAutoFilledSuccess = true;

      _buildingController.addListener(_onAddressChanged);
      _streetController.addListener(_onAddressChanged);
      _cityController.addListener(_onAddressChanged);
      _stateController.addListener(_onAddressChanged);
      _postcodeController.addListener(_onAddressChanged);
      _postcodeController.addListener(_onPostcodeControllerInput);
    });
  }

  void _showMultipleLocationsSheet(
    List<AddressCandidate> candidates, {
    required int requestId,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Multiple Locations Found',
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF1F2937),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                Text(
                  'Please select your specific address:',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    color: const Color(0xFF6B7280),
                  ),
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: candidates.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, index) {
                      final candidate = candidates[index];
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 4,
                          horizontal: 8,
                        ),
                        leading: const Icon(
                          Icons.location_on_outlined,
                          color: AppColors.primary,
                        ),
                        title: Text(
                          candidate.formattedAddress,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        subtitle: candidate.city != null
                            ? Text(
                                [
                                      candidate.city,
                                      candidate.state,
                                      candidate.country,
                                    ]
                                    .where((e) => e != null && e.isNotEmpty)
                                    .join(', '),
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  color: Colors.grey[600],
                                ),
                              )
                            : null,
                        onTap: () {
                          Navigator.pop(ctx);
                          if (mounted && requestId == _lookupRequestId) {
                            _applyCandidateAddress(candidate);
                          }
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _getPostcodeHint(String country) {
    final info = PhoneNumberUtils.getCountryInfo(country);
    switch (info.countryCode.toUpperCase()) {
      case 'GB':
        return 'e.g. SW1A 1AA';
      case 'US':
        return 'e.g. 90210';
      case 'CA':
        return 'e.g. K1A 0B1';
      case 'AU':
        return 'e.g. 2000';
      case 'IN':
        return 'e.g. 560001';
      case 'DE':
        return 'e.g. 10115';
      case 'FR':
        return 'e.g. 75008';
      default:
        return 'e.g. SW1A 1AA';
    }
  }

  void _moveMapCamera() {
    if (_mapController != null && _latitude != null && _longitude != null) {
      _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(LatLng(_latitude!, _longitude!), 15),
      );
    }
  }

  bool _validateForm() {
    setState(() {
      _fieldErrors.clear();

      if (_siteNameController.text.trim().isEmpty) {
        _fieldErrors['siteName'] = true;
      }
      if (_latitude == null || _longitude == null) {
        _fieldErrors['location'] = true;
      }
      if (_postcodeController.text.trim().isEmpty) {
        _fieldErrors['postcode'] = true;
      } else {
        final validation = AddressLookupService.validatePostcode(
          _postcodeController.text,
          _selectedCountry,
        );
        if (!validation.isValid) {
          _fieldErrors['postcode'] = true;
          _postcodeErrorMessage = validation.errorMessage;
        }
      }
      if (_streetController.text.trim().isEmpty &&
          _buildingController.text.trim().isEmpty) {
        _fieldErrors['street'] = true;
      }
      if (_cityController.text.trim().isEmpty) {
        _fieldErrors['city'] = true;
      }
      if (_stateController.text.trim().isEmpty) {
        _fieldErrors['state'] = true;
      }
      if (_contactPersonController.text.trim().isEmpty) {
        _fieldErrors['contactPerson'] = true;
      }
      final countryInfo = PhoneNumberUtils.getCountryInfo(_selectedCountry);
      final phoneErr = PhoneNumberUtils.validatePhoneNumber(
        _phoneController.text,
        dialCode: countryInfo.dialCode,
        countryCode: countryInfo.countryCode,
        countryName: countryInfo.name,
        isRequired: true,
      );
      if (phoneErr != null) {
        _fieldErrors['phone'] = true;
        _phoneErrorMessage = phoneErr;
      } else {
        _phoneErrorMessage = null;
      }
      if (_instructionsController.text.trim().isEmpty) {
        _fieldErrors['instructions'] = true;
      }
    });

    if (_fieldErrors.isNotEmpty) {
      // Auto-scroll to the first invalid field
      GlobalKey? firstInvalidKey;
      if (_fieldErrors['siteName'] == true) {
        firstInvalidKey = _siteNameKey;
      } else if (_fieldErrors['location'] == true) {
        firstInvalidKey = _locationKey;
      } else if (_fieldErrors['postcode'] == true) {
        firstInvalidKey = _postcodeKey;
      } else if (_fieldErrors['street'] == true) {
        firstInvalidKey = _streetKey;
      } else if (_fieldErrors['city'] == true) {
        firstInvalidKey = _cityKey;
      } else if (_fieldErrors['building'] == true) {
        firstInvalidKey = _buildingKey;
      } else if (_fieldErrors['state'] == true) {
        firstInvalidKey = _stateKey;
      } else if (_fieldErrors['contactPerson'] == true) {
        firstInvalidKey = _contactPersonKey;
      } else if (_fieldErrors['phone'] == true) {
        firstInvalidKey = _phoneKey;
      } else if (_fieldErrors['instructions'] == true) {
        firstInvalidKey = _instructionsKey;
      }

      if (firstInvalidKey?.currentContext != null) {
        Scrollable.ensureVisible(
          firstInvalidKey!.currentContext!,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeInOut,
          alignment: 0.1,
        );
      }
      return false;
    }

    return true;
  }

  Widget _buildLabel(
    String text, {
    bool isRequired = false,
    double top = 16.0,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8.0, top: top),
      child: RichText(
        text: TextSpan(
          text: text,
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF374151),
          ),
          children: [
            if (isRequired)
              TextSpan(
                text: ' *',
                style: GoogleFonts.poppins(color: Colors.red),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      behavior: HitTestBehavior.translucent,
      child: Scaffold(
        backgroundColor: Colors.grey[50],
        appBar: const RfqStepHeaderWidget(
          title: 'Service Location',
          stepText: 'Step 3 of 6',
          currentStep: 3,
          showNotificationIcon: false,
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 24.0,
                vertical: 24.0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Site Details
                  RfqSectionCardWidget(
                    key: _siteNameKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        RfqSectionHeaderWidget(
                          title: widget.draft.isDomestic
                              ? 'Property Details'
                              : 'Site Details',
                          icon: widget.draft.isDomestic
                              ? Icons.home_work_outlined
                              : Icons.storefront_outlined,
                        ),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: RichText(
                            text: TextSpan(
                              text: widget.draft.isDomestic
                                  ? 'Property Name'
                                  : 'Site Name',
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF374151),
                              ),
                              children: [
                                TextSpan(
                                  text: ' *',
                                  style: GoogleFonts.poppins(color: Colors.red),
                                ),
                              ],
                            ),
                          ),
                        ),
                        RfqCustomTextFieldWidget(
                          hint: widget.draft.isDomestic
                              ? "e.g. My Apartment, Home, Villa"
                              : "e.g. Tesco Distribution Centre",
                          controller: _siteNameController,
                          hasError: _fieldErrors['siteName'] == true,
                        ),
                      ],
                    ),
                  ),

                  // 2. Location (APPEARS BEFORE ADDRESS)
                  RfqSectionCardWidget(
                    key: _locationKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Flexible(
                              child: RfqSectionHeaderWidget(
                                title: 'Location Map',
                                icon: Icons.map_outlined,
                              ),
                            ),
                            InkWell(
                              onTap: () async {
                                final result = await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const MapSelectionScreen(),
                                  ),
                                );

                                if (result != null &&
                                    result is Map<String, dynamic>) {
                                  if (!context.mounted) return;
                                  setState(() {
                                    _latitude = result['latitude'];
                                    _longitude = result['longitude'];
                                    _fieldErrors['location'] = false;
                                  });

                                  await _performReverseGeocoding(
                                    _latitude!,
                                    _longitude!,
                                  );
                                  _moveMapCamera();
                                }
                              },
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                margin: const EdgeInsets.only(top: 0),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.grey[100],
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.my_location,
                                      size: 14,
                                      color: Colors.grey[700],
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Choose Map',
                                      style: GoogleFonts.poppins(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.grey[800],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        Container(
                          height: 150,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.grey[200],
                            borderRadius: BorderRadius.circular(16),
                            border: _fieldErrors['location'] == true
                                ? Border.all(color: Colors.red, width: 1.5)
                                : null,
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: _latitude != null && _longitude != null
                                ? IgnorePointer(
                                    child: GoogleMap(
                                      initialCameraPosition: CameraPosition(
                                        target: LatLng(_latitude!, _longitude!),
                                        zoom: 15,
                                      ),
                                      onMapCreated: (controller) {
                                        _mapController = controller;
                                      },
                                      markers: {
                                        Marker(
                                          markerId: const MarkerId(
                                            'selected_location',
                                          ),
                                          position: LatLng(
                                            _latitude!,
                                            _longitude!,
                                          ),
                                          icon:
                                              BitmapDescriptor.defaultMarkerWithHue(
                                                BitmapDescriptor.hueRed,
                                              ),
                                        ),
                                      },
                                      zoomControlsEnabled: false,
                                      mapToolbarEnabled: false,
                                      myLocationButtonEnabled: false,
                                      compassEnabled: false,
                                    ),
                                  )
                                : Center(
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.map_outlined,
                                          color:
                                              _fieldErrors['location'] == true
                                              ? Colors.red
                                              : Colors.grey[400],
                                          size: 40,
                                        ),
                                        if (_fieldErrors['location'] ==
                                            true) ...[
                                          const SizedBox(height: 4),
                                          Text(
                                            'Please select location on map',
                                            style: GoogleFonts.poppins(
                                              color: Colors.red,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 3. Address
                  RfqSectionCardWidget(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const RfqSectionHeaderWidget(
                          title: 'Address',
                          icon: Icons.location_on_outlined,
                        ),
                        // 1. Postcode — first field
                        _buildLabel('Postcode', isRequired: true, top: 0),
                        RfqCustomTextFieldWidget(
                          key: _postcodeKey,
                          hint: _getPostcodeHint(_selectedCountry),
                          controller: _postcodeController,
                          keyboardType: TextInputType.text,
                          textCapitalization: TextCapitalization.characters,
                          textInputAction: TextInputAction.next,
                          hasError: _fieldErrors['postcode'] == true,
                          errorText: _postcodeErrorMessage,
                          suffix: _isLookingUpPostcode
                              ? const Padding(
                                  padding: EdgeInsets.all(16.0),
                                  child: SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        AppColors.primary,
                                      ),
                                    ),
                                  ),
                                )
                              : (_isAutoFilledSuccess
                                    ? const Icon(
                                        Icons.check_circle_rounded,
                                        color: Color(0xFF10B981),
                                        size: 20,
                                      )
                                    : null),
                          onEditingComplete: () {
                            _triggerPostcodeLookup(force: true);
                          },
                        ),
                        if (_postcodeStatusMessage != null &&
                            (_postcodeErrorMessage == null ||
                                _postcodeErrorMessage!.isEmpty))
                          Padding(
                            padding: const EdgeInsets.only(
                              top: 6.0,
                              bottom: 4.0,
                              left: 4.0,
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.check_circle_outline,
                                  size: 14,
                                  color: Color(0xFF10B981),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _postcodeStatusMessage!,
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    color: const Color(0xFF10B981),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),

                        // 2. Street Address
                        _buildLabel('Street Address', isRequired: true),
                        RfqCustomTextFieldWidget(
                          key: _streetKey,
                          hint: "Enter street address",
                          controller: _streetController,
                          hasError: _fieldErrors['street'] == true,
                        ),

                        // 3. City
                        _buildLabel('City', isRequired: true),
                        RfqCustomTextFieldWidget(
                          key: _cityKey,
                          hint: "Enter city",
                          controller: _cityController,
                          hasError: _fieldErrors['city'] == true,
                        ),

                        // 4. Building / Block
                        _buildLabel('Building / Block', isRequired: false),
                        RfqCustomTextFieldWidget(
                          key: _buildingKey,
                          hint: "e.g. Unit 4, Orion Park",
                          controller: _buildingController,
                        ),

                        // 5. State / Region
                        _buildLabel('State / Region', isRequired: true),
                        RfqCustomTextFieldWidget(
                          key: _stateKey,
                          hint: "Enter state / region",
                          controller: _stateController,
                          hasError: _fieldErrors['state'] == true,
                        ),

                        // 6. Country
                        _buildLabel('Country', isRequired: true),
                        RfqCountryDropdownWidget(
                          selectedCountry: _selectedCountry,
                          onCountrySelected: (country) {
                            _onCountryChanged(country);
                          },
                        ),
                      ],
                    ),
                  ),

                  // 4. Site Contact
                  RfqSectionCardWidget(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.draft.isDomestic
                              ? 'Contact Details'
                              : 'Site Contact',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF1F2937),
                          ),
                        ),
                        const SizedBox(height: 8),
                        _buildLabel('Contact Person', isRequired: true),
                        RfqCustomTextFieldWidget(
                          key: _contactPersonKey,
                          hint: "Full name",
                          controller: _contactPersonController,
                          hasError: _fieldErrors['contactPerson'] == true,
                        ),
                        if (!widget.draft.isDomestic) ...[
                          _buildLabel('Job Title'),
                          RfqCustomTextFieldWidget(
                            hint: "e.g. Site Manager",
                            controller: _jobTitleController,
                          ),
                        ],
                        _buildLabel('Phone Number', isRequired: true),
                        InternationalPhoneFieldWidget(
                          key: _phoneKey,
                          controller: _phoneController,
                          selectedCountry: _selectedCountry,
                          hasError: _fieldErrors['phone'] == true,
                          errorText: _phoneErrorMessage,
                          onCountryChanged: (countryInfo) {
                            _onCountryChanged(countryInfo.name);
                          },
                          onChanged: (val) {
                            if (_fieldErrors['phone'] == true) {
                              final countryInfo =
                                  PhoneNumberUtils.getCountryInfo(
                                    _selectedCountry,
                                  );
                              final err = PhoneNumberUtils.validatePhoneNumber(
                                val,
                                dialCode: countryInfo.dialCode,
                                countryCode: countryInfo.countryCode,
                                countryName: countryInfo.name,
                                isRequired: true,
                              );
                              if (err == null) {
                                setState(() {
                                  _fieldErrors['phone'] = false;
                                  _phoneErrorMessage = null;
                                });
                              }
                            }
                          },
                        ),
                        _buildLabel('Email Address'),
                        RfqCustomTextFieldWidget(
                          hint: widget.draft.isDomestic
                              ? "contact@example.com"
                              : "contact@company.com",
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                        ),
                      ],
                    ),
                  ),

                  // 5. Site Access Instructions
                  RfqSectionCardWidget(
                    key: _instructionsKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        RfqSectionHeaderWidget(
                          title: widget.draft.isDomestic
                              ? 'Access Instructions'
                              : 'Site Access Instructions',
                          icon: Icons.key_outlined,
                        ),
                        RichText(
                          text: TextSpan(
                            text: 'Instructions for contractors ',
                            style: const TextStyle(
                              color: Color(0xFF3E4947),
                              fontSize: 14,
                            ),
                            children: [
                              TextSpan(
                                text: '*',
                                style: GoogleFonts.poppins(color: Colors.red),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        RfqCustomTextFieldWidget(
                          hint: widget.draft.isDomestic
                              ? 'e.g. Ring doorbell, gate code, parking instructions, call upon arrival etc.'
                              : 'e.g. Security gate, visitor pass, parking instructions, loading dock information, access timings etc.',
                          controller: _instructionsController,
                          height: 120,
                          maxLines: 4,
                          hasError: _fieldErrors['instructions'] == true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Continue Button placed naturally AFTER all content
                  Consumer<ProjectRequestProvider>(
                    builder: (context, provider, child) {
                      return RfqContinueButtonWidget(
                        isLoading: provider.isLoading,
                        onPressed: () async {
                          if (provider.isLoading) return;

                          if (!_validateForm()) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Please fill all required fields and select a location on the map.',
                                ),
                                backgroundColor: Colors.red,
                              ),
                            );
                            return;
                          }

                          final siteName = _siteNameController.text.trim();
                          final building = _buildingController.text.trim();
                          final street = _streetController.text.trim();
                          final address = [
                            building,
                            street,
                          ].where((e) => e.isNotEmpty).join(', ');
                          final city = _cityController.text.trim();
                          final state = _stateController.text.trim();
                          final postcode = _postcodeController.text.trim();
                          final contactPerson = _contactPersonController.text
                              .trim();
                          final instructions = _instructionsController.text
                              .trim();

                          final countryInfo = PhoneNumberUtils.getCountryInfo(
                            _selectedCountry,
                          );
                          final normalizedPhone =
                              PhoneNumberUtils.normalizeForApi(
                                _phoneController.text,
                                dialCode: countryInfo.dialCode,
                              );

                          if (widget.draft.projectRequestId == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Error: Missing Project Request ID.',
                                ),
                              ),
                            );
                            return;
                          }

                          final request = ServiceLocationRequestModel(
                            siteName: siteName,
                            address: address,
                            country: _selectedCountry,
                            state: state,
                            city: city,
                            pincode: postcode,
                            latitude: _latitude!,
                            longitude: _longitude!,
                            contactName: contactPerson,
                            contactNumber: normalizedPhone,
                            siteAccessInstructions: instructions,
                          );

                          if (widget.draft.projectRequestId == null ||
                              widget.draft.projectRequestId!.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Invalid project request. Please restart the request flow.',
                                ),
                                backgroundColor: Colors.red,
                              ),
                            );
                            return;
                          }

                          final success = await provider.updateServiceLocation(
                            widget.draft.projectRequestId!,
                            request,
                          );

                          if (!context.mounted) return;

                          if (success) {
                            widget.draft.siteName = siteName;
                            widget.draft.building = building;
                            widget.draft.street = street;
                            widget.draft.city = city;
                            widget.draft.state = state;
                            widget.draft.postcode = postcode;
                            widget.draft.country = _selectedCountry;
                            widget.draft.latitude = _latitude;
                            widget.draft.longitude = _longitude;
                            widget.draft.contactPerson = contactPerson;
                            widget.draft.jobTitle = widget.draft.isDomestic
                                ? null
                                : _jobTitleController.text;
                            widget.draft.phoneNumber = normalizedPhone;
                            widget.draft.emailAddress = _emailController.text;
                            widget.draft.accessInstructions = instructions;

                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    SchedulePriorityScreen(draft: widget.draft),
                              ),
                            );
                          } else {
                            final error =
                                provider.errorMessage ??
                                'Failed to save service location. Please try again.';
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(error),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
