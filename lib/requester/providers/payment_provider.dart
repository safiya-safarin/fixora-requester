import 'package:flutter/material.dart';
import '../models/payment_model.dart';
import '../repositories/payment_repository.dart';

class PaymentProvider extends ChangeNotifier {
  final PaymentRepository _repository;

  PaymentProvider(this._repository);

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isProcessing = false;
  bool get isProcessing => _isProcessing;

  PaymentModel? _paymentDetails;
  PaymentModel? get paymentDetails => _paymentDetails;

  String? _error;
  String? get error => _error;

  Future<void> fetchPaymentDetails(String proposalId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _paymentDetails = await _repository.getPaymentDetails(proposalId);
    } catch (e) {
      _error = 'Failed to load payment details';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> processPayment() async {
    _isProcessing = true;
    _error = null;
    notifyListeners();

    try {
      // Simulate real-world transaction process over 3 seconds
      final success = await _repository.processPayment('dummy_method');
      return success;
    } catch (e) {
      _error = 'Payment failed. Please try again.';
      return false;
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
  }
}
