class AccountSelectionRequest {
  final String accountType;
  final String? requesterPropertyType;

  const AccountSelectionRequest({
    required this.accountType,
    this.requesterPropertyType,
  });

  factory AccountSelectionRequest.requesterDomestic() =>
      const AccountSelectionRequest(
        accountType: 'serviceRequester',
        requesterPropertyType: 'Domestic',
      );

  @Deprecated('Use requesterDomestic() instead')
  factory AccountSelectionRequest.requesterHome() =>
      AccountSelectionRequest.requesterDomestic();

  factory AccountSelectionRequest.requesterCommercial() =>
      const AccountSelectionRequest(
        accountType: 'serviceRequester',
        requesterPropertyType: 'Commercial',
      );

  factory AccountSelectionRequest.serviceProvider() =>
      const AccountSelectionRequest(accountType: 'serviceProvider');

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{'accountType': accountType};
    if (requesterPropertyType != null) {
      map['requesterPropertyType'] = requesterPropertyType;
    }
    return map;
  }
}

class PropertyOwnershipRequest {
  final String ownershipType;
  final bool? rentalPermissionConfirmed;
  final bool? shareDigitalEstimateWithLandlord;

  const PropertyOwnershipRequest({
    required this.ownershipType,
    this.rentalPermissionConfirmed,
    this.shareDigitalEstimateWithLandlord,
  });

  factory PropertyOwnershipRequest.own() =>
      const PropertyOwnershipRequest(ownershipType: 'own');

  factory PropertyOwnershipRequest.rental({
    required bool permissionConfirmed,
    required bool shareDigitalEstimateWithLandlord,
  }) => PropertyOwnershipRequest(
    ownershipType: 'rental',
    rentalPermissionConfirmed: permissionConfirmed,
    shareDigitalEstimateWithLandlord: shareDigitalEstimateWithLandlord,
  );

  Map<String, dynamic> toJson() {
    if (ownershipType.toLowerCase() == 'rental') {
      return {
        'ownershipType': 'rental',
        'rentalPermissionConfirmed': rentalPermissionConfirmed ?? false,
        'shareDigitalEstimateWithLandlord':
            shareDigitalEstimateWithLandlord ?? false,
      };
    }
    return {'ownershipType': 'own'};
  }
}

class OnboardingResponse {
  final bool success;
  final String message;
  final String? onboardingId;
  final String? accountType;
  final String? requesterPropertyType;
  final String? ownershipType;
  final bool? rentalPermissionConfirmed;
  final bool? shareDigitalEstimateWithLandlord;
  final Map<String, dynamic>? rawData;

  const OnboardingResponse({
    required this.success,
    required this.message,
    this.onboardingId,
    this.accountType,
    this.requesterPropertyType,
    this.ownershipType,
    this.rentalPermissionConfirmed,
    this.shareDigitalEstimateWithLandlord,
    this.rawData,
  });

  factory OnboardingResponse.fromJson(dynamic json) {
    if (json is! Map<String, dynamic>) {
      return const OnboardingResponse(
        success: false,
        message: 'Invalid response format',
      );
    }

    final bool success = json['success'] == true;
    final String message = (json['message'] as String?) ?? '';
    final dynamic data = json['data'];

    String? onboardingId;
    String? accountType;
    String? requesterPropertyType;
    String? ownershipType;
    bool? rentalPermissionConfirmed;
    bool? shareDigitalEstimateWithLandlord;

    if (data is Map<String, dynamic>) {
      onboardingId = data['onboardingId'] as String? ?? data['id'] as String?;
      accountType = data['accountType'] as String?;
      requesterPropertyType = data['requesterPropertyType'] as String?;
      ownershipType = data['ownershipType'] as String?;
      rentalPermissionConfirmed = data['rentalPermissionConfirmed'] as bool?;
      shareDigitalEstimateWithLandlord =
          data['shareDigitalEstimateWithLandlord'] as bool?;
    } else {
      onboardingId = json['onboardingId'] as String? ?? json['id'] as String?;
      accountType = json['accountType'] as String?;
      requesterPropertyType = json['requesterPropertyType'] as String?;
      ownershipType = json['ownershipType'] as String?;
    }

    return OnboardingResponse(
      success: success,
      message: message,
      onboardingId: onboardingId,
      accountType: accountType,
      requesterPropertyType: requesterPropertyType,
      ownershipType: ownershipType,
      rentalPermissionConfirmed: rentalPermissionConfirmed,
      shareDigitalEstimateWithLandlord: shareDigitalEstimateWithLandlord,
      rawData: data is Map<String, dynamic> ? data : json,
    );
  }
}
