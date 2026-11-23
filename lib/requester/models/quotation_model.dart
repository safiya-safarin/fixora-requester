class QuotationModel {
  final String id;
  final String providerName;
  final String providerLogoUrl;
  final double rating;
  final int reviewsCount;
  final int experienceYears;
  final bool isInsuranceVerified;
  final String responseTime;
  final String estimatedStart;
  final String warranty;
  final double totalPrice;
  final bool isAiRecommended;
  final bool isOnline;

  QuotationModel({
    required this.id,
    required this.providerName,
    required this.providerLogoUrl,
    required this.rating,
    required this.reviewsCount,
    required this.experienceYears,
    required this.isInsuranceVerified,
    required this.responseTime,
    required this.estimatedStart,
    required this.warranty,
    required this.totalPrice,
    required this.isAiRecommended,
    required this.isOnline,
  });
}
