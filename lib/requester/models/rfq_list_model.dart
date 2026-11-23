enum RfqStatus { open, quotesReceived, awarded, waiting, completed }

class RfqListModel {
  final String rfqId;
  final String? rfqNumber;
  final String? requestNumber;
  final String? companyName;
  final String? companyEmail;
  final String? service;
  final String? projectTitle;
  final double? amount;
  final String? currency;
  final String? estimatedDuration;
  final String? status;
  final DateTime? sentAt;

  // Keep isHighPriority just in case the UI needs it later, default to false
  final bool isHighPriority;
  final bool isQuickFix;

  RfqListModel({
    required this.rfqId,
    this.rfqNumber,
    this.requestNumber,
    this.companyName,
    this.companyEmail,
    this.service,
    this.projectTitle,
    this.amount,
    this.currency,
    this.estimatedDuration,
    this.status,
    this.sentAt,
    this.isHighPriority = false,
    this.isQuickFix = false,
  });

  factory RfqListModel.fromJson(Map<String, dynamic> json) {
    final rawId =
        json['rfqId'] ??
        json['_id'] ??
        json['id'] ??
        json['projectRequestId'] ??
        '';
    final rawRfqNumber =
        json['rfqNumber']?.toString() ?? json['requestNumber']?.toString();
    final rawRequestNumber =
        json['requestNumber']?.toString() ?? json['rfqNumber']?.toString();
    final rawService =
        json['service']?.toString() ??
        json['categoryName']?.toString() ??
        (json['isQuickFix'] == true ? 'Quick Fix & Minor Maintenance' : null);
    final rawTitle =
        json['projectTitle']?.toString() ?? json['title']?.toString();
    final rawAmount = json['amount'] != null
        ? (json['amount'] as num).toDouble()
        : (json['quickFixSubtotal'] != null
              ? (json['quickFixSubtotal'] as num).toDouble()
              : null);
    final rawCurrency =
        json['currency']?.toString() ??
        json['quickFixCurrency']?.toString() ??
        'GBP';
    final rawSentAt = json['sentAt'] != null
        ? DateTime.tryParse(json['sentAt'].toString())
        : (json['submittedAt'] != null
              ? DateTime.tryParse(json['submittedAt'].toString())
              : (json['createdAt'] != null
                    ? DateTime.tryParse(json['createdAt'].toString())
                    : null));
    final rawPriority =
        json['priority']?.toString().toLowerCase() == 'high' ||
        json['isHighPriority'] == true;
    final isQuickFix = json['isQuickFix'] == true;

    return RfqListModel(
      rfqId: rawId.toString(),
      rfqNumber: rawRfqNumber,
      requestNumber: rawRequestNumber,
      companyName: json['companyName']?.toString(),
      companyEmail: json['companyEmail']?.toString(),
      service: rawService,
      projectTitle: rawTitle,
      amount: rawAmount,
      currency: rawCurrency,
      estimatedDuration: json['estimatedDuration']?.toString(),
      status: json['status']?.toString(),
      sentAt: rawSentAt,
      isHighPriority: rawPriority,
      isQuickFix: isQuickFix,
    );
  }
}
