import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../../shared/api/api_client.dart';
import '../../constants/domestic_api_list.dart';
import '../../models/domestic/property_model.dart';
import '../../../shared/utils/shared_preferences_helper.dart';

class DomesticPropertyProvider extends ChangeNotifier {
  final ApiClient _apiClient;

  List<PropertyModel> _properties = [];
  bool _isLoading = false;
  String? _errorMessage;
  bool _isTestOverride = false;

  List<PropertyModel> get properties => _properties;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  @visibleForTesting
  void setPropertiesForTesting(List<PropertyModel> testProperties) {
    _isTestOverride = true;
    _properties = testProperties;
    _isLoading = false;
    _errorMessage = null;
    notifyListeners();
  }

  void clear() {
    _isTestOverride = false;
    _properties = [];
    _isLoading = false;
    _errorMessage = null;
    notifyListeners();
  }

  PropertyModel? get defaultProperty {
    try {
      return _properties.firstWhere((p) => p.isDefault);
    } catch (_) {
      return _properties.isNotEmpty ? _properties.first : null;
    }
  }

  DomesticPropertyProvider([ApiClient? apiClient])
    : _apiClient = apiClient ?? ApiClient() {
    loadProperties();
  }

  Future<void> loadProperties({int page = 1, int limit = 20}) async {
    if (_isTestOverride) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // 1. Attempt API fetch
      try {
        final response = await _apiClient.get(
          DomesticApiList.properties,
          queryParameters: {'page': page, 'limit': limit},
        );

        if (response != null) {
          final List<dynamic> rawList;
          if (response is List) {
            rawList = response;
          } else if (response is Map<String, dynamic>) {
            if (response['data'] is List) {
              rawList = response['data'] as List;
            } else if (response['properties'] is List) {
              rawList = response['properties'] as List;
            } else {
              rawList = [];
            }
          } else {
            rawList = [];
          }

          if (rawList.isNotEmpty) {
            _properties = rawList
                .map(
                  (item) =>
                      PropertyModel.fromJson(item as Map<String, dynamic>),
                )
                .toList();
            await _persist();
            _isLoading = false;
            notifyListeners();
            return;
          } else if (response is Map<String, dynamic> &&
              response['success'] == true) {
            // Explicit empty list from server
            _properties = [];
            await _persist();
            _isLoading = false;
            notifyListeners();
            return;
          }
        }
      } catch (apiError) {
        debugPrint('[DomesticPropertyProvider] API fetch failed: $apiError');
        // Fall back to offline storage
      }

      if (_isTestOverride) return;

      // 2. Fall back to cached local properties
      final savedJson = await SharedPreferencesHelper.getPropertiesJson();
      if (savedJson != null && savedJson.isNotEmpty) {
        final decoded = jsonDecode(savedJson) as List<dynamic>;
        _properties = decoded
            .map((item) => PropertyModel.fromJson(item as Map<String, dynamic>))
            .toList();
      } else {
        // Enforce strict data isolation: Never use mock properties for authenticated users
        final token = await SharedPreferencesHelper.getToken();
        if (token != null && token.isNotEmpty) {
          _properties = [];
        } else {
          _properties = [
            PropertyModel(
              id: 'prop-1',
              name: 'Main Home',
              type: 'House',
              addressLine: '123 Maple St',
              city: 'London',
              postcode: 'SW1A 1AA',
              country: 'UK',
              isDefault: true,
              ownershipStatus: 'Primary Residence',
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
              ownershipStatus: 'Investment Property',
            ),
          ];
          await _persist();
        }
      }
    } catch (e) {
      _errorMessage = 'Failed to load properties: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addProperty(PropertyModel property) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final body = {
      'propertyName': property.name,
      'address': property.fullAddress,
      'propertyType': property.type,
      'isDefault': property.isDefault,
    };

    try {
      try {
        await _apiClient.post(DomesticApiList.properties, data: body);
      } catch (e) {
        debugPrint(
          '[DomesticPropertyProvider] API add failed, saving locally: $e',
        );
      }

      if (property.isDefault) {
        _properties = _properties
            .map((p) => p.copyWith(isDefault: false))
            .toList();
      }
      _properties.add(property);
      await _persist();
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateProperty(PropertyModel updatedProperty) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final body = {
      'propertyName': updatedProperty.name,
      'address': updatedProperty.fullAddress,
      'propertyType': updatedProperty.type,
      'isDefault': updatedProperty.isDefault,
    };

    try {
      try {
        await _apiClient.put(
          DomesticApiList.property(updatedProperty.id),
          data: body,
        );
      } catch (e) {
        debugPrint(
          '[DomesticPropertyProvider] API update failed, updating locally: $e',
        );
      }

      final index = _properties.indexWhere((p) => p.id == updatedProperty.id);
      if (index != -1) {
        if (updatedProperty.isDefault) {
          _properties = _properties
              .map((p) => p.copyWith(isDefault: false))
              .toList();
        }
        _properties[index] = updatedProperty;
        await _persist();
      }
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> setDefaultProperty(String propertyId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      try {
        await _apiClient.patch(DomesticApiList.defaultProperty(propertyId));
      } catch (e) {
        debugPrint(
          '[DomesticPropertyProvider] API default failed, updating locally: $e',
        );
      }

      _properties = _properties
          .map((p) => p.copyWith(isDefault: p.id == propertyId))
          .toList();
      await _persist();
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteProperty(String propertyId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      try {
        await _apiClient.delete(DomesticApiList.property(propertyId));
      } catch (e) {
        debugPrint(
          '[DomesticPropertyProvider] API delete failed, deleting locally: $e',
        );
      }

      _properties.removeWhere((p) => p.id == propertyId);
      if (_properties.isNotEmpty && !_properties.any((p) => p.isDefault)) {
        _properties[0] = _properties[0].copyWith(isDefault: true);
      }
      await _persist();
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> _persist() async {
    final listJson = jsonEncode(_properties.map((p) => p.toJson()).toList());
    await SharedPreferencesHelper.savePropertiesJson(listJson);
  }
}
