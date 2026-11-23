class RequesterSignupRequest {
  final String companyName;
  final String phone;
  final String companyEmail;
  final String password;
  final String? fullName;
  final String? role;
  final String? propertyType;
  final String? address;
  final double? latitude;
  final double? longitude;
  final String? onboardingId;
  final String? businessCategory;
  final bool? landlordPermissionConfirmed;
  final bool? shareDigitalEstimateWithLandlord;
  final String? landlordEmail;

  RequesterSignupRequest({
    required this.companyName,
    required this.phone,
    required this.companyEmail,
    required this.password,
    this.fullName,
    this.role,
    this.propertyType,
    this.address,
    this.latitude,
    this.longitude,
    this.onboardingId,
    this.businessCategory,
    this.landlordPermissionConfirmed,
    this.shareDigitalEstimateWithLandlord,
    this.landlordEmail,
  });

  Map<String, dynamic> toJson() {
    return {
      'companyName': companyName,
      if (fullName != null && fullName!.trim().isNotEmpty)
        'fullName': fullName!.trim(),
      'email': companyEmail.trim().toLowerCase(),
      'phone': phone,
      'password': password,
      if (role != null && role!.trim().isNotEmpty) 'role': role!.trim(),
      if (propertyType != null && propertyType!.trim().isNotEmpty)
        'propertyType': propertyType!.trim(),
      if (propertyType != null && propertyType!.trim().isNotEmpty)
        'ownershipType': propertyType!.trim().toLowerCase(),
      if (address != null) 'address': address,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (onboardingId != null && onboardingId!.isNotEmpty)
        'onboardingId': onboardingId,
      if (businessCategory != null && businessCategory!.isNotEmpty)
        'businessCategory': businessCategory,
      if (landlordPermissionConfirmed != null)
        'landlordPermissionConfirmed': landlordPermissionConfirmed,
      if (shareDigitalEstimateWithLandlord != null)
        'shareDigitalEstimateWithLandlord': shareDigitalEstimateWithLandlord,
      if (landlordEmail != null && landlordEmail!.trim().isNotEmpty)
        'landlordEmail': landlordEmail!.trim().toLowerCase(),
    };
  }
}
