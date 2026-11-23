class DomesticPaymentMethodModel {
  final String id;
  final String type; // 'card' or 'paypal'
  final String cardBrand; // 'Visa', 'Mastercard', 'Amex', 'PayPal', etc.
  final String lastFour;
  final String expiry; // 'MM/YY'
  final String? cardholderName;
  final bool isDefault;

  DomesticPaymentMethodModel({
    required this.id,
    required this.type,
    required this.cardBrand,
    required this.lastFour,
    required this.expiry,
    this.cardholderName,
    this.isDefault = false,
  });

  String get maskedCardNumber {
    if (type == 'paypal') return 'PayPal Account';
    return '•••• •••• •••• $lastFour';
  }

  DomesticPaymentMethodModel copyWith({
    String? id,
    String? type,
    String? cardBrand,
    String? lastFour,
    String? expiry,
    String? cardholderName,
    bool? isDefault,
  }) {
    return DomesticPaymentMethodModel(
      id: id ?? this.id,
      type: type ?? this.type,
      cardBrand: cardBrand ?? this.cardBrand,
      lastFour: lastFour ?? this.lastFour,
      expiry: expiry ?? this.expiry,
      cardholderName: cardholderName ?? this.cardholderName,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  factory DomesticPaymentMethodModel.fromJson(Map<String, dynamic> json) {
    return DomesticPaymentMethodModel(
      id: json['id']?.toString() ?? '',
      type: json['type']?.toString() ?? 'card',
      cardBrand: json['cardBrand']?.toString() ?? 'Visa',
      lastFour: json['lastFour']?.toString() ?? '',
      expiry: json['expiry']?.toString() ?? '',
      cardholderName: json['cardholderName']?.toString(),
      isDefault: json['isDefault'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type,
      'cardBrand': cardBrand,
      'lastFour': lastFour,
      'expiry': expiry,
      if (cardholderName != null) 'cardholderName': cardholderName,
      'isDefault': isDefault,
    };
  }
}
