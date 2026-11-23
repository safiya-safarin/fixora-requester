import '../models/quotation_model.dart';
import '../services/quotation_service.dart';

class QuotationRepository {
  final QuotationService _service;

  QuotationRepository(this._service);

  Future<List<QuotationModel>> getQuotations() async {
    return await _service.getQuotations();
  }
}
