enum CommercialInvoiceStatus {
  paid,
  pending,
  overdue;

  String get label {
    switch (this) {
      case CommercialInvoiceStatus.paid:
        return 'Paid';
      case CommercialInvoiceStatus.pending:
        return 'Pending';
      case CommercialInvoiceStatus.overdue:
        return 'Overdue';
    }
  }

  static CommercialInvoiceStatus fromString(String? status) {
    if (status == null) return CommercialInvoiceStatus.pending;
    switch (status.toLowerCase().trim()) {
      case 'paid':
        return CommercialInvoiceStatus.paid;
      case 'pending':
        return CommercialInvoiceStatus.pending;
      case 'overdue':
        return CommercialInvoiceStatus.overdue;
      default:
        return CommercialInvoiceStatus.pending;
    }
  }
}

class CommercialInvoiceItemModel {
  final String title;
  final String quantityDescription;
  final double amount;

  CommercialInvoiceItemModel({
    required this.title,
    required this.quantityDescription,
    required this.amount,
  });

  factory CommercialInvoiceItemModel.fromJson(Map<String, dynamic> json) {
    return CommercialInvoiceItemModel(
      title: json['title']?.toString() ?? '',
      quantityDescription: json['quantityDescription']?.toString() ?? '',
      amount: (json['amount'] is num)
          ? (json['amount'] as num).toDouble()
          : 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'quantityDescription': quantityDescription,
      'amount': amount,
    };
  }
}

class CommercialInvoiceModel {
  final String id;
  final String invoiceNumber;
  final CommercialInvoiceStatus status;
  final double amount;
  final String currency;
  final String? dueDate;
  final String? issueDate;
  final String? paidDate;
  final String? transactionId;
  final String? billedToCompany;
  final String? billedToAddress;
  final List<CommercialInvoiceItemModel> items;
  final double subtotal;
  final double taxRate;
  final double taxAmount;
  final String? pdfUrl;

  CommercialInvoiceModel({
    required this.id,
    required this.invoiceNumber,
    required this.status,
    required this.amount,
    this.currency = '£',
    this.dueDate,
    this.issueDate,
    this.paidDate,
    this.transactionId,
    this.billedToCompany,
    this.billedToAddress,
    this.items = const [],
    required this.subtotal,
    this.taxRate = 0.0,
    this.taxAmount = 0.0,
    this.pdfUrl,
  });

  bool get isPaid => status == CommercialInvoiceStatus.paid;
  bool get isPending => status == CommercialInvoiceStatus.pending;
  bool get isOverdue => status == CommercialInvoiceStatus.overdue;

  String get formattedAmount => '$currency${amount.toStringAsFixed(2)}';
  String get formattedSubtotal => '$currency${subtotal.toStringAsFixed(2)}';
  String get formattedTax => '$currency${taxAmount.toStringAsFixed(2)}';

  factory CommercialInvoiceModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List<dynamic>? ?? [];
    final itemsList = rawItems
        .map(
          (e) => CommercialInvoiceItemModel.fromJson(e as Map<String, dynamic>),
        )
        .toList();

    return CommercialInvoiceModel(
      id: json['id']?.toString() ?? '',
      invoiceNumber: json['invoiceNumber']?.toString() ?? '',
      status: CommercialInvoiceStatus.fromString(json['status']?.toString()),
      amount: (json['amount'] is num)
          ? (json['amount'] as num).toDouble()
          : 0.0,
      currency: json['currency']?.toString() ?? '£',
      dueDate: json['dueDate']?.toString(),
      issueDate: json['issueDate']?.toString(),
      paidDate: json['paidDate']?.toString(),
      transactionId: json['transactionId']?.toString(),
      billedToCompany: json['billedToCompany']?.toString(),
      billedToAddress: json['billedToAddress']?.toString(),
      items: itemsList,
      subtotal: (json['subtotal'] is num)
          ? (json['subtotal'] as num).toDouble()
          : ((json['amount'] is num)
                ? (json['amount'] as num).toDouble()
                : 0.0),
      taxRate: (json['taxRate'] is num)
          ? (json['taxRate'] as num).toDouble()
          : 0.0,
      taxAmount: (json['taxAmount'] is num)
          ? (json['taxAmount'] as num).toDouble()
          : 0.0,
      pdfUrl: json['pdfUrl']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'invoiceNumber': invoiceNumber,
      'status': status.name,
      'amount': amount,
      'currency': currency,
      if (dueDate != null) 'dueDate': dueDate,
      if (issueDate != null) 'issueDate': issueDate,
      if (paidDate != null) 'paidDate': paidDate,
      if (transactionId != null) 'transactionId': transactionId,
      if (billedToCompany != null) 'billedToCompany': billedToCompany,
      if (billedToAddress != null) 'billedToAddress': billedToAddress,
      'items': items.map((e) => e.toJson()).toList(),
      'subtotal': subtotal,
      'taxRate': taxRate,
      'taxAmount': taxAmount,
      if (pdfUrl != null) 'pdfUrl': pdfUrl,
    };
  }

  CommercialInvoiceModel copyWith({
    String? id,
    String? invoiceNumber,
    CommercialInvoiceStatus? status,
    double? amount,
    String? currency,
    String? dueDate,
    String? issueDate,
    String? paidDate,
    String? transactionId,
    String? billedToCompany,
    String? billedToAddress,
    List<CommercialInvoiceItemModel>? items,
    double? subtotal,
    double? taxRate,
    double? taxAmount,
    String? pdfUrl,
  }) {
    return CommercialInvoiceModel(
      id: id ?? this.id,
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      status: status ?? this.status,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      dueDate: dueDate ?? this.dueDate,
      issueDate: issueDate ?? this.issueDate,
      paidDate: paidDate ?? this.paidDate,
      transactionId: transactionId ?? this.transactionId,
      billedToCompany: billedToCompany ?? this.billedToCompany,
      billedToAddress: billedToAddress ?? this.billedToAddress,
      items: items ?? this.items,
      subtotal: subtotal ?? this.subtotal,
      taxRate: taxRate ?? this.taxRate,
      taxAmount: taxAmount ?? this.taxAmount,
      pdfUrl: pdfUrl ?? this.pdfUrl,
    );
  }
}

class CommercialInvoiceSummaryModel {
  final double totalAmount;
  final double paidAmount;
  final double pendingAmount;
  final double overdueAmount;
  final int totalCount;
  final int paidCount;
  final int pendingCount;
  final int overdueCount;
  final String currency;

  const CommercialInvoiceSummaryModel({
    this.totalAmount = 0.0,
    this.paidAmount = 0.0,
    this.pendingAmount = 0.0,
    this.overdueAmount = 0.0,
    this.totalCount = 0,
    this.paidCount = 0,
    this.pendingCount = 0,
    this.overdueCount = 0,
    this.currency = '£',
  });

  factory CommercialInvoiceSummaryModel.fromJson(Map<String, dynamic> json) {
    double parseDouble(dynamic v) {
      if (v is num) return v.toDouble();
      if (v is String) return double.tryParse(v) ?? 0.0;
      return 0.0;
    }

    int parseInt(dynamic v) {
      if (v is num) return v.toInt();
      if (v is String) return int.tryParse(v) ?? 0;
      return 0;
    }

    return CommercialInvoiceSummaryModel(
      totalAmount: parseDouble(json['totalAmount'] ?? json['total']),
      paidAmount: parseDouble(json['paidAmount'] ?? json['paid']),
      pendingAmount: parseDouble(json['pendingAmount'] ?? json['pending']),
      overdueAmount: parseDouble(json['overdueAmount'] ?? json['overdue']),
      totalCount: parseInt(
        json['totalCount'] ?? json['totalInvoices'] ?? json['count'],
      ),
      paidCount: parseInt(json['paidCount']),
      pendingCount: parseInt(json['pendingCount']),
      overdueCount: parseInt(json['overdueCount']),
      currency: json['currency']?.toString() ?? '£',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalAmount': totalAmount,
      'paidAmount': paidAmount,
      'pendingAmount': pendingAmount,
      'overdueAmount': overdueAmount,
      'totalCount': totalCount,
      'paidCount': paidCount,
      'pendingCount': pendingCount,
      'overdueCount': overdueCount,
      'currency': currency,
    };
  }
}
