import '../models/payment_model.dart';

class PaymentService {
  Future<PaymentModel> getPaymentDetails(String proposalId) async {
    // Simulate API delay
    await Future.delayed(const Duration(seconds: 1));

    // Return mock data that matches Figma
    return PaymentModel(
      bookingId: 'FX-2026-004521',
      providerName: 'ABC Facility Services Ltd.',
      serviceType: 'Office Deep Cleaning',
      location: 'London',
      totalProjectAmount: 1750.00,
      billingCompany: 'Tesco Facilities Ltd.',
      billingAddress: '123 Enterprise Way, London, UK',
      billingVat: 'GB123456789',
    );
  }

  Future<bool> processPayment(String paymentMethodId) async {
    // Simulate processing delay
    await Future.delayed(const Duration(seconds: 3));
    return true;
  }
}
