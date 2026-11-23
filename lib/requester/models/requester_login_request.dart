class RequesterLoginRequest {
  final String companyEmail;
  final String password;

  RequesterLoginRequest({required this.companyEmail, required this.password});

  Map<String, dynamic> toJson() {
    return {'email': companyEmail.trim(), 'password': password};
  }
}
