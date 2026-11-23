import 'package:flutter/material.dart';
import '../models/quick_fix_service_model.dart';
import '../repositories/quick_fix_repository.dart';

class QuickFixProvider extends ChangeNotifier {
  final QuickFixRepository _quickFixRepository;

  QuickFixProvider(this._quickFixRepository);

  List<QuickFixServiceModel> _services = [];
  bool _isLoading = false;
  String? _errorMessage;

  bool _isSubmittingSelection = false;
  String? _selectionErrorMessage;

  List<QuickFixServiceModel> get services => _services;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isSubmittingSelection => _isSubmittingSelection;
  String? get selectionErrorMessage => _selectionErrorMessage;

  Future<void> fetchQuickFixServices({bool forceRefresh = false}) async {
    // Cache check: prevent duplicate requests during unnecessary rebuilds
    if (_services.isNotEmpty && !forceRefresh) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _services = await _quickFixRepository.getQuickFixServices();
      _errorMessage = null;
    } catch (e) {
      _errorMessage = 'Failed to load quick fix services. Please try again.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> retry() async {
    await fetchQuickFixServices(forceRefresh: true);
  }

  Future<Map<String, dynamic>> submitSelection({
    required String idempotencyKey,
    required List<Map<String, dynamic>> items,
  }) async {
    _isSubmittingSelection = true;
    _selectionErrorMessage = null;
    notifyListeners();

    try {
      final result = await _quickFixRepository.submitQuickFixSelection(
        idempotencyKey: idempotencyKey,
        items: items,
      );
      _selectionErrorMessage = null;
      return result;
    } catch (e) {
      _selectionErrorMessage = e.toString().replaceFirst('Exception: ', '');
      rethrow;
    } finally {
      _isSubmittingSelection = false;
      notifyListeners();
    }
  }
}
