import 'package:flutter/material.dart';
import '../models/service_category_model.dart';
import '../repositories/category_repository.dart';

class CategoryProvider extends ChangeNotifier {
  final CategoryRepository _categoryRepository;

  CategoryProvider(this._categoryRepository);

  List<ServiceCategoryModel> _categories = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<ServiceCategoryModel> get categories => _categories;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> fetchCategories() async {
    // Cache check: if already loaded and not empty, don't refetch
    if (_categories.isNotEmpty) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _categories = await _categoryRepository.getCategories();

      // Filter out inactive categories just in case
      _categories = _categories.where((c) => c.isActive).toList();

      _errorMessage = null;
    } catch (e) {
      _errorMessage = 'Failed to load categories. Please try again.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> retryFetch() async {
    _categories = [];
    await fetchCategories();
  }
}
