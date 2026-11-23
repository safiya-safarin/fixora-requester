enum VerificationStatus { notStarted, pending, inProgress, approved, rejected }

class VerificationDocument {
  final String id;
  final String type; // 'business_registration', 'tax_id', 'proof_of_address'
  final String title;
  final String fileName;
  final String? filePath;
  final int? fileSize;
  final bool isUploaded;
  final DateTime? uploadedAt;
  final String? fileUrl;

  const VerificationDocument({
    required this.id,
    required this.type,
    required this.title,
    required this.fileName,
    this.filePath,
    this.fileSize,
    this.isUploaded = false,
    this.uploadedAt,
    this.fileUrl,
  });

  static String defaultTitleForType(String type) {
    switch (type.toLowerCase().replaceAll('_', '')) {
      case 'businessregistration':
        return 'Business Registration';
      case 'taxid':
        return 'Tax ID Document';
      case 'proofofaddress':
        return 'Proof of Address';
      default:
        return 'Document';
    }
  }

  VerificationDocument copyWith({
    String? id,
    String? type,
    String? title,
    String? fileName,
    String? filePath,
    int? fileSize,
    bool? isUploaded,
    DateTime? uploadedAt,
    String? fileUrl,
  }) {
    return VerificationDocument(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      fileName: fileName ?? this.fileName,
      filePath: filePath ?? this.filePath,
      fileSize: fileSize ?? this.fileSize,
      isUploaded: isUploaded ?? this.isUploaded,
      uploadedAt: uploadedAt ?? this.uploadedAt,
      fileUrl: fileUrl ?? this.fileUrl,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type,
      'title': title,
      'fileName': fileName,
      'filePath': filePath,
      'fileSize': fileSize,
      'isUploaded': isUploaded,
      'uploadedAt': uploadedAt?.toIso8601String(),
      if (fileUrl != null) 'fileUrl': fileUrl,
    };
  }

  factory VerificationDocument.fromJson(Map<String, dynamic> json) {
    final rawType = json['type']?.toString() ?? '';
    final name =
        json['fileName']?.toString() ??
        json['name']?.toString() ??
        json['originalName']?.toString() ??
        '';
    final hasUpload = json['isUploaded'] == true || name.isNotEmpty;

    return VerificationDocument(
      id:
          json['id']?.toString() ??
          json['_id']?.toString() ??
          json['documentId']?.toString() ??
          '',
      type: rawType,
      title: json['title']?.toString() ?? defaultTitleForType(rawType),
      fileName: name,
      filePath: json['filePath']?.toString(),
      fileSize: (json['fileSize'] ?? json['size']) as int?,
      isUploaded: hasUpload,
      uploadedAt: json['uploadedAt'] != null
          ? DateTime.tryParse(json['uploadedAt'].toString())
          : null,
      fileUrl:
          json['fileUrl']?.toString() ??
          json['url']?.toString() ??
          json['downloadUrl']?.toString(),
    );
  }
}

class EnterpriseVerificationModel {
  final VerificationStatus status;
  final List<VerificationDocument> documents;
  final String? rejectionReason;
  final DateTime? submittedAt;
  final DateTime? reviewedAt;

  const EnterpriseVerificationModel({
    this.status = VerificationStatus.notStarted,
    this.documents = const [],
    this.rejectionReason,
    this.submittedAt,
    this.reviewedAt,
  });

  bool get allRequiredUploaded =>
      documents.isNotEmpty && documents.every((doc) => doc.isUploaded);

  EnterpriseVerificationModel copyWith({
    VerificationStatus? status,
    List<VerificationDocument>? documents,
    String? rejectionReason,
    DateTime? submittedAt,
    DateTime? reviewedAt,
  }) {
    return EnterpriseVerificationModel(
      status: status ?? this.status,
      documents: documents ?? this.documents,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      submittedAt: submittedAt ?? this.submittedAt,
      reviewedAt: reviewedAt ?? this.reviewedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'status': status.name,
      'documents': documents.map((d) => d.toJson()).toList(),
      'rejectionReason': rejectionReason,
      'submittedAt': submittedAt?.toIso8601String(),
      'reviewedAt': reviewedAt?.toIso8601String(),
    };
  }

  factory EnterpriseVerificationModel.fromJson(Map<String, dynamic> json) {
    final statusRaw =
        json['status']?.toString() ??
        json['verificationStatus']?.toString() ??
        '';
    final statusClean = statusRaw.toLowerCase().replaceAll('_', '');

    VerificationStatus status = VerificationStatus.notStarted;
    if (statusClean == 'pending') {
      status = VerificationStatus.pending;
    } else if (statusClean == 'inprogress') {
      status = VerificationStatus.inProgress;
    } else if (statusClean == 'approved' || statusClean == 'verified') {
      status = VerificationStatus.approved;
    } else if (statusClean == 'rejected') {
      status = VerificationStatus.rejected;
    }

    final rawDocs = json['documents'] as List<dynamic>? ?? [];
    final docsList = rawDocs
        .whereType<Map<String, dynamic>>()
        .map((e) => VerificationDocument.fromJson(e))
        .toList();

    return EnterpriseVerificationModel(
      status: status,
      documents: docsList,
      rejectionReason: json['rejectionReason']?.toString(),
      submittedAt: json['submittedAt'] != null
          ? DateTime.tryParse(json['submittedAt'].toString())
          : null,
      reviewedAt: json['reviewedAt'] != null
          ? DateTime.tryParse(json['reviewedAt'].toString())
          : null,
    );
  }
}
