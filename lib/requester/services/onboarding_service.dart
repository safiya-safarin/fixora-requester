import '../../shared/api/api_client.dart';
import '../../shared/api/api_exception.dart';
import '../../shared/constants/api_list.dart';
import '../models/onboarding_models.dart';

class OnboardingService {
  final ApiClient _apiClient;

  OnboardingService([ApiClient? apiClient])
    : _apiClient = apiClient ?? ApiClient();

  Future<OnboardingResponse> selectAccount(
    AccountSelectionRequest request,
  ) async {
    try {
      final responseData = await _apiClient.post(
        ApiList.accountSelectionApi,
        data: request.toJson(),
      );
      final response = OnboardingResponse.fromJson(responseData);
      if (!response.success) {
        throw ApiException(
          response.message.isNotEmpty
              ? response.message
              : 'Failed to save account selection.',
        );
      }
      return response;
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Failed to save account selection: $e');
    }
  }

  Future<OnboardingResponse> updatePropertyOwnership(
    String onboardingId,
    PropertyOwnershipRequest request,
  ) async {
    if (onboardingId.trim().isEmpty) {
      throw ApiException('Invalid onboarding session identifier.');
    }
    try {
      final responseData = await _apiClient.put(
        ApiList.propertyOwnershipApi(onboardingId),
        data: request.toJson(),
      );
      final response = OnboardingResponse.fromJson(responseData);
      if (!response.success) {
        throw ApiException(
          response.message.isNotEmpty
              ? response.message
              : 'Failed to save property ownership.',
        );
      }
      return response;
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Failed to save property ownership: $e');
    }
  }
}
