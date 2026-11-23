import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import '../../../shared/api/api_client.dart';
import '../../../shared/api/api_exception.dart';
import '../../constants/domestic_api_list.dart';
import '../../models/shared/profile_model.dart';

class DomesticProfileService {
  final ApiClient _apiClient;

  DomesticProfileService([ApiClient? apiClient])
    : _apiClient = apiClient ?? ApiClient();

  Future<ProfileModel> getProfile() async {
    try {
      final response = await _apiClient.get(DomesticApiList.profile);

      if (response != null) {
        final Map<String, dynamic> data;
        if (response is Map<String, dynamic>) {
          if (response['data'] is Map<String, dynamic>) {
            data = Map<String, dynamic>.from(response['data'] as Map);
          } else if (response['profile'] is Map<String, dynamic>) {
            data = Map<String, dynamic>.from(response['profile'] as Map);
          } else if (response['user'] is Map<String, dynamic>) {
            data = Map<String, dynamic>.from(response['user'] as Map);
          } else {
            data = Map<String, dynamic>.from(response);
          }
        } else {
          throw ApiException('Invalid profile response format');
        }

        // Normalize domestic fields to ProfileModel schema
        final String fullName = (data['fullName'] ?? data['name'] ?? '')
            .toString();
        final String email = (data['email'] ?? '').toString();

        final String countryCode = (data['countryCode'] ?? '').toString();
        final String mobileNumber =
            (data['mobileNumber'] ?? data['phoneNumber'] ?? data['phone'] ?? '')
                .toString();

        String combinedPhone = mobileNumber;
        if (countryCode.isNotEmpty && !mobileNumber.startsWith(countryCode)) {
          combinedPhone = '$countryCode $mobileNumber'.trim();
        }

        final String? photoUrl =
            (data['profileImage'] ??
                    data['photo'] ??
                    data['image'] ??
                    data['avatar'] ??
                    data['companyLogo'])
                ?.toString();

        return ProfileModel(
          userId: data['id']?.toString() ?? data['_id']?.toString(),
          fullName: fullName.isNotEmpty ? fullName : null,
          email: email.isNotEmpty ? email : null,
          phoneNumber: combinedPhone.isNotEmpty ? combinedPhone : null,
          companyLogo: photoUrl,
          country: data['country']?.toString() ?? countryCode,
          notificationPreferences: NotificationPreferences(),
        );
      }
      throw ApiException('Empty profile response from server');
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Failed to load domestic profile: $e');
    }
  }

  Future<ProfileModel> updateProfile({
    required String fullName,
    required String email,
    required String countryCode,
    required String mobileNumber,
  }) async {
    final payload = {
      'fullName': fullName.trim(),
      'email': email.trim(),
      'countryCode': countryCode.trim(),
      'mobileNumber': mobileNumber.trim(),
    };

    try {
      final response = await _apiClient.put(
        DomesticApiList.profile,
        data: payload,
      );

      if (response != null && response is Map<String, dynamic>) {
        if (response['success'] == false && response['message'] != null) {
          throw ApiException(response['message'].toString());
        }
        final Map<String, dynamic>? data =
            response['data'] is Map<String, dynamic>
            ? response['data'] as Map<String, dynamic>
            : (response['profile'] is Map<String, dynamic>
                  ? response['profile'] as Map<String, dynamic>
                  : null);
        if (data != null && data.isNotEmpty) {
          final String resName = (data['fullName'] ?? data['name'] ?? fullName)
              .toString();
          final String resEmail = (data['email'] ?? email).toString();
          final String resCCode = (data['countryCode'] ?? countryCode)
              .toString();
          final String resMob = (data['mobileNumber'] ?? mobileNumber)
              .toString();
          return ProfileModel(
            userId: data['id']?.toString() ?? data['_id']?.toString(),
            fullName: resName,
            email: resEmail,
            phoneNumber: '$resCCode $resMob'.trim(),
            companyLogo: (data['profileImage'] ?? data['photo'])?.toString(),
            notificationPreferences: NotificationPreferences(),
          );
        }
      }

      // Re-fetch or synthesize updated profile
      try {
        return await getProfile();
      } catch (_) {
        return ProfileModel(
          fullName: fullName,
          email: email,
          phoneNumber: '$countryCode $mobileNumber'.trim(),
          notificationPreferences: NotificationPreferences(),
        );
      }
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Failed to update domestic profile: $e');
    }
  }

  Future<String?> uploadProfilePhoto(
    XFile imageFile, {
    ProgressCallback? onSendProgress,
  }) async {
    // Validate file extension
    final ext = imageFile.name.split('.').last.toLowerCase();
    const validExtensions = ['jpg', 'jpeg', 'png', 'webp', 'gif'];
    if (!validExtensions.contains(ext)) {
      throw ApiException(
        'Unsupported image format. Allowed formats: JPG, PNG, WEBP, and GIF.',
      );
    }

    try {
      final bytes = await imageFile.readAsBytes();
      final multipartFile = MultipartFile.fromBytes(
        bytes,
        filename: imageFile.name,
      );

      final formData = FormData.fromMap({'image': multipartFile});

      final response = await _apiClient.post(
        DomesticApiList.uploadPhoto,
        data: formData,
        onSendProgress: onSendProgress,
      );

      if (response != null && response is Map<String, dynamic>) {
        if (response['success'] == false && response['message'] != null) {
          throw ApiException(response['message'].toString());
        }

        final data = response['data'] is Map<String, dynamic>
            ? response['data'] as Map<String, dynamic>
            : response;

        final photoUrl =
            (data['profileImage'] ??
                    data['photo'] ??
                    data['image'] ??
                    data['url'] ??
                    data['avatar'] ??
                    data['companyLogo'])
                ?.toString();

        return photoUrl;
      }
      return null;
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Photo upload failed: $e');
    }
  }
}
