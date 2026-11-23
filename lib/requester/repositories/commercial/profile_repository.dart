import '../../models/shared/profile_model.dart';
import '../../services/commercial/profile_service.dart';
import '../../../shared/api/api_client.dart';

class ProfileRepository {
  final ProfileService _profileService = ProfileService(ApiClient());

  ProfileRepository();

  Future<ProfileModel> getProfile() async {
    return await _profileService.getProfile();
  }

  Future<dynamic> updateProfile(Map<String, dynamic> data) async {
    return await _profileService.updateProfile(data);
  }

  Future<dynamic> uploadCompanyLogo(dynamic formData) async {
    return await _profileService.uploadCompanyLogo(formData);
  }

  Future<dynamic> updateNotificationSettings(Map<String, dynamic> data) async {
    return await _profileService.updateNotificationSettings(data);
  }

  Future<dynamic> changePassword(Map<String, dynamic> data) async {
    return await _profileService.changePassword(data);
  }
}
