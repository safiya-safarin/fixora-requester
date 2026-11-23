import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../utils/shared_preferences_helper.dart';
import 'api_exception.dart';

class ApiInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final path = options.uri.path.isNotEmpty ? options.uri.path : options.path;

    // -------------------------------------------------------------------------
    // Route Guard: Enforce strict Domestic vs Commercial Account Isolation
    // -------------------------------------------------------------------------
    final isDomestic = await SharedPreferencesHelper.isDomesticUser();
    final accountType = await SharedPreferencesHelper.getAccountType();

    // 1. Prevent Domestic accounts from accessing Commercial endpoints
    final isCommercialProfileEndpoint = (path == '/api/profile' ||
            path.startsWith('/api/profile/upload-logo') ||
            path.startsWith('/api/profile/notifications')) &&
        !path.contains('/api/profile/change-password');

    if ((path.contains('/api/ecommerce') || isCommercialProfileEndpoint) &&
        isDomestic) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: ApiException(
            'Forbidden: Domestic accounts are not authorized to access Commercial endpoints.',
            403,
          ),
          type: DioExceptionType.badResponse,
          response: Response(
            requestOptions: options,
            statusCode: 403,
            statusMessage:
                'Forbidden: Domestic accounts are not authorized to access Commercial endpoints.',
          ),
        ),
      );
      return;
    }

    // 2. Prevent Commercial accounts from accessing Domestic (/api/home/*) endpoints
    if (path.contains('/api/home') &&
        accountType != null &&
        accountType.toLowerCase() == 'commercial') {
      handler.reject(
        DioException(
          requestOptions: options,
          error: ApiException(
            'Forbidden: Commercial accounts are not authorized to access Domestic endpoints.',
            403,
          ),
          type: DioExceptionType.badResponse,
          response: Response(
            requestOptions: options,
            statusCode: 403,
            statusMessage:
                'Forbidden: Commercial accounts are not authorized to access Domestic endpoints.',
          ),
        ),
      );
      return;
    }

    // Inject Authorization header if token exists and not already provided
    if (!options.headers.containsKey('Authorization')) {
      final token = await SharedPreferencesHelper.getToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }

    // Default headers
    if (options.data is! FormData) {
      options.headers['Content-Type'] = 'application/json';
    }
    options.headers['Accept'] = 'application/json';

    if (kDebugMode) {
      // Redact sensitive authorization token
      final sanitizedHeaders = Map<String, dynamic>.from(options.headers);
      if (sanitizedHeaders.containsKey('Authorization')) {
        sanitizedHeaders['Authorization'] = 'Bearer [REDACTED]';
      }

      debugPrint('--- API REQUEST ---');
      debugPrint('HTTP Method: ${options.method}');
      debugPrint('Request URL: ${options.uri}');
      debugPrint('Headers: $sanitizedHeaders');
      debugPrint('Request Body: ${options.data}');
    }

    super.onRequest(options, handler);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    if (kDebugMode) {
      debugPrint('--- API RESPONSE ---');
      debugPrint('HTTP Method: ${response.requestOptions.method}');
      debugPrint('Request URL: ${response.requestOptions.uri}');
      debugPrint('Status Code: ${response.statusCode}');
      debugPrint('Response Body: ${response.data}');
    }

    super.onResponse(response, handler);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final status = err.response?.statusCode;
    if (status == 401) {
      debugPrint(
        '[ApiInterceptor] 401 Unauthorized on ${err.requestOptions.uri}. Session may be expired.',
      );
    } else if (status == 403) {
      debugPrint(
        '[ApiInterceptor] 403 Forbidden on ${err.requestOptions.uri}. Account unauthorized.',
      );
    }

    if (kDebugMode) {
      debugPrint('--- API ERROR ---');
      debugPrint('HTTP Method: ${err.requestOptions.method}');
      debugPrint('Request URL: ${err.requestOptions.uri}');
      debugPrint('Status Code: $status');
      debugPrint('Response Body: ${err.response?.data}');
    }

    super.onError(err, handler);
  }
}
