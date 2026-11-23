import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/domestic/domestic_payment_method_model.dart';
import '../../../shared/api/api_client.dart';

class DomesticPaymentProvider extends ChangeNotifier {
  final ApiClient? apiClient;
  static const String _storageKey = 'fixora_domestic_payment_methods';

  List<DomesticPaymentMethodModel> _paymentMethods = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<DomesticPaymentMethodModel> get paymentMethods => _paymentMethods;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  DomesticPaymentMethodModel? get defaultPaymentMethod {
    try {
      return _paymentMethods.firstWhere((p) => p.isDefault);
    } catch (_) {
      return _paymentMethods.isNotEmpty ? _paymentMethods.first : null;
    }
  }

  DomesticPaymentProvider({this.apiClient}) {
    loadPaymentMethods();
  }

  Future<void> loadPaymentMethods() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // 1. Attempt backend fetch if API is available
      final client = apiClient;
      if (client != null) {
        try {
          final response = await client.get('/api/payment-methods');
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
                    (e) => DomesticPaymentMethodModel.fromJson(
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
              (e) => DomesticPaymentMethodModel.fromJson(
                e as Map<String, dynamic>,
              ),
            )
            .toList();
      } else {
        // Default clean state - no hardcoded mock cards
        _paymentMethods = [];
      }
    } catch (e) {
      _errorMessage = 'Failed to load payment methods.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Attempts to register a payment method.
  /// If the backend payment gateway tokenization endpoint is not present,
  /// returns a result explaining the missing integration.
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
      final sanitizedNumber = cardNumber.replaceAll(RegExp(r'\s+'), '');
      final lastFour = sanitizedNumber.length >= 4
          ? sanitizedNumber.substring(sanitizedNumber.length - 4)
          : '0000';

      // Detect card brand
      String brand = 'Visa';
      if (sanitizedNumber.startsWith('5') || sanitizedNumber.startsWith('2')) {
        brand = 'Mastercard';
      } else if (sanitizedNumber.startsWith('34') ||
          sanitizedNumber.startsWith('37')) {
        brand = 'Amex';
      }

      // Backend payment tokenization check
      bool backendSaved = false;
      final client = apiClient;
      if (client != null) {
        try {
          final res = await client.post(
            '/api/payment-methods',
            data: {
              'cardholderName': cardholderName,
              'lastFour': lastFour,
              'expiry': expiry,
              'cardBrand': brand,
              'isDefault': isDefault,
            },
          );
          if (res.statusCode == 200 || res.statusCode == 201) {
            backendSaved = true;
          }
        } catch (_) {
          // Endpoint not supported yet
          backendSaved = false;
        }
      }

      if (!backendSaved) {
        _isLoading = false;
        notifyListeners();
        return (
          success: false,
          message:
              'Payment gateway tokenization is not currently configured on the backend server. Raw card details cannot be stored.',
        );
      }

      // Store only tokenized / masked reference (NEVER raw card number or CVV)
      final newMethod = DomesticPaymentMethodModel(
        id: 'pm_${DateTime.now().millisecondsSinceEpoch}',
        type: 'card',
        cardBrand: brand,
        lastFour: lastFour,
        expiry: expiry,
        cardholderName: cardholderName,
        isDefault: isDefault || _paymentMethods.isEmpty,
      );

      if (newMethod.isDefault) {
        _paymentMethods = _paymentMethods
            .map((m) => m.copyWith(isDefault: false))
            .toList();
      }

      _paymentMethods.add(newMethod);
      await _persistPaymentMethods();

      _isLoading = false;
      notifyListeners();
      return (success: true, message: 'Payment method saved securely.');
    } catch (e) {
      _isLoading = false;
      _errorMessage =
          'An unexpected error occurred while saving payment method.';
      notifyListeners();
      return (success: false, message: _errorMessage!);
    }
  }

  Future<bool> setDefaultPaymentMethod(String id) async {
    _paymentMethods = _paymentMethods.map((m) {
      return m.copyWith(isDefault: m.id == id);
    }).toList();
    notifyListeners();
    await _persistPaymentMethods();
    return true;
  }

  Future<bool> removePaymentMethod(String id) async {
    _paymentMethods.removeWhere((m) => m.id == id);
    if (_paymentMethods.isNotEmpty &&
        !_paymentMethods.any((m) => m.isDefault)) {
      _paymentMethods[0] = _paymentMethods[0].copyWith(isDefault: true);
    }
    notifyListeners();
    await _persistPaymentMethods();
    return true;
  }

  Future<void> _persistPaymentMethods() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_paymentMethods.map((e) => e.toJson()).toList());
    await prefs.setString(_storageKey, encoded);
  }
}
