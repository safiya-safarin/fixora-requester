import '../models/proposal_detail_model.dart';
import '../../shared/api/api_client.dart';
import '../../shared/constants/api_list.dart';

class ProposalDetailService {
  final ApiClient _apiClient;

  ProposalDetailService(this._apiClient);

  Future<ProposalDetailModel> getProposalDetail(String quotationId) async {
    // Simulate network delay
    await Future.delayed(const Duration(seconds: 1));

    // Return dummy data based on Figma
    return ProposalDetailModel(
      id: quotationId,
      rfqId: quotationId, // Mocking rfqId as quotationId
      status: 'Open',
      providerName: 'ABC Facility Services',
      providerLogoUrl:
          'https://ui-avatars.com/api/?name=ABC+Facility+Services&background=0F766E&color=fff',
      isVerified: true,
      rating: 4.8,
      reviewsCount: 124,
      experienceYears: 12,
      isInsured: true,
      responseTime: '2h Avg.',
      serviceType: 'Office Deep Cleaning',
      location: '',
      startDate: '02 Aug\n2026',
      duration: '3 Days',
      terms: 'Fixed Price',
      completedProjects: 250,
      scopeOfWork: [
        'Deep floor scrubbing & polishing',
        'Steam carpet cleaning (HEPA filtration)',
        'Sanitization of all high-touch surfaces',
        'Internal glass & partition cleaning',
        'Eco-friendly waste removal',
      ],
      includedServices: [
        'Professional Labour',
        'Equipment',
        'Cleaning Agents',
        'Safety Gear',
      ],
      labourCost: 1800.00,
      materialsCost: 300.00,
      serviceCharge: 100.00,
      totalAmount: 1750.00,
      achievementBadge: '15 × 14.25',
    );
  }

  Future<void> acceptRfq(String rfqId) async {
    await _apiClient.put(ApiList.acceptRequesterRfqApi(rfqId));
  }

  Future<void> rejectRfq(String rfqId, {String? rejectionReason}) async {
    final body = (rejectionReason != null && rejectionReason.trim().isNotEmpty)
        ? {'rejectionReason': rejectionReason.trim()}
        : null;
    await _apiClient.put(ApiList.rejectRequesterRfqApi(rfqId), data: body);
  }
}
