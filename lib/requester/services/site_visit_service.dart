import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../shared/api/api_client.dart';
import '../../shared/constants/api_list.dart';

class SiteVisitService {
  final ApiClient _apiClient;

  SiteVisitService({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  /// Submits site visit date & time to backend via PUT /api/project-request/:id/visiting-schedule
  /// Request body schema strictly contains:
  /// {
  ///   "visitingDate": "YYYY-MM-DD",
  ///   "visitingTime": "HH:mm",
  ///   "description": "optional notes"
  /// }
  Future<dynamic> submitVisitingSchedule({
    required String projectRequestId,
    required String visitingDate, // YYYY-MM-DD
    required String visitingTime, // HH:mm
    String? timeSlot,
    String? notes,
    String? description,
  }) async {
    final endpoint = ApiList.visitingScheduleApi(projectRequestId);
    final effectiveDescription =
        (description != null && description.trim().isNotEmpty)
        ? description.trim()
        : (notes != null && notes.trim().isNotEmpty ? notes.trim() : null);

    final Map<String, dynamic> payload = {
      'visitingDate': visitingDate,
      'visitingTime': visitingTime,
    };
    if (effectiveDescription != null) {
      payload['description'] = effectiveDescription;
    }

    if (kDebugMode) {
      debugPrint('--- [SiteVisitService] SUBMIT VISITING SCHEDULE ---');
      debugPrint('HTTP Method: PUT');
      debugPrint('Request URL: $endpoint');
      debugPrint('Request Body: ${jsonEncode(payload)}');
    }

    try {
      final response = await _apiClient.put(endpoint, data: payload);
      if (kDebugMode) {
        debugPrint('--- [SiteVisitService] SUCCESS ---');
        debugPrint('HTTP Method: PUT');
        debugPrint('Request URL: $endpoint');
        debugPrint('Response Data: $response');
      }
      return response;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('--- [SiteVisitService] ERROR ---');
        debugPrint('HTTP Method: PUT');
        debugPrint('Request URL: $endpoint');
        debugPrint('Request Body: ${jsonEncode(payload)}');
        debugPrint('Error: $e');
      }
      rethrow;
    }
  }
}
