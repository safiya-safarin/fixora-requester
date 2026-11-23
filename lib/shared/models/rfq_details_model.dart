class AttachmentModel {
  final String? fileName;
  final String? fileType;
  final double? fileSize;
  final String? url;

  AttachmentModel({this.fileName, this.fileType, this.fileSize, this.url});

  factory AttachmentModel.fromJson(Map<String, dynamic> json) {
    return AttachmentModel(
      fileName: json['fileName']?.toString() ?? json['name']?.toString(),
      fileType: json['fileType']?.toString() ?? json['type']?.toString(),
      fileSize: json['fileSize'] != null
          ? (json['fileSize'] as num).toDouble()
          : (json['size'] != null ? (json['size'] as num).toDouble() : null),
      url: json['url']?.toString() ?? json['path']?.toString(),
    );
  }
}

class ProviderResponseModel {
  final String? providerName;
  final String? providerLogo;
  final String? status;

  ProviderResponseModel({this.providerName, this.providerLogo, this.status});

  factory ProviderResponseModel.fromJson(Map<String, dynamic> json) {
    return ProviderResponseModel(
      providerName:
          json['providerName']?.toString() ?? json['name']?.toString(),
      providerLogo:
          json['providerLogo']?.toString() ?? json['logo']?.toString(),
      status: json['status']?.toString(),
    );
  }
}

class RfqDetailsModel {
  final String rfqId;
  final String? rfqNumber;
  final String? requestNumber;
  final String? companyName;
  final String? companyEmail;
  final String? categoryName;
  final String? projectTitle;
  final String? description;
  final double? amount;
  final String? currency;
  final String? estimatedDuration;
  final double? hourlyRate;
  final double? labourCost;
  final double? materialCost;
  final double? serviceCharge;
  final double? tax;
  final double? discount;
  final String? remarks;
  final String? status;
  final DateTime? sentAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  final String? location;
  final String? frequency;
  final DateTime? dateAndTime;
  final String? budgetRange;

  final List<String>? requirements;
  final List<AttachmentModel>? attachments;
  final List<ProviderResponseModel>? providerResponses;

  // You can type these properly if they have known structures
  final Map<String, dynamic>? rfqDetails;
  final Map<String, dynamic>? companyDetails;
  final Map<String, dynamic>? projectDetails;
  final Map<String, dynamic>? quotationDetails;
  final Map<String, dynamic>? timeline;

  RfqDetailsModel({
    required this.rfqId,
    this.rfqNumber,
    this.requestNumber,
    this.companyName,
    this.companyEmail,
    this.categoryName,
    this.projectTitle,
    this.description,
    this.amount,
    this.currency,
    this.estimatedDuration,
    this.hourlyRate,
    this.labourCost,
    this.materialCost,
    this.serviceCharge,
    this.tax,
    this.discount,
    this.remarks,
    this.status,
    this.sentAt,
    this.createdAt,
    this.updatedAt,
    this.location,
    this.frequency,
    this.dateAndTime,
    this.budgetRange,
    this.requirements,
    this.attachments,
    this.providerResponses,
    this.rfqDetails,
    this.companyDetails,
    this.projectDetails,
    this.quotationDetails,
    this.timeline,
  });

  factory RfqDetailsModel.fromJson(Map<String, dynamic> json) {
    List<String>? parsedRequirements;
    if (json['requirements'] is List) {
      parsedRequirements = (json['requirements'] as List)
          .map((e) => e.toString())
          .toList();
    } else if (json['projectDetails'] is Map &&
        json['projectDetails']['requirements'] is List) {
      parsedRequirements = (json['projectDetails']['requirements'] as List)
          .map((e) => e.toString())
          .toList();
    }

    List<AttachmentModel>? parsedAttachments;
    if (json['attachments'] is List) {
      parsedAttachments = (json['attachments'] as List)
          .map((e) => AttachmentModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    List<ProviderResponseModel>? parsedResponses;
    if (json['providerResponses'] is List) {
      parsedResponses = (json['providerResponses'] as List)
          .map((e) => ProviderResponseModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }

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
    final rawCategory =
        json['categoryName']?.toString() ??
        json['service']?.toString() ??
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

    return RfqDetailsModel(
      rfqId: rawId.toString(),
      rfqNumber: rawRfqNumber,
      requestNumber: rawRequestNumber,
      companyName: json['companyName']?.toString(),
      companyEmail: json['companyEmail']?.toString(),
      categoryName: rawCategory,
      projectTitle: rawTitle,
      description: json['description']?.toString(),
      amount: rawAmount,
      currency: rawCurrency,
      estimatedDuration: json['estimatedDuration']?.toString(),
      hourlyRate: json['hourlyRate'] != null
          ? (json['hourlyRate'] as num).toDouble()
          : null,
      labourCost: json['labourCost'] != null
          ? (json['labourCost'] as num).toDouble()
          : null,
      materialCost: json['materialCost'] != null
          ? (json['materialCost'] as num).toDouble()
          : null,
      serviceCharge: json['serviceCharge'] != null
          ? (json['serviceCharge'] as num).toDouble()
          : null,
      tax: json['tax'] != null ? (json['tax'] as num).toDouble() : null,
      discount: json['discount'] != null
          ? (json['discount'] as num).toDouble()
          : null,
      remarks: json['remarks']?.toString(),
      status: json['status']?.toString(),
      sentAt: rawSentAt,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())
          : null,

      location:
          json['location']?.toString() ??
          (json['projectDetails'] is Map
              ? json['projectDetails']['location']?.toString()
              : null),
      frequency:
          json['frequency']?.toString() ??
          (json['projectDetails'] is Map
              ? json['projectDetails']['frequency']?.toString()
              : null),
      dateAndTime: json['dateAndTime'] != null
          ? DateTime.tryParse(json['dateAndTime'].toString())
          : null,
      budgetRange: json['budgetRange']?.toString(),

      requirements: parsedRequirements,
      attachments: parsedAttachments,
      providerResponses: parsedResponses,

      rfqDetails: json['rfqDetails'] as Map<String, dynamic>?,
      companyDetails: json['companyDetails'] as Map<String, dynamic>?,
      projectDetails: json['projectDetails'] as Map<String, dynamic>?,
      quotationDetails: json['quotationDetails'] as Map<String, dynamic>?,
      timeline: json['timeline'] as Map<String, dynamic>?,
    );
  }
}
