import '../../../shared/api/api_client.dart';
import '../../../shared/api/api_exception.dart';
import '../../constants/domestic_api_list.dart';

class DomesticSettingsService {
  final ApiClient _apiClient;

  DomesticSettingsService([ApiClient? apiClient])
    : _apiClient = apiClient ?? ApiClient();

  Future<Map<String, dynamic>> getSettings() async {
    try {
      final response = await _apiClient.get(DomesticApiList.settings);
      if (response != null && response is Map<String, dynamic>) {
        if (response['data'] is Map<String, dynamic>) {
          return Map<String, dynamic>.from(response['data'] as Map);
        }
        return Map<String, dynamic>.from(response);
      }
      return {};
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Failed to load domestic settings: $e');
    }
  }

  Future<Map<String, dynamic>> updateSettings(
    Map<String, dynamic> payload,
  ) async {
    try {
      final response = await _apiClient.put(
        DomesticApiList.settings,
        data: payload,
      );
      if (response != null && response is Map<String, dynamic>) {
        if (response['data'] is Map<String, dynamic>) {
          return Map<String, dynamic>.from(response['data'] as Map);
        }
        return Map<String, dynamic>.from(response);
      }
      return payload;
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Failed to update domestic settings: $e');
    }
  }
}
