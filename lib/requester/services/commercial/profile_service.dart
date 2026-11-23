import '../../models/shared/profile_model.dart';
import '../../../shared/api/api_client.dart';
import '../../../shared/constants/api_list.dart';

class ProfileService {
  final ApiClient _apiClient;

  ProfileService(this._apiClient);

  Future<ProfileModel> getProfile() async {
    final response = await _apiClient.get(ApiList.profileApi);

    if (response != null && response['success'] == true) {
      return ProfileModel.fromJson(response['data']);
    } else {
      throw Exception(response?['message'] ?? 'Failed to load profile');
    }
  }

  Future<dynamic> updateProfile(Map<String, dynamic> data) async {
    final response = await _apiClient.put(ApiList.profileApi, data: data);

    if (response != null && response['success'] == true) {
      return response;
    } else {
      throw Exception(response?['message'] ?? 'Failed to update profile');
    }
  }

  Future<dynamic> uploadCompanyLogo(dynamic formData) async {
    final response = await _apiClient.post(
      ApiList.uploadProfileImageApi,
      data: formData,
    );
    if (response != null && response['success'] == true) {
      return response;
    } else {
      throw Exception(response?['message'] ?? 'Failed to upload image');
    }
  }

  Future<dynamic> updateNotificationSettings(Map<String, dynamic> data) async {
    final response = await _apiClient.put(
      ApiList.notificationSettingsApi,
      data: data,
    );

    if (response != null && response['success'] == true) {
      return response;
    } else {
      throw Exception(
        response?['message'] ?? 'Failed to update notification settings',
      );
    }
  }

  Future<dynamic> changePassword(Map<String, dynamic> data) async {
    final response = await _apiClient.put(
      ApiList.changePasswordApi,
      data: data,
    );

    if (response != null && response['success'] == true) {
      return response;
    } else {
      throw Exception(response?['message'] ?? 'Failed to change password');
    }
  }
}
