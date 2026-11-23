import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../api/api_client.dart';
import '../constants/api_list.dart';
import '../../requester/constants/domestic_api_list.dart';

class AuthService {
  final ApiClient _apiClient;

  AuthService(this._apiClient);

  Future<dynamic> login(dynamic request, {bool isProvider = false}) async {
    final jsonData = request.toJson();
    final response = await _apiClient.post(
      isProvider ? ApiList.providerLoginApi : ApiList.loginApi,
      data: jsonData,
      returnFullResponse: true,
    );

    if (!isProvider && kDebugMode) {
      debugPrint('========== REQUESTER LOGIN ==========');
      debugPrint('Endpoint: /api/auth/login');
      debugPrint('Request Body: $jsonData');
      debugPrint('Response Status: ${response.statusCode}');
      debugPrint('Response Body: ${response.data}');
      if (response.data is Map<String, dynamic>) {
        debugPrint('Token: ${response.data['token']}');
      }
    }

    return response.data;
  }

  Future<dynamic> getHomeProfile(String token) async {
    return await _apiClient.get(
      DomesticApiList.profile,
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );
  }

  Future<dynamic> signup(dynamic request, {bool isProvider = false}) async {
    if (!isProvider && kDebugMode) {
      debugPrint('========== SIGNUP REQUEST ==========');
      debugPrint(request.toJson().toString());
    }
    return await _apiClient.post(
      isProvider ? ApiList.providerSignupApi : ApiList.signupApi,
      data: request.toJson(),
    );
  }

  Future<dynamic> homeSignup(dynamic request) async {
    final jsonData = request is Map<String, dynamic>
        ? request
        : request.toJson();
    if (kDebugMode) {
      debugPrint('========== HOME SIGNUP REQUEST ==========');
      debugPrint(jsonData.toString());
    }
    return await _apiClient.post(ApiList.homeSignupApi, data: jsonData);
  }
}
