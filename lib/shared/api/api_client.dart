import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../constants/api_list.dart'; // The user updated it to api_list.dart
import 'api_interceptor.dart';
import 'api_exception.dart';

class ApiClient {
  late final Dio _dio;

  ApiClient() {
    _dio = Dio(BaseOptions(
      baseUrl: ApiList.baseUrl,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
    ));
    
    // Add interceptors
    _dio.interceptors.add(ApiInterceptor());
  }

  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool returnFullResponse = false,
    Options? options,
  }) async {
    try {
      final response = await _dio.get(
        path,
        queryParameters: queryParameters,
        options: options,
      );
      return returnFullResponse ? response : response.data;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<dynamic> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    bool returnFullResponse = false,
    ProgressCallback? onSendProgress,
    Options? options,
  }) async {
    try {
      final response = await _dio.post(
        path,
        data: data,
        queryParameters: queryParameters,
        onSendProgress: onSendProgress,
        options: options,
      );
      return returnFullResponse ? response : response.data;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<dynamic> put(String path, {dynamic data, bool returnFullResponse = false}) async {
    try {
      final response = await _dio.put(path, data: data);
      return returnFullResponse ? response : response.data;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<dynamic> patch(String path, {dynamic data}) async {
    try {
      final response = await _dio.patch(path, data: data);
      return response.data;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<dynamic> delete(String path, {dynamic data}) async {
    try {
      final response = await _dio.delete(path, data: data);
      return response.data;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<dynamic> download(
    String urlPath,
    dynamic savePath, {
    ProgressCallback? onReceiveProgress,
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final response = await _dio.download(
        urlPath,
        savePath,
        onReceiveProgress: onReceiveProgress,
        queryParameters: queryParameters,
      );
      return response;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  ApiException _handleError(DioException error) {
    if (kDebugMode) {
      debugPrint('--- DIO EXCEPTION ---');
      debugPrint('Exception Type: ${error.type}');
      debugPrint('Exception Message: ${error.message}');
      debugPrint('HTTP Method: ${error.requestOptions.method}');
      debugPrint('Request URL: ${error.requestOptions.uri}');
      debugPrint('Status Code: ${error.response?.statusCode}');
      debugPrint('Response Data: ${error.response?.data}');
    }

    String message;
    int? statusCode = error.response?.statusCode;
    final bool isNetworkError = _isNetworkError(error);

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        message = 'Connection timed out. Please check your internet.';
        break;
      case DioExceptionType.badResponse:
        message = _handleBadResponse(error.response);
        break;
      case DioExceptionType.connectionError:
        message = 'No Internet Connection. Please check your network.';
        break;
      default:
        final fromBody = _handleBadResponse(error.response);
        if (fromBody.isNotEmpty && fromBody != 'Unknown server error') {
          message = fromBody;
        } else {
          message = error.message ?? 'An unexpected error occurred.';
        }
    }

    return ApiException(message, statusCode, isNetworkError);
  }

  /// Connection problems (offline, DNS failure, timeouts) as opposed to a
  /// real response from the server.
  static bool _isNetworkError(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionError:
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return true;
      case DioExceptionType.unknown:
        return error.response == null && error.error is SocketException;
      default:
        return false;
    }
  }

  /// Extracts error message from varied backend error responses
  /// (e.g. {message: "..."}, {error: "..."}, express-validator {errors: [{msg, param}]}, list, or string)
  static String extractErrorMessage(dynamic data) {
    if (data == null) return '';
    if (data is String) {
      return data.trim();
    }
    if (data is Map<String, dynamic>) {
      // 1. Check for express-validator errors array
      if (data['errors'] is List && (data['errors'] as List).isNotEmpty) {
        final errList = data['errors'] as List;
        final errorStrings = <String>[];
        for (final item in errList) {
          if (item is Map<String, dynamic>) {
            final msg = item['msg'] ?? item['message'] ?? item['error'];
            final field = item['path'] ?? item['param'] ?? item['field'];
            if (msg != null && msg.toString().trim().isNotEmpty) {
              if (field != null && field.toString().trim().isNotEmpty) {
                errorStrings.add('${field.toString().trim()}: ${msg.toString().trim()}');
              } else {
                errorStrings.add(msg.toString().trim());
              }
            }
          } else if (item is String && item.trim().isNotEmpty) {
            errorStrings.add(item.trim());
          }
        }
        if (errorStrings.isNotEmpty) {
          return errorStrings.join(', ');
        }
      }

      // 2. Check for 'message' field
      if (data.containsKey('message') && data['message'] != null) {
        final msg = data['message'];
        if (msg is String && msg.trim().isNotEmpty) {
          return msg.trim();
        } else if (msg is List && msg.isNotEmpty) {
          return msg.map((e) => e.toString().trim()).where((s) => s.isNotEmpty).join(', ');
        }
      }

      // 3. Check for 'error' field
      if (data.containsKey('error') && data['error'] != null) {
        final err = data['error'];
        if (err is String && err.trim().isNotEmpty) {
          return err.trim();
        } else if (err is Map<String, dynamic>) {
          final extracted = extractErrorMessage(err);
          if (extracted.isNotEmpty) return extracted;
        }
      }

      // 4. Check for 'msg' field
      if (data.containsKey('msg') && data['msg'] != null) {
        final msg = data['msg'].toString().trim();
        if (msg.isNotEmpty) return msg;
      }
    }
    return '';
  }

  String _handleBadResponse(Response? response) {
    if (response == null) return 'Unknown server error';
    
    final backendMessage = extractErrorMessage(response.data);
    if (backendMessage.isNotEmpty) {
      return backendMessage;
    }

    switch (response.statusCode) {
      case 400:
        return 'Bad request.';
      case 401:
        return 'Unauthorized. Please log in again.';
      case 403:
        return 'Forbidden access.';
      case 404:
        return 'Resource not found.';
      case 409:
        return 'Conflict occurred.';
      case 422:
        return 'Validation Error.';
      case 500:
        return 'Internal server error.';
      default:
        return 'Something went wrong (Status: ${response.statusCode})';
    }
  }
}
