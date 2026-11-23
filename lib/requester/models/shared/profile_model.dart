class NotificationPreferences {
  final bool bookingUpdates;
  final bool paymentUpdates;
  final bool emailNotifications;
  final bool promotionalNotifications;

  NotificationPreferences({
    this.bookingUpdates = true,
    this.paymentUpdates = true,
    this.emailNotifications = true,
    this.promotionalNotifications = false,
  });

  factory NotificationPreferences.fromJson(Map<String, dynamic> json) {
    return NotificationPreferences(
      bookingUpdates: json['bookingUpdates'] ?? true,
      paymentUpdates: json['paymentUpdates'] ?? true,
      emailNotifications: json['emailNotifications'] ?? true,
      promotionalNotifications: json['promotionalNotifications'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'bookingUpdates': bookingUpdates,
      'paymentUpdates': paymentUpdates,
      'emailNotifications': emailNotifications,
      'promotionalNotifications': promotionalNotifications,
    };
  }
}

class ProfileModel {
  final String? userId;
  final String? fullName;
  final String? email;
  final String? phoneNumber;
  final String? role;
  final String? companyName;
  final String? companyLogo;
  final String? businessCategory;
  final String? address;
  final String? city;
  final String? state;
  final String? country;
  final String? pincode;
  final String? designation;
  final String? registrationNumber;
  final String? industry;
  final String? website;
  final String? companyType;
  final double? latitude;
  final double? longitude;
  final NotificationPreferences notificationPreferences;
  final bool isVerified;
  final String? createdAt;
  final String? updatedAt;

  ProfileModel({
    this.userId,
    this.fullName,
    this.email,
    this.phoneNumber,
    this.role,
    this.companyName,
    this.companyLogo,
    this.businessCategory,
    this.address,
    this.city,
    this.state,
    this.country,
    this.pincode,
    this.designation,
    this.registrationNumber,
    this.industry,
    this.website,
    this.companyType,
    this.latitude,
    this.longitude,
    required this.notificationPreferences,
    this.isVerified = false,
    this.createdAt,
    this.updatedAt,
  });

  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    return ProfileModel(
      userId: json['userId']?.toString(),
      fullName: json['fullName']?.toString(),
      email: json['email']?.toString(),
      phoneNumber: json['phoneNumber']?.toString(),
      role: json['role']?.toString(),
      companyName: json['companyName']?.toString(),
      companyLogo: json['companyLogo']?.toString(),
      businessCategory: json['businessCategory']?.toString(),
      address: json['address']?.toString(),
      city: json['city']?.toString(),
      state: json['state']?.toString(),
      country: json['country']?.toString(),
      pincode: json['pincode']?.toString(),
      designation: json['designation']?.toString(),
      registrationNumber:
          json['registrationNumber']?.toString() ??
          json['companyRegistrationNumber']?.toString(),
      industry: json['industry']?.toString(),
      website: json['website']?.toString(),
      companyType: json['companyType']?.toString(),
      latitude: json['latitude'] == null
          ? null
          : (json['latitude'] as num).toDouble(),
      longitude: json['longitude'] == null
          ? null
          : (json['longitude'] as num).toDouble(),
      notificationPreferences: json['notificationPreferences'] != null
          ? NotificationPreferences.fromJson(json['notificationPreferences'])
          : NotificationPreferences(),
      isVerified: json['isVerified'] ?? false,
      createdAt: json['createdAt']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (userId != null) 'userId': userId,
      if (fullName != null) 'fullName': fullName,
      if (email != null) 'email': email,
      if (phoneNumber != null) 'phoneNumber': phoneNumber,
      if (role != null) 'role': role,
      if (companyName != null) 'companyName': companyName,
      if (companyLogo != null) 'companyLogo': companyLogo,
      if (businessCategory != null) 'businessCategory': businessCategory,
      if (address != null) 'address': address,
      if (city != null) 'city': city,
      if (state != null) 'state': state,
      if (country != null) 'country': country,
      if (pincode != null) 'pincode': pincode,
      if (designation != null) 'designation': designation,
      if (registrationNumber != null) 'registrationNumber': registrationNumber,
      if (industry != null) 'industry': industry,
      if (website != null) 'website': website,
      if (companyType != null) 'companyType': companyType,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      'notificationPreferences': notificationPreferences.toJson(),
      'isVerified': isVerified,
      if (createdAt != null) 'createdAt': createdAt,
      if (updatedAt != null) 'updatedAt': updatedAt,
    };
  }

  ProfileModel copyWith({
    String? userId,
    String? fullName,
    String? email,
    String? phoneNumber,
    String? role,
    String? companyName,
    String? companyLogo,
    String? businessCategory,
    String? address,
    String? city,
    String? state,
    String? country,
    String? pincode,
    String? designation,
    String? registrationNumber,
    String? industry,
    String? website,
    String? companyType,
    double? latitude,
    double? longitude,
    NotificationPreferences? notificationPreferences,
    bool? isVerified,
    String? createdAt,
    String? updatedAt,
  }) {
    return ProfileModel(
      userId: userId ?? this.userId,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      role: role ?? this.role,
      companyName: companyName ?? this.companyName,
      companyLogo: companyLogo ?? this.companyLogo,
      businessCategory: businessCategory ?? this.businessCategory,
      address: address ?? this.address,
      city: city ?? this.city,
      state: state ?? this.state,
      country: country ?? this.country,
      pincode: pincode ?? this.pincode,
      designation: designation ?? this.designation,
      registrationNumber: registrationNumber ?? this.registrationNumber,
      industry: industry ?? this.industry,
      website: website ?? this.website,
      companyType: companyType ?? this.companyType,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      notificationPreferences:
          notificationPreferences ?? this.notificationPreferences,
      isVerified: isVerified ?? this.isVerified,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
