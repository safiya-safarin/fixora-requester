import '../models/service_category_model.dart';
import '../services/category_service.dart';

class CategoryRepository {
  final CategoryService _categoryService;

  CategoryRepository(this._categoryService);

  Future<List<ServiceCategoryModel>> getCategories() async {
    final response = await _categoryService.fetchCategories();

    if (response['success'] == true && response['data'] != null) {
      final List<dynamic> data = response['data'];
      return data.map((json) => ServiceCategoryModel.fromJson(json)).toList();
    }

    throw Exception('Failed to load categories');
  }
}
