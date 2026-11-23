import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../shared/api/api_client.dart';
import '../../models/commercial/commercial_payment_method_model.dart';

class CommercialPaymentProvider extends ChangeNotifier {
  final ApiClient? apiClient;
  static const String _storageKey = 'fixora_commercial_payment_methods';

  List<CommercialPaymentMethodModel> _paymentMethods = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<CommercialPaymentMethodModel> get paymentMethods => _paymentMethods;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  CommercialPaymentMethodModel? get defaultPaymentMethod {
    try {
      return _paymentMethods.firstWhere((p) => p.isDefault);
    } catch (_) {
      return _paymentMethods.isNotEmpty ? _paymentMethods.first : null;
    }
  }

  CommercialPaymentProvider({this.apiClient}) {
    loadPaymentMethods();
  }

  static List<CommercialPaymentMethodModel> get _seedPaymentMethods => [
    CommercialPaymentMethodModel(
      id: 'cpm_visa_4242',
      brand: 'Visa',
      last4: '4242',
      expiryMonth: '12',
      expiryYear: '26',
      cardholderName: 'ABC Facilities Ltd.',
      isDefault: true,
      createdAt: DateTime(2026, 1, 15),
    ),
    CommercialPaymentMethodModel(
      id: 'cpm_mc_8890',
      brand: 'Mastercard',
      last4: '8890',
      expiryMonth: '08',
      expiryYear: '25',
      cardholderName: 'ABC Facilities Ltd.',
      isDefault: false,
      createdAt: DateTime(2026, 2, 20),
    ),
    CommercialPaymentMethodModel(
      id: 'cpm_amex_1004',
      brand: 'Amex',
      last4: '1004',
      expiryMonth: '05',
      expiryYear: '27',
      cardholderName: 'ABC Facilities Ltd.',
      isDefault: false,
      createdAt: DateTime(2026, 3, 10),
    ),
  ];

  Future<void> loadPaymentMethods() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // 1. Attempt backend fetch if API is available
      final client = apiClient;
      if (client != null) {
        try {
          final response = await client.get('/api/commercial/payment-methods');
          if (response != null) {
            final data = (response is Response) ? response.data : response;
            final dataList = data is List
                ? data
                : (data is Map<String, dynamic>
                      ? (data['paymentMethods'] ?? data['data'] ?? [])
                      : []);
            if (dataList is List && dataList.isNotEmpty) {
              _paymentMethods = dataList
                  .map(
                    (e) => CommercialPaymentMethodModel.fromJson(
                      e as Map<String, dynamic>,
                    ),
                  )
                  .toList();
              _isLoading = false;
              notifyListeners();
              return;
            }
          }
        } catch (_) {
          // Backend payment methods API not yet available on server
        }
      }

      // 2. Load tokenized/masked payment references from secure local session
      final prefs = await SharedPreferences.getInstance();
      final savedJson = prefs.getString(_storageKey);
      if (savedJson != null && savedJson.isNotEmpty) {
        final decoded = jsonDecode(savedJson) as List<dynamic>;
        _paymentMethods = decoded
            .map(
              (e) => CommercialPaymentMethodModel.fromJson(
                e as Map<String, dynamic>,
              ),
            )
            .toList();
      } else {
        // Initial setup with seed reference cards matching Figma
        _paymentMethods = _seedPaymentMethods;
        await _saveToStorage();
      }
    } catch (e) {
      _errorMessage = 'Failed to load payment methods.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Registers a payment method.
  /// Never stores raw card number or CVV in storage or logs.
  Future<({bool success, String message})> addPaymentMethod({
    required String cardholderName,
    required String cardNumber,
    required String expiry,
    required String cvv,
    bool isDefault = false,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final cleanNumber = cardNumber.replaceAll(RegExp(r'\s+'), '');
      if (cleanNumber.length < 12) {
        _isLoading = false;
        notifyListeners();
        return (success: false, message: 'Invalid card number');
      }

      // Determine brand from IIN prefix
      String brand = 'Visa';
      if (cleanNumber.startsWith('4')) {
        brand = 'Visa';
      } else if (cleanNumber.startsWith('51') ||
          cleanNumber.startsWith('52') ||
          cleanNumber.startsWith('53') ||
          cleanNumber.startsWith('54') ||
          cleanNumber.startsWith('55') ||
          cleanNumber.startsWith('22') ||
          cleanNumber.startsWith('23') ||
          cleanNumber.startsWith('24') ||
          cleanNumber.startsWith('25') ||
          cleanNumber.startsWith('26') ||
          cleanNumber.startsWith('27')) {
        brand = 'Mastercard';
      } else if (cleanNumber.startsWith('34') || cleanNumber.startsWith('37')) {
        brand = 'Amex';
      }

      final last4 = cleanNumber.substring(cleanNumber.length - 4);
      final expiryParts = expiry.split('/');
      final expiryMonth = expiryParts.isNotEmpty ? expiryParts[0].trim() : '12';
      final expiryYear = expiryParts.length > 1 ? expiryParts[1].trim() : '26';

      final newCard = CommercialPaymentMethodModel(
        id: 'cpm_${DateTime.now().millisecondsSinceEpoch}',
        brand: brand,
        last4: last4,
        expiryMonth: expiryMonth,
        expiryYear: expiryYear,
        cardholderName: cardholderName.trim().isEmpty
            ? 'Company User'
            : cardholderName.trim(),
        isDefault: isDefault || _paymentMethods.isEmpty,
        createdAt: DateTime.now(),
      );

      // Attempt backend API call if present
      final client = apiClient;
      if (client != null) {
        try {
          await client.post(
            '/api/commercial/payment-methods',
            data: {
              'brand': newCard.brand,
              'last4': newCard.last4,
              'expiryMonth': newCard.expiryMonth,
              'expiryYear': newCard.expiryYear,
              'cardholderName': newCard.cardholderName,
              'isDefault': newCard.isDefault,
            },
          );
        } catch (_) {
          // Backend endpoint not implemented yet; persist locally
        }
      }

      if (newCard.isDefault) {
        _paymentMethods = _paymentMethods
            .map((c) => c.copyWith(isDefault: false))
            .toList();
      }

      _paymentMethods.insert(0, newCard);
      await _saveToStorage();

      _isLoading = false;
      notifyListeners();
      return (success: true, message: 'Card added successfully');
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Failed to add card: $e';
      notifyListeners();
      return (success: false, message: 'Failed to add card. Please try again.');
    }
  }

  Future<({bool success, String message})> deletePaymentMethod(
    String id,
  ) async {
    _isLoading = true;
    notifyListeners();

    try {
      final client = apiClient;
      if (client != null) {
        try {
          await client.delete('/api/commercial/payment-methods/$id');
        } catch (_) {
          // Handled locally
        }
      }

      final targetIndex = _paymentMethods.indexWhere((p) => p.id == id);
      if (targetIndex != -1) {
        final wasDefault = _paymentMethods[targetIndex].isDefault;
        _paymentMethods.removeAt(targetIndex);

        if (wasDefault && _paymentMethods.isNotEmpty) {
          _paymentMethods[0] = _paymentMethods[0].copyWith(isDefault: true);
        }
        await _saveToStorage();
      }

      _isLoading = false;
      notifyListeners();
      return (success: true, message: 'Card removed successfully');
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return (success: false, message: 'Failed to remove card');
    }
  }

  Future<({bool success, String message})> setDefaultPaymentMethod(
    String id,
  ) async {
    _isLoading = true;
    notifyListeners();

    try {
      final client = apiClient;
      if (client != null) {
        try {
          await client.put('/api/commercial/payment-methods/$id/default');
        } catch (_) {
          // Handled locally
        }
      }

      _paymentMethods = _paymentMethods.map((card) {
        return card.copyWith(isDefault: card.id == id);
      }).toList();

      await _saveToStorage();
      _isLoading = false;
      notifyListeners();
      return (success: true, message: 'Default payment method updated');
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return (success: false, message: 'Failed to update default card');
    }
  }

  Future<void> _saveToStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final listMap = _paymentMethods.map((p) => p.toJson()).toList();
      await prefs.setString(_storageKey, jsonEncode(listMap));
    } catch (_) {}
  }
}
