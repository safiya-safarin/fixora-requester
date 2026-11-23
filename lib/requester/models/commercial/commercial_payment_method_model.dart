class CommercialPaymentMethodModel {
  final String id;
  final String brand;
  final String last4;
  final String expiryMonth;
  final String expiryYear;
  final String cardholderName;
  final bool isDefault;
  final DateTime? createdAt;

  CommercialPaymentMethodModel({
    required this.id,
    required this.brand,
    required this.last4,
    required this.expiryMonth,
    required this.expiryYear,
    required this.cardholderName,
    this.isDefault = false,
    this.createdAt,
  });

  String get expiry => '$expiryMonth/$expiryYear';
  String get maskedNumber => '**** $last4';
  String get displayName => '$brand **** $last4';

  factory CommercialPaymentMethodModel.fromJson(Map<String, dynamic> json) {
    return CommercialPaymentMethodModel(
      id: json['id']?.toString() ?? '',
      brand: json['brand']?.toString() ?? 'Visa',
      last4: json['last4']?.toString() ?? '4242',
      expiryMonth: json['expiryMonth']?.toString() ?? '12',
      expiryYear: json['expiryYear']?.toString() ?? '26',
      cardholderName: json['cardholderName']?.toString() ?? '',
      isDefault: json['isDefault'] == true,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'brand': brand,
      'last4': last4,
      'expiryMonth': expiryMonth,
      'expiryYear': expiryYear,
      'cardholderName': cardholderName,
      'isDefault': isDefault,
      if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
    };
  }

  CommercialPaymentMethodModel copyWith({
    String? id,
    String? brand,
    String? last4,
    String? expiryMonth,
    String? expiryYear,
    String? cardholderName,
    bool? isDefault,
    DateTime? createdAt,
  }) {
    return CommercialPaymentMethodModel(
      id: id ?? this.id,
      brand: brand ?? this.brand,
      last4: last4 ?? this.last4,
      expiryMonth: expiryMonth ?? this.expiryMonth,
      expiryYear: expiryYear ?? this.expiryYear,
      cardholderName: cardholderName ?? this.cardholderName,
      isDefault: isDefault ?? this.isDefault,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
