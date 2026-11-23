class HomeSignupResponse {
  final bool success;
  final String message;
  final String? token;
  final Map<String, dynamic>? account;

  HomeSignupResponse({
    required this.success,
    required this.message,
    this.token,
    this.account,
  });

  factory HomeSignupResponse.fromJson(Map<String, dynamic> json) {
    return HomeSignupResponse(
      success:
          json['success'] == true ||
          json['status'] == 201 ||
          json['status'] == 200,
      message: (json['message'] as String?)?.isNotEmpty == true
          ? json['message'] as String
          : 'Home account registration successful.',
      token: json['token'] as String?,
      account: json['account'] is Map<String, dynamic>
          ? json['account'] as Map<String, dynamic>
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'success': success,
      'message': message,
      if (token != null) 'token': token,
      if (account != null) 'account': account,
    };
  }
}
