import '../../shared/api/api_client.dart';
import '../../shared/constants/api_list.dart';

class QuickFixService {
  final ApiClient _apiClient;

  QuickFixService([ApiClient? apiClient])
    : _apiClient = apiClient ?? ApiClient();

  Future<dynamic> fetchQuickFixServices() async {
    // GET request to /api/quick-fix-services
    final response = await _apiClient.get(ApiList.quickFixServicesApi);
    return response;
  }

  Future<dynamic> submitQuickFixSelection({
    required String idempotencyKey,
    required List<Map<String, dynamic>> items,
  }) async {
    // POST request to /api/quick-fix-services/selection
    final response = await _apiClient.post(
      ApiList.quickFixSelectionApi,
      data: {'idempotencyKey': idempotencyKey, 'items': items},
    );
    return response;
  }
}
