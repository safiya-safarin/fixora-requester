import '../models/quotation_model.dart';
import '../../shared/api/api_client.dart';

class QuotationService {
  final ApiClient _apiClient;

  QuotationService(this._apiClient);

  ApiClient get apiClient => _apiClient;

  Future<List<QuotationModel>> getQuotations() async {
    // Simulate API delay
    await Future.delayed(const Duration(seconds: 1));

    // Dummy Data matching Figma
    return [
      QuotationModel(
        id: 'q1',
        providerName: 'ABC Facility Services',
        providerLogoUrl:
            'https://ui-avatars.com/api/?name=ABC+Facility+Services&background=0F766E&color=fff',
        rating: 4.8,
        reviewsCount: 6,
        experienceYears: 12,
        isInsuranceVerified: true,
        responseTime: '2 Hours',
        estimatedStart: 'Tomorrow',
        warranty: '12 Months',
        totalPrice: 1750.0,
        isAiRecommended: true,
        isOnline: true,
      ),
      QuotationModel(
        id: 'q2',
        providerName: 'Elite Deep Cleaners',
        providerLogoUrl:
            'https://ui-avatars.com/api/?name=Elite+Deep+Cleaners&background=3b82f6&color=fff',
        rating: 4.5,
        reviewsCount: 24,
        experienceYears: 5,
        isInsuranceVerified: false,
        responseTime: '4 Hours',
        estimatedStart: 'In 3 Days',
        warranty: 'None',
        totalPrice: 1200.0,
        isAiRecommended: false,
        isOnline: false,
      ),
    ];
  }
}
