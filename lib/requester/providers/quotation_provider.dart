import 'package:flutter/foundation.dart';
import '../models/quotation_model.dart';
import '../repositories/quotation_repository.dart';

class QuotationProvider with ChangeNotifier {
  final QuotationRepository _repository;

  QuotationProvider(this._repository);

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  List<QuotationModel> _quotations = [];
  List<QuotationModel> get quotations => _quotations;

  final List<String> _comparedQuotationIds = [];
  List<String> get comparedQuotationIds => _comparedQuotationIds;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  Future<void> fetchQuotations() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _quotations = await _repository.getQuotations();
    } catch (e) {
      _errorMessage = 'Failed to load quotations.';
      _quotations = [];
    }

    _isLoading = false;
    notifyListeners();
  }

  String? toggleCompare(String quotationId) {
    if (_comparedQuotationIds.contains(quotationId)) {
      _comparedQuotationIds.remove(quotationId);
      notifyListeners();
      return null;
    } else {
      if (_comparedQuotationIds.length >= 3) {
        return 'You can compare up to 3 quotations.';
      }
      _comparedQuotationIds.add(quotationId);
      notifyListeners();
      return null;
    }
  }
}
