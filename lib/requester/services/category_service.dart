import '../../shared/api/api_client.dart';
import '../../shared/constants/api_list.dart';

class CategoryService {
  final ApiClient _apiClient;

  CategoryService(this._apiClient);

  Future<dynamic> fetchCategories() async {
    // GET request to /api/categories
    final response = await _apiClient.get(ApiList.categoriesApi);
    return response;
  }
}
