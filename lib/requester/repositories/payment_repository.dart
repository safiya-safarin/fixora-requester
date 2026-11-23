import '../models/payment_model.dart';
import '../services/payment_service.dart';

class PaymentRepository {
  final PaymentService _service;

  PaymentRepository(this._service);

  Future<PaymentModel> getPaymentDetails(String proposalId) {
    return _service.getPaymentDetails(proposalId);
  }

  Future<bool> processPayment(String paymentMethodId) {
    return _service.processPayment(paymentMethodId);
  }
}
