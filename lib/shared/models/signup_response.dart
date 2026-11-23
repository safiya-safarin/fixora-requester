class SignupResponse {
  final bool success;
  final String message;
  final String? token;
  final Map<String, dynamic>? company;
  final String? requesterPropertyType;

  SignupResponse({
    required this.success,
    required this.message,
    this.token,
    this.company,
    this.requesterPropertyType,
  });

  factory SignupResponse.fromJson(Map<String, dynamic> json) {
    final companyData = json['company'] is Map<String, dynamic>
        ? json['company'] as Map<String, dynamic>
        : (json['data'] is Map<String, dynamic>
            ? json['data'] as Map<String, dynamic>
            : null);

    final propertyType = companyData?['requesterPropertyType'] as String? ??
        json['requesterPropertyType'] as String?;

    return SignupResponse(
      success: json['success'] ?? json['status'] == 201 || json['status'] == 200,
      message: json['message'] ?? 'Signup successful',
      token: json['token'] as String?,
      company: companyData,
      requesterPropertyType: propertyType,
    );
  }
}
