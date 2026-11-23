import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/shared/profile_model.dart';
import '../../repositories/profile_repository.dart';
import '../../services/domestic/domestic_profile_service.dart';
import '../../services/domestic/domestic_settings_service.dart';
import '../../../shared/api/api_exception.dart';
import '../../../shared/utils/shared_preferences_helper.dart';

class ProfileProvider with ChangeNotifier {
  final ProfileRepository _profileRepository = ProfileRepository();
  final DomesticProfileService _domesticProfileService =
      DomesticProfileService();
  final DomesticSettingsService _domesticSettingsService =
      DomesticSettingsService();

  ProfileModel? _profile;
  ProfileModel? _domesticProfile;
  ProfileModel? _commercialProfile;
  bool _isLoading = false;
  bool _isUploadingLogo = false;
  double _uploadProgress = 0.0;
  String? _errorMessage;
  bool _isDomestic = false;
  Map<String, dynamic> _domesticSettings = {};

  bool get isDomestic => _isDomestic;
  Map<String, dynamic> get domesticSettings =>
      Map.unmodifiable(_domesticSettings);
  double get uploadProgress => _uploadProgress;

  void setDomestic(bool value) {
    if (_isDomestic != value) {
      _isDomestic = value;
      notifyListeners();
    }
  }

  Future<void> checkDomesticStatus() async {
    final isDom = await SharedPreferencesHelper.isDomesticUser();
    if (_isDomestic != isDom) {
      _isDomestic = isDom;
      notifyListeners();
    }
  }

  ProfileProvider() {
    checkDomesticStatus();
  }

  ProfileModel? get profile =>
      _isDomestic ? _domesticProfile : _commercialProfile;

  @visibleForTesting
  void setProfileForTesting(ProfileModel? p) {
    if (_isDomestic) {
      _domesticProfile = p;
    } else {
      _commercialProfile = p;
    }
    _profile = p;
    notifyListeners();
  }

  bool get isLoading => _isLoading;
  bool get isUploadingLogo => _isUploadingLogo;
  String? get errorMessage => _errorMessage;

  Future<void> fetchProfile({bool force = false}) async {
    await checkDomesticStatus();
    final currentProfile = _isDomestic ? _domesticProfile : _commercialProfile;
    if ((currentProfile != null && !force) || _isLoading) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (_isDomestic) {
        _domesticProfile = await _domesticProfileService.getProfile();
        _profile = _domesticProfile;
      } else {
        _commercialProfile = await _profileRepository.getProfile();
        _profile = _commercialProfile;
      }
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchDomesticProfile({bool force = false}) async {
    _isDomestic = true;
    return fetchProfile(force: force);
  }

  void clearProfile() {
    _profile = null;
    _domesticProfile = null;
    _commercialProfile = null;
    _isDomestic = false;
    _errorMessage = null;
    _domesticSettings.clear();
    notifyListeners();
  }

  Future<bool> updateDomesticProfile({
    String? fullName,
    String? email,
    String? phoneNumber,
    String? countryCode,
    String? mobileNumber,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final name = fullName ?? _profile?.fullName ?? '';
      final mail = email ?? _profile?.email ?? '';

      // Parse country code and mobile number
      String cCode = countryCode ?? '+44';
      String mNumber = mobileNumber ?? '';

      if (mNumber.isEmpty && phoneNumber != null && phoneNumber.isNotEmpty) {
        final clean = phoneNumber.trim();
        if (clean.startsWith('+')) {
          final spaceIdx = clean.indexOf(' ');
          if (spaceIdx != -1) {
            cCode = clean.substring(0, spaceIdx);
            mNumber = clean.substring(spaceIdx + 1).trim();
          } else {
            cCode = clean.length > 3 ? clean.substring(0, 3) : clean;
            mNumber = clean.length > 3 ? clean.substring(3).trim() : clean;
          }
        } else {
          mNumber = clean;
        }
      }

      if (name.isNotEmpty) {
        await SharedPreferencesHelper.saveUserName(name);
      }
      if (mail.isNotEmpty) {
        await SharedPreferencesHelper.saveUserEmail(mail);
      }

      try {
        final updated = await _domesticProfileService.updateProfile(
          fullName: name,
          email: mail,
          countryCode: cCode,
          mobileNumber: mNumber,
        );
        _domesticProfile = updated;
        _profile = updated;
      } on ApiException catch (e) {
        _errorMessage = e.message;
        _isLoading = false;
        notifyListeners();
        return false;
      } catch (e) {
        // Fallback update
        if (_domesticProfile != null) {
          _domesticProfile = _domesticProfile!.copyWith(
            fullName: name,
            email: mail,
            phoneNumber: '$cCode $mNumber'.trim(),
          );
        } else {
          _domesticProfile = ProfileModel(
            fullName: name,
            email: mail,
            phoneNumber: '$cCode $mNumber'.trim(),
            notificationPreferences: NotificationPreferences(),
          );
        }
        _profile = _domesticProfile;
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> uploadDomesticProfilePhoto(
    XFile imageFile, {
    void Function(double progress)? onProgress,
  }) async {
    if (_isUploadingLogo) return false;

    _isUploadingLogo = true;
    _uploadProgress = 0.0;
    _errorMessage = null;
    notifyListeners();

    try {
      final photoUrl = await _domesticProfileService.uploadProfilePhoto(
        imageFile,
        onSendProgress: (sent, total) {
          if (total > 0) {
            _uploadProgress = sent / total;
            onProgress?.call(_uploadProgress);
            notifyListeners();
          }
        },
      );

      if (photoUrl != null && photoUrl.isNotEmpty) {
        if (_domesticProfile != null) {
          _domesticProfile = _domesticProfile!.copyWith(companyLogo: photoUrl);
        }
        _profile = _domesticProfile;
        await fetchDomesticProfile(force: true);
        return true;
      }
      return false;
    } catch (e) {
      if (e is ApiException) {
        _errorMessage = e.message;
      } else {
        _errorMessage = e.toString();
      }
      return false;
    } finally {
      _isUploadingLogo = false;
      _uploadProgress = 0.0;
      notifyListeners();
    }
  }

  Future<bool> updateProfile({
    String? fullName,
    String? phoneNumber,
    String? companyName,
    String? businessCategory,
    String? address,
    String? city,
    String? state,
    String? country,
    String? pincode,
    String? designation,
    double? latitude,
    double? longitude,
    String? registrationNumber,
    String? industry,
    String? website,
    String? companyType,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final data = <String, dynamic>{};
      if (fullName != null) data['fullName'] = fullName;
      if (phoneNumber != null) data['phoneNumber'] = phoneNumber;
      if (companyName != null) data['companyName'] = companyName;
      if (businessCategory != null) data['businessCategory'] = businessCategory;
      if (address != null) data['address'] = address;
      if (city != null) data['city'] = city;
      if (state != null) data['state'] = state;
      if (country != null) data['country'] = country;
      if (pincode != null) data['pincode'] = pincode;
      if (designation != null) data['designation'] = designation;
      if (latitude != null) data['latitude'] = latitude;
      if (longitude != null) data['longitude'] = longitude;
      if (registrationNumber != null) {
        data['registrationNumber'] = registrationNumber;
      }
      if (industry != null) data['industry'] = industry;
      if (website != null) data['website'] = website;
      if (companyType != null) data['companyType'] = companyType;

      final response = await _profileRepository.updateProfile(data);
      if (response != null && response['data'] != null) {
        final currentLogo =
            _commercialProfile?.companyLogo ?? _profile?.companyLogo;
        _commercialProfile = ProfileModel.fromJson(response['data']);
        if (_commercialProfile?.companyLogo == null && currentLogo != null) {
          _commercialProfile = _commercialProfile!.copyWith(
            companyLogo: currentLogo,
          );
        }
        _commercialProfile = _commercialProfile!.copyWith(
          registrationNumber:
              registrationNumber ?? _commercialProfile!.registrationNumber,
          industry: industry ?? _commercialProfile!.industry,
          website: website ?? _commercialProfile!.website,
          companyType: companyType ?? _commercialProfile!.companyType,
        );
        _profile = _commercialProfile;
      } else {
        // If the backend doesn't return the full profile, fetch it again
        await fetchProfile(force: true);
        if (_commercialProfile != null) {
          _commercialProfile = _commercialProfile!.copyWith(
            registrationNumber:
                registrationNumber ?? _commercialProfile!.registrationNumber,
            industry: industry ?? _commercialProfile!.industry,
            website: website ?? _commercialProfile!.website,
            companyType: companyType ?? _commercialProfile!.companyType,
          );
          _profile = _commercialProfile;
        }
      }
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> uploadCompanyLogo(XFile imageFile) async {
    if (_isUploadingLogo) return false;

    _isUploadingLogo = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final bytes = await imageFile.readAsBytes();
      final multipartFile = MultipartFile.fromBytes(
        bytes,
        filename: imageFile.name,
      );

      final formData = FormData.fromMap({'image': multipartFile});

      final response = await _profileRepository.uploadCompanyLogo(formData);

      if (response != null &&
          response['data'] != null &&
          response['data']['companyLogo'] != null) {
        final uploadedLogo = response['data']['companyLogo'];
        debugPrint('UPLOAD RESPONSE COMPANY LOGO: $uploadedLogo');
        if (_commercialProfile != null) {
          _commercialProfile = _commercialProfile!.copyWith(
            companyLogo: uploadedLogo,
          );
        }
        if (_profile != null) {
          _profile = _profile!.copyWith(companyLogo: uploadedLogo);
        }
        _profile ??= _commercialProfile;
        debugPrint('PROFILE STATE COMPANY LOGO: ${_profile?.companyLogo}');
        return true;
      }
      return false;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isUploadingLogo = false;
      notifyListeners();
    }
  }

  Future<bool> removeCompanyLogo() async {
    if (_isUploadingLogo) return false;

    _isUploadingLogo = true;
    _errorMessage = null;
    notifyListeners();

    try {
      try {
        await _profileRepository.updateProfile({'companyLogo': ''});
      } catch (_) {
        // Backend might not support clearing companyLogo; handled locally
      }
      if (_commercialProfile != null) {
        _commercialProfile = _commercialProfile!.copyWith(companyLogo: '');
      }
      if (_profile != null) {
        _profile = _profile!.copyWith(companyLogo: '');
      }
      _profile ??= _commercialProfile;
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isUploadingLogo = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> fetchDomesticSettings() async {
    try {
      final settings = await _domesticSettingsService.getSettings();
      _domesticSettings = Map<String, dynamic>.from(settings);
      if (settings['languagePreference'] != null) {
        final lang = settings['languagePreference'].toString();
        await SharedPreferencesHelper.setAppLanguage(lang);
      }
      notifyListeners();
      return _domesticSettings;
    } catch (e) {
      debugPrint('[ProfileProvider] fetchDomesticSettings error: $e');
      return _domesticSettings;
    }
  }

  Future<bool> updateDomesticSettings({
    String? languagePreference,
    bool? pushNotifications,
    bool? bookingUpdates,
    bool? paymentUpdates,
    bool? emailNotifications,
    bool? promotionalNotifications,
    Map<String, dynamic>? notificationPreferences,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    // 1. Gather candidate settings from flat arguments and nested maps
    final candidateSettings = <String, dynamic>{};
    if (languagePreference != null && languagePreference.isNotEmpty) {
      candidateSettings['languagePreference'] = languagePreference;
    }
    if (pushNotifications != null) {
      candidateSettings['pushNotifications'] = pushNotifications;
    }
    if (bookingUpdates != null) {
      candidateSettings['bookingUpdates'] = bookingUpdates;
    }
    if (paymentUpdates != null) {
      candidateSettings['paymentUpdates'] = paymentUpdates;
    }
    if (emailNotifications != null) {
      candidateSettings['emailNotifications'] = emailNotifications;
    }
    if (promotionalNotifications != null) {
      candidateSettings['promotionalNotifications'] = promotionalNotifications;
    }

    if (notificationPreferences != null) {
      for (final key in [
        'pushNotifications',
        'bookingUpdates',
        'paymentUpdates',
        'emailNotifications',
        'promotionalNotifications',
        'languagePreference',
      ]) {
        if (notificationPreferences.containsKey(key) &&
            notificationPreferences[key] != null) {
          candidateSettings[key] = notificationPreferences[key];
        }
      }
    }

    // 2. Transmit ONLY settings that have actually changed compared to current state
    final changedPayload = <String, dynamic>{};
    candidateSettings.forEach((key, value) {
      if (!_domesticSettings.containsKey(key) ||
          _domesticSettings[key] != value) {
        changedPayload[key] = value;
      }
    });

    if (changedPayload.isEmpty) {
      _isLoading = false;
      notifyListeners();
      return true;
    }

    try {
      final updated = await _domesticSettingsService.updateSettings(
        changedPayload,
      );
      _domesticSettings.addAll(candidateSettings);
      if (updated.isNotEmpty) {
        _domesticSettings.addAll(updated);
      }
      if (candidateSettings.containsKey('languagePreference')) {
        await SharedPreferencesHelper.setAppLanguage(
          candidateSettings['languagePreference'].toString(),
        );
      }
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e is ApiException ? e.message : e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateNotificationSettings({
    required bool bookingUpdates,
    required bool paymentUpdates,
    required bool emailNotifications,
    required bool promotionalNotifications,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final data = <String, dynamic>{
        'bookingUpdates': bookingUpdates,
        'paymentUpdates': paymentUpdates,
        'emailNotifications': emailNotifications,
        'promotionalNotifications': promotionalNotifications,
      };

      final response = await _profileRepository.updateNotificationSettings(
        data,
      );
      if (response != null &&
          response['data'] != null &&
          response['data']['notificationPreferences'] != null) {
        final updatedPreferences = NotificationPreferences.fromJson(
          response['data']['notificationPreferences'],
        );
        if (_commercialProfile != null) {
          _commercialProfile = _commercialProfile!.copyWith(
            notificationPreferences: updatedPreferences,
          );
        }
        if (_profile != null) {
          _profile = _profile!.copyWith(
            notificationPreferences: updatedPreferences,
          );
        }
        _profile ??= _commercialProfile;
        return true;
      }
      return false;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final data = {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
        'confirmPassword': confirmPassword,
      };

      await _profileRepository.changePassword(data);
      return null; // success
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        return 'Current password is incorrect.';
      } else if (e.statusCode == 400) {
        return 'New password and confirm password do not match.';
      }
      return e.message;
    } catch (e) {
      return e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
