class HomeSignupRequest {
  final String fullName;
  final String email;
  final String countryCode;
  final String mobileNumber;
  final String password;
  final String confirmPassword;
  final bool termsAccepted;

  HomeSignupRequest({
    required this.fullName,
    required this.email,
    required this.countryCode,
    required this.mobileNumber,
    required this.password,
    required this.confirmPassword,
    required this.termsAccepted,
  });

  Map<String, dynamic> toJson() {
    return {
      'fullName': fullName.trim(),
      'email': email.trim().toLowerCase(),
      'countryCode': countryCode,
      'mobileNumber': mobileNumber,
      'password': password,
      'confirmPassword': confirmPassword,
      'termsAccepted': termsAccepted,
    };
  }

  factory HomeSignupRequest.fromJson(Map<String, dynamic> json) {
    return HomeSignupRequest(
      fullName: json['fullName'] as String? ?? '',
      email: json['email'] as String? ?? '',
      countryCode: json['countryCode'] as String? ?? '',
      mobileNumber: json['mobileNumber'] as String? ?? '',
      password: json['password'] as String? ?? '',
      confirmPassword: json['confirmPassword'] as String? ?? '',
      termsAccepted: json['termsAccepted'] as bool? ?? false,
    );
  }
}
