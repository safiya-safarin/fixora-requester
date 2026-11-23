class PaymentModel {
  final String bookingId;
  final String providerName;
  final String serviceType;
  final String location;
  final double totalProjectAmount;
  final String billingCompany;
  final String billingAddress;
  final String billingVat;

  double get requiredNowPercentage => 60.0;
  double get requiredNowAmount => totalProjectAmount * 0.60;
  double get remainingBalance => totalProjectAmount * 0.40;

  PaymentModel({
    required this.bookingId,
    required this.providerName,
    required this.serviceType,
    required this.location,
    required this.totalProjectAmount,
    required this.billingCompany,
    required this.billingAddress,
    required this.billingVat,
  });
}
