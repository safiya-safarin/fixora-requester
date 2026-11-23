class BreakdownItem {
  final String title;
  final double amount;

  BreakdownItem({required this.title, required this.amount});
}

class ProposalDetailModel {
  final String id;
  final String? rfqId;
  final String? status;
  final String providerName;
  final String providerLogoUrl;
  final bool isVerified;
  final double rating;
  final int reviewsCount;
  final int experienceYears;
  final bool isInsured;
  final String responseTime;
  final String serviceType;
  final String location;
  final String startDate;
  final String duration;
  final String terms;
  final int completedProjects;
  final List<String> scopeOfWork;
  final List<String> includedServices;
  final double labourCost;
  final double materialsCost;
  final double serviceCharge;
  final double totalAmount;
  final String? achievementBadge;

  ProposalDetailModel({
    required this.id,
    this.rfqId,
    this.status,
    required this.providerName,
    required this.providerLogoUrl,
    required this.isVerified,
    required this.rating,
    required this.reviewsCount,
    required this.experienceYears,
    required this.isInsured,
    required this.responseTime,
    required this.serviceType,
    required this.location,
    required this.startDate,
    required this.duration,
    required this.terms,
    required this.completedProjects,
    required this.scopeOfWork,
    required this.includedServices,
    required this.labourCost,
    required this.materialsCost,
    required this.serviceCharge,
    required this.totalAmount,
    this.achievementBadge,
  });
}
