enum DomesticInvoiceStatus {
  paid,
  pending,
  partiallyPaid,
  unpaid,
  overdue;

  String get label {
    switch (this) {
      case DomesticInvoiceStatus.paid:
        return 'Paid';
      case DomesticInvoiceStatus.pending:
        return 'Pending';
      case DomesticInvoiceStatus.partiallyPaid:
        return 'Partially Paid';
      case DomesticInvoiceStatus.unpaid:
        return 'Unpaid';
      case DomesticInvoiceStatus.overdue:
        return 'Overdue';
    }
  }

  static DomesticInvoiceStatus fromString(String? status) {
    switch (status?.toLowerCase()) {
      case 'paid':
        return DomesticInvoiceStatus.paid;
      case 'partially paid':
      case 'partially_paid':
      case 'partial':
        return DomesticInvoiceStatus.partiallyPaid;
      case 'unpaid':
        return DomesticInvoiceStatus.unpaid;
      case 'overdue':
        return DomesticInvoiceStatus.overdue;
      case 'pending':
      default:
        return DomesticInvoiceStatus.pending;
    }
  }
}

class DomesticInvoiceItemModel {
  final String serviceName;
  final String? description;
  final int quantity;
  final double unitPrice;
  final double amount;

  DomesticInvoiceItemModel({
    required this.serviceName,
    this.description,
    this.quantity = 1,
    required this.unitPrice,
    required this.amount,
  });

  factory DomesticInvoiceItemModel.fromJson(Map<String, dynamic> json) {
    return DomesticInvoiceItemModel(
      serviceName: json['serviceName']?.toString() ?? '',
      description: json['description']?.toString(),
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      unitPrice: (json['unitPrice'] as num?)?.toDouble() ?? 0.0,
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'serviceName': serviceName,
      if (description != null) 'description': description,
      'quantity': quantity,
      'unitPrice': unitPrice,
      'amount': amount,
    };
  }
}

class DomesticInvoiceModel {
  final String id;
  final String invoiceNumber;
  final String serviceName;
  final String providerName;
  final String? providerAddress;
  final String? providerLogo;
  final String date;
  final String? dueDate;
  final String? jobReference;
  final String? policyNotice;
  final String? serviceLocation;
  final DomesticInvoiceStatus status;
  final double totalAmount;
  final double remainingBalance;
  final double amountPaid;
  final double subtotal;
  final double tax;
  final double taxPercentage;
  final double additionalCharges;
  final String currency;
  final String? paymentMethod;
  final String? paymentDate;
  final String? transactionReference;
  final String customerName;
  final String customerEmail;
  final String customerAddress;
  final String? customerPhone;
  final List<DomesticInvoiceItemModel> items;
  final String? pdfUrl;

  DomesticInvoiceModel({
    required this.id,
    required this.invoiceNumber,
    required this.serviceName,
    required this.providerName,
    this.providerAddress,
    this.providerLogo,
    required this.date,
    this.dueDate,
    this.jobReference,
    this.policyNotice,
    this.serviceLocation,
    required this.status,
    required this.totalAmount,
    this.remainingBalance = 0.0,
    this.amountPaid = 0.0,
    this.subtotal = 0.0,
    this.tax = 0.0,
    this.taxPercentage = 0.0,
    this.additionalCharges = 0.0,
    this.currency = 'GBP',
    this.paymentMethod,
    this.paymentDate,
    this.transactionReference,
    required this.customerName,
    required this.customerEmail,
    required this.customerAddress,
    this.customerPhone,
    this.items = const [],
    this.pdfUrl,
  });

  double get calculatedRemaining =>
      totalAmount > amountPaid ? totalAmount - amountPaid : 0.0;

  double get paymentProgress =>
      totalAmount > 0 ? (amountPaid / totalAmount).clamp(0.0, 1.0) : 0.0;

  int get paymentProgressPercentage => (paymentProgress * 100).round();

  String get currencySymbol {
    switch (currency.toUpperCase()) {
      case 'GBP':
        return '£';
      case 'USD':
        return '\$';
      case 'EUR':
        return '€';
      case 'INR':
        return '₹';
      default:
        return '£';
    }
  }

  factory DomesticInvoiceModel.fromJson(Map<String, dynamic> json) {
    var rawItems = json['items'] as List<dynamic>? ?? [];
    List<DomesticInvoiceItemModel> items = rawItems
        .map(
          (i) => DomesticInvoiceItemModel.fromJson(i as Map<String, dynamic>),
        )
        .toList();

    final total = (json['totalAmount'] as num?)?.toDouble() ?? 0.0;
    final paid = (json['amountPaid'] as num?)?.toDouble() ?? 0.0;
    final remaining =
        (json['remainingBalance'] as num?)?.toDouble() ??
        (total > paid ? total - paid : 0.0);

    return DomesticInvoiceModel(
      id: json['id']?.toString() ?? '',
      invoiceNumber:
          json['invoiceNumber']?.toString() ?? json['id']?.toString() ?? '',
      serviceName:
          json['serviceName']?.toString() ?? 'Home Maintenance Service',
      providerName: json['providerName']?.toString() ?? 'VERSAL AXIS',
      providerAddress: json['providerAddress']?.toString(),
      providerLogo: json['providerLogo']?.toString(),
      date: json['date']?.toString() ?? '',
      dueDate: json['dueDate']?.toString(),
      jobReference: json['jobReference']?.toString(),
      policyNotice: json['policyNotice']?.toString(),
      serviceLocation:
          json['serviceLocation']?.toString() ??
          json['customerAddress']?.toString(),
      status: DomesticInvoiceStatus.fromString(json['status']?.toString()),
      totalAmount: total,
      remainingBalance: remaining,
      amountPaid: paid,
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? total,
      tax: (json['tax'] as num?)?.toDouble() ?? 0.0,
      taxPercentage: (json['taxPercentage'] as num?)?.toDouble() ?? 0.0,
      additionalCharges: (json['additionalCharges'] as num?)?.toDouble() ?? 0.0,
      currency: json['currency']?.toString() ?? 'GBP',
      paymentMethod: json['paymentMethod']?.toString(),
      paymentDate: json['paymentDate']?.toString(),
      transactionReference: json['transactionReference']?.toString(),
      customerName: json['customerName']?.toString() ?? 'Home User',
      customerEmail: json['customerEmail']?.toString() ?? '',
      customerAddress: json['customerAddress']?.toString() ?? '',
      customerPhone: json['customerPhone']?.toString(),
      items: items,
      pdfUrl: json['pdfUrl']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'invoiceNumber': invoiceNumber,
      'serviceName': serviceName,
      'providerName': providerName,
      if (providerAddress != null) 'providerAddress': providerAddress,
      if (providerLogo != null) 'providerLogo': providerLogo,
      'date': date,
      if (dueDate != null) 'dueDate': dueDate,
      if (jobReference != null) 'jobReference': jobReference,
      if (policyNotice != null) 'policyNotice': policyNotice,
      if (serviceLocation != null) 'serviceLocation': serviceLocation,
      'status': status.name,
      'totalAmount': totalAmount,
      'remainingBalance': remainingBalance,
      'amountPaid': amountPaid,
      'subtotal': subtotal,
      'tax': tax,
      'taxPercentage': taxPercentage,
      'additionalCharges': additionalCharges,
      'currency': currency,
      if (paymentMethod != null) 'paymentMethod': paymentMethod,
      if (paymentDate != null) 'paymentDate': paymentDate,
      if (transactionReference != null)
        'transactionReference': transactionReference,
      'customerName': customerName,
      'customerEmail': customerEmail,
      'customerAddress': customerAddress,
      if (customerPhone != null) 'customerPhone': customerPhone,
      'items': items.map((e) => e.toJson()).toList(),
      if (pdfUrl != null) 'pdfUrl': pdfUrl,
    };
  }
}
