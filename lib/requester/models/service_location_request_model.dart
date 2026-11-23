class ServiceLocationRequestModel {
  final String siteName;
  final String address;
  final String country;
  final String state;
  final String city;
  final String pincode;
  final double latitude;
  final double longitude;
  final String contactName;
  final String contactNumber;
  final String siteAccessInstructions;

  ServiceLocationRequestModel({
    required this.siteName,
    required this.address,
    required this.country,
    required this.state,
    required this.city,
    required this.pincode,
    required this.latitude,
    required this.longitude,
    required this.contactName,
    required this.contactNumber,
    required this.siteAccessInstructions,
  });

  Map<String, dynamic> toJson() {
    return {
      'siteName': siteName,
      'address': address,
      'country': country,
      'state': state,
      'city': city,
      'pincode': pincode,
      'latitude': latitude,
      'longitude': longitude,
      'contactName': contactName,
      'contactNumber': contactNumber,
      'siteAccessInstructions': siteAccessInstructions,
    };
  }
}
