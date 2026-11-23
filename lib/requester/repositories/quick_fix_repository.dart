import '../../shared/api/api_exception.dart';
import '../models/quick_fix_service_model.dart';
import '../services/quick_fix_service.dart';

class QuickFixRepository {
  final QuickFixService _quickFixService;

  QuickFixRepository(this._quickFixService);

  Future<List<QuickFixServiceModel>> getQuickFixServices() async {
    final response = await _quickFixService.fetchQuickFixServices();

    if (response is Map<String, dynamic> &&
        response['success'] == true &&
        response['data'] is List) {
      final List<dynamic> data = response['data'] as List<dynamic>;
      return data
          .whereType<Map<String, dynamic>>()
          .map((json) => QuickFixServiceModel.fromJson(json))
          .toList();
    }

    throw Exception('Failed to load quick fix services');
  }

  Future<Map<String, dynamic>> submitQuickFixSelection({
    required String idempotencyKey,
    required List<Map<String, dynamic>> items,
  }) async {
    final response = await _quickFixService.submitQuickFixSelection(
      idempotencyKey: idempotencyKey,
      items: items,
    );

    if (response is Map<String, dynamic>) {
      if (response['success'] == false) {
        throw ApiException(
          response['message']?.toString() ??
              'Failed to submit quick fix selection',
        );
      }
      return response;
    }

    return {'success': true};
  }
}
