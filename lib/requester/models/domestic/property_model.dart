class PropertyModel {
  final String id;
  final String name;
  final String type;
  final String addressLine;
  final String city;
  final String postcode;
  final String country;
  final bool isDefault;
  final String? ownershipStatus;

  PropertyModel({
    required this.id,
    required this.name,
    required this.type,
    required this.addressLine,
    required this.city,
    required this.postcode,
    this.country = 'UK',
    this.isDefault = false,
    this.ownershipStatus,
  });

  String get fullAddress {
    final parts = [
      addressLine,
      city,
      postcode,
      country,
    ].where((p) => p.trim().isNotEmpty).toList();
    return parts.join(', ');
  }

  factory PropertyModel.fromJson(Map<String, dynamic> json) {
    return PropertyModel(
      id: json['id']?.toString() ?? json['_id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      type: json['type']?.toString() ?? 'House',
      addressLine:
          json['addressLine']?.toString() ?? json['address']?.toString() ?? '',
      city: json['city']?.toString() ?? '',
      postcode:
          json['postcode']?.toString() ?? json['pincode']?.toString() ?? '',
      country: json['country']?.toString() ?? 'UK',
      isDefault: json['isDefault'] == true,
      ownershipStatus:
          json['ownershipStatus']?.toString() ??
          json['ownershipType']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'type': type,
      'addressLine': addressLine,
      'city': city,
      'postcode': postcode,
      'country': country,
      'isDefault': isDefault,
      if (ownershipStatus != null) 'ownershipStatus': ownershipStatus,
    };
  }

  PropertyModel copyWith({
    String? id,
    String? name,
    String? type,
    String? addressLine,
    String? city,
    String? postcode,
    String? country,
    bool? isDefault,
    String? ownershipStatus,
  }) {
    return PropertyModel(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      addressLine: addressLine ?? this.addressLine,
      city: city ?? this.city,
      postcode: postcode ?? this.postcode,
      country: country ?? this.country,
      isDefault: isDefault ?? this.isDefault,
      ownershipStatus: ownershipStatus ?? this.ownershipStatus,
    );
  }
}
