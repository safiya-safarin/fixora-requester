class QuickFixServiceModel {
  final String id;
  final String name;
  final double fixedUnitPrice;
  final String pricingUnit;
  final String currency;

  const QuickFixServiceModel({
    required this.id,
    required this.name,
    required this.fixedUnitPrice,
    required this.pricingUnit,
    required this.currency,
  });

  factory QuickFixServiceModel.fromJson(Map<String, dynamic> json) {
    return QuickFixServiceModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      fixedUnitPrice: _parsePrice(json['fixedUnitPrice']),
      pricingUnit: json['pricingUnit']?.toString() ?? 'per unit',
      currency: json['currency']?.toString() ?? 'GBP',
    );
  }

  static double _parsePrice(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'fixedUnitPrice': fixedUnitPrice,
      'pricingUnit': pricingUnit,
      'currency': currency,
    };
  }

  String get formattedPrice => formatPrice(fixedUnitPrice, currency);

  static String formatPrice(double price, String currencyCode) {
    final symbol = getCurrencySymbol(currencyCode);
    return '$symbol${price.toStringAsFixed(2)}';
  }

  static String getCurrencySymbol(String currencyCode) {
    switch (currencyCode.toUpperCase()) {
      case 'GBP':
        return '£';
      case 'USD':
        return '\$';
      case 'EUR':
        return '€';
      case 'INR':
        return '₹';
      case 'AUD':
      case 'CAD':
        return '\$';
      default:
        return currencyCode.isNotEmpty ? '$currencyCode ' : '£';
    }
  }
}

class QuickFixSelectedItem {
  final String id;
  final String name;
  final double fixedUnitPrice;
  final String pricingUnit;
  final String currency;
  final int quantity;

  const QuickFixSelectedItem({
    required this.id,
    required this.name,
    required this.fixedUnitPrice,
    required this.pricingUnit,
    required this.currency,
    required this.quantity,
  });

  double get totalPrice => fixedUnitPrice * quantity;

  String get formattedUnitPrice =>
      QuickFixServiceModel.formatPrice(fixedUnitPrice, currency);

  String get formattedTotalPrice =>
      QuickFixServiceModel.formatPrice(totalPrice, currency);

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'fixedUnitPrice': fixedUnitPrice,
      'pricingUnit': pricingUnit,
      'currency': currency,
      'quantity': quantity,
      'totalPrice': totalPrice,
    };
  }
}
