import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../requester/utils/recent_service_storage.dart';

class SharedPreferencesHelper {
  static const String _tokenKey = 'fixora_requester_token';
  static const String _userKey = 'auth_user';
  static const String _onboardingKey = 'onboarding_completed';
  static const String _isLoggedInKey = 'is_logged_in';
  static const String _loginTypeKey = 'login_type';
  static const String _userNameKey = 'user_name';
  static const String _userEmailKey = 'user_email';
  static const String _profilePhotoKey = 'profile_photo';
  static const String _workspaceReadyShownKey = 'workspace_ready_shown';
  static const String _userRoleKey = 'user_role';
  static const String _onboardingIdKey = 'onboarding_id';
  static const String _landlordEmailKey = 'landlord_email';
  static const String _accountTypeKey = 'account_type';
  static const String _propertiesKey = 'domestic_properties';
  static const String _biometricEnabledKey = 'biometric_enabled';
  static const String _appLanguageKey = 'app_language';
  static const String _fingerprintEnabledKey = 'fingerprint_enabled';
  static const String _faceAuthEnabledKey = 'face_auth_enabled';
  static const String _serviceRequestUpdatesKey =
      'notif_service_request_updates';
  static const String _estimateNotificationsKey =
      'notif_estimate_notifications';
  static const String _invoiceNotificationsKey = 'notif_invoice_notifications';
  static const String _providerUpdatesKey = 'notif_provider_updates';
  static const String _bookmarkedProposalsKey = 'bookmarked_proposals';
  static const String _isProviderDemoSessionKey = 'is_provider_demo_session';
  static const String _providerContactPersonKey = 'provider_contact_person';
  static const String _providerPhoneKey = 'provider_phone';
  static const String _providerCompanyInfoKey = 'provider_company_info';
  static const String _providerServicesCoverageKey =
      'provider_services_coverage';
  static const String _providerBankDetailsKey = 'provider_bank_details';
  static const String _providerPayoutNotificationsKey =
      'provider_payout_notifications';
  static const String providerJobRequestNotifsKey =
      'provider_notif_job_requests';
  static const String providerJobUpdatesNotifsKey =
      'provider_notif_job_updates';
  static const String providerPaymentNotifsKey =
      'provider_notif_payment';
  static const String providerEmailNotifsKey =
      'provider_notif_email';
  static const String providerPushNotifsKey =
      'provider_notif_push';
  static const String providerLanguageKey =
      'provider_pref_language';
  static const String providerCurrencyKey =
      'provider_pref_currency';
  static const String providerTimezoneKey =
      'provider_pref_timezone';
  static const String providerDateFormatKey =
      'provider_pref_date_format';
  static const String _providerVerificationDraftKey =
      'provider_verification_draft';

  // Onboarding Session
  static Future<bool> saveOnboardingId(String id) async {
    final prefs = await SharedPreferences.getInstance();
    return await prefs.setString(_onboardingIdKey, id);
  }

  static Future<String?> getOnboardingId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_onboardingIdKey);
  }

  static Future<bool> clearOnboardingId() async {
    final prefs = await SharedPreferences.getInstance();
    return await prefs.remove(_onboardingIdKey);
  }

  static Future<bool> saveLandlordEmail(String email) async {
    final prefs = await SharedPreferences.getInstance();
    return await prefs.setString(_landlordEmailKey, email);
  }

  static Future<String?> getLandlordEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_landlordEmailKey);
  }

  static Future<bool> clearLandlordEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return await prefs.remove(_landlordEmailKey);
  }

  // Save Token
  static Future<bool> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    return await prefs.setString(_tokenKey, token);
  }

  // User Role
  static Future<bool> saveUserRole(String role) async {
    final prefs = await SharedPreferences.getInstance();
    return await prefs.setString(_userRoleKey, role);
  }

  static Future<String?> getUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userRoleKey);
  }

  // Get Token
  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey) ?? prefs.getString('auth_token');
  }

  // Remove Token (Logout)
  static Future<bool> removeToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_isLoggedInKey);
    await prefs.remove(_loginTypeKey);
    await prefs.remove(_userNameKey);
    await prefs.remove(_userEmailKey);
    await prefs.remove(_profilePhotoKey);
    await prefs.remove(_userKey);
    await prefs.remove(_userRoleKey);
    await prefs.remove(_accountTypeKey);
    await prefs.remove(_propertiesKey);
    await prefs.remove('auth_token');
    await RecentServiceStorage.clearRecentServices();
    return await prefs.remove(_tokenKey);
  }

  // Optional: Save basic user info as JSON string if needed
  static Future<bool> saveUserInfo(String userInfo) async {
    final prefs = await SharedPreferences.getInstance();
    return await prefs.setString(_userKey, userInfo);
  }

  static Future<String?> getUserInfo() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userKey);
  }

  static Future<bool> saveUserName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    return await prefs.setString(_userNameKey, name);
  }

  static Future<String?> getUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userNameKey);
  }

  static Future<bool> saveUserEmail(String email) async {
    final prefs = await SharedPreferences.getInstance();
    return await prefs.setString(_userEmailKey, email);
  }

  static Future<String?> getUserEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userEmailKey);
  }

  // Set Onboarding Completed
  static Future<bool> setOnboardingCompleted(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    return await prefs.setBool(_onboardingKey, value);
  }

  // Get Onboarding Completed
  static Future<bool> getOnboardingCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_onboardingKey) ?? false;
  }

  // Save Google Session
  static Future<void> saveGoogleSession({
    required String uid,
    required String name,
    required String email,
    String? photo,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_isLoggedInKey, true);
    await prefs.setString(_loginTypeKey, 'google');
    await prefs.setString(_userKey, uid);
    await prefs.setString(_userNameKey, name);
    await prefs.setString(_userEmailKey, email);
    if (photo != null) {
      await prefs.setString(_profilePhotoKey, photo);
    }
  }

  static Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_isLoggedInKey) ?? false;
  }

  // Workspace Ready Shown Flag
  static Future<bool> setWorkspaceReadyShown(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    return await prefs.setBool(_workspaceReadyShownKey, value);
  }

  static Future<bool> getWorkspaceReadyShown() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_workspaceReadyShownKey) ?? false;
  }

  // Account Type Management
  static Future<bool> saveAccountType(String accountType) async {
    final prefs = await SharedPreferences.getInstance();
    return await prefs.setString(_accountTypeKey, accountType);
  }

  static Future<String?> getAccountType() async {
    final prefs = await SharedPreferences.getInstance();
    final direct = prefs.getString(_accountTypeKey);
    if (direct != null && direct.isNotEmpty) return direct;

    final userJsonStr = prefs.getString(_userKey);
    if (userJsonStr != null && userJsonStr.isNotEmpty) {
      try {
        final decoded = jsonDecode(userJsonStr);
        if (decoded is Map<String, dynamic>) {
          final type =
              decoded['accountType'] ??
              decoded['type'] ??
              decoded['requesterPropertyType'];
          if (type != null) return type.toString();
        }
      } catch (_) {}
    }
    return null;
  }

  static Future<bool> isDomesticUser() async {
    final type = await getAccountType();
    if (type == null) return false;
    final lower = type.trim().toLowerCase();
    return lower == 'home' || lower == 'domestic';
  }

  // Properties Local Store
  static Future<bool> savePropertiesJson(String jsonStr) async {
    final prefs = await SharedPreferences.getInstance();
    return await prefs.setString(_propertiesKey, jsonStr);
  }

  static Future<String?> getPropertiesJson() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_propertiesKey);
  }

  // Biometric Preferences
  static Future<bool> setBiometricEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    return await prefs.setBool(_biometricEnabledKey, enabled);
  }

  static Future<bool> isBiometricEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_biometricEnabledKey) ?? false;
  }

  static Future<bool> setFingerprintEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    return await prefs.setBool(_fingerprintEnabledKey, enabled);
  }

  static Future<bool> isFingerprintEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_fingerprintEnabledKey) ?? true;
  }

  static Future<bool> setFaceAuthEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    return await prefs.setBool(_faceAuthEnabledKey, enabled);
  }

  static Future<bool> isFaceAuthEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_faceAuthEnabledKey) ?? false;
  }

  // Extended Notification Settings
  static Future<bool> setServiceRequestUpdates(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    return await prefs.setBool(_serviceRequestUpdatesKey, enabled);
  }

  static Future<bool> getServiceRequestUpdates() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_serviceRequestUpdatesKey) ?? true;
  }

  static Future<bool> setEstimateNotifications(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    return await prefs.setBool(_estimateNotificationsKey, enabled);
  }

  static Future<bool> getEstimateNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_estimateNotificationsKey) ?? true;
  }

  static Future<bool> setInvoiceNotifications(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    return await prefs.setBool(_invoiceNotificationsKey, enabled);
  }

  static Future<bool> getInvoiceNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_invoiceNotificationsKey) ?? true;
  }

  static Future<bool> setProviderUpdates(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    return await prefs.setBool(_providerUpdatesKey, enabled);
  }

  static Future<bool> getProviderUpdates() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_providerUpdatesKey) ?? true;
  }

  // App Language
  static Future<bool> setAppLanguage(String language) async {
    final prefs = await SharedPreferences.getInstance();
    return await prefs.setString(_appLanguageKey, language);
  }

  static Future<String> getAppLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_appLanguageKey) ?? 'English';
  }

  // Proposal Bookmarks
  static Future<bool> isProposalBookmarked(String proposalId) async {
    if (proposalId.isEmpty) return false;
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_bookmarkedProposalsKey) ?? [];
    return list.contains(proposalId);
  }

  static Future<bool> toggleProposalBookmark(String proposalId) async {
    if (proposalId.isEmpty) return false;
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_bookmarkedProposalsKey) ?? [];
    bool isBookmarked;
    if (list.contains(proposalId)) {
      list.remove(proposalId);
      isBookmarked = false;
    } else {
      list.add(proposalId);
      isBookmarked = true;
    }
    await prefs.setStringList(_bookmarkedProposalsKey, list);
    return isBookmarked;
  }

  static Future<List<String>> getBookmarkedProposals() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_bookmarkedProposalsKey) ?? [];
  }

  // Provider Temporary / Demo Mode Session
  static Future<bool> isProviderDemoSession() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_isProviderDemoSessionKey) ?? false;
  }

  static Future<void> saveProviderDemoSession({
    String email = 'contact@versalcare.com',
    String companyName = 'Versal Care Solutions',
    String contactPerson = 'Alex Thompson',
    String phone = '+44 20 7123 4567',
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_isProviderDemoSessionKey, true);
    await prefs.setString(_userRoleKey, 'provider');
    await prefs.setString(_accountTypeKey, 'Provider');
    await prefs.setString(_userNameKey, companyName);
    await prefs.setString(_userEmailKey, email);
    await prefs.setString(_providerContactPersonKey, contactPerson);
    await prefs.setString(_providerPhoneKey, phone);
  }

  static Future<String?> getProviderContactPerson() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_providerContactPersonKey);
  }

  static Future<String?> getProviderPhone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_providerPhoneKey);
  }

  static Future<bool> saveProviderCompanyInfo(Map<String, dynamic> info) async {
    final prefs = await SharedPreferences.getInstance();
    return await prefs.setString(_providerCompanyInfoKey, jsonEncode(info));
  }

  static Future<Map<String, dynamic>?> getProviderCompanyInfo() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_providerCompanyInfoKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {}
    return null;
  }

  static Future<bool> saveProviderServicesCoverage(
      Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    return await prefs.setString(
        _providerServicesCoverageKey, jsonEncode(data));
  }

  static Future<Map<String, dynamic>?> getProviderServicesCoverage() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_providerServicesCoverageKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {}
    return null;
  }

  // ── PROVIDER BANK & PAYOUT SETTINGS ──
  static Future<bool> saveProviderBankDetails(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    return await prefs.setString(_providerBankDetailsKey, jsonEncode(data));
  }

  static Future<Map<String, dynamic>?> getProviderBankDetails() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_providerBankDetailsKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {}
    return null;
  }

  static Future<bool> saveProviderPayoutNotifications(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    return await prefs.setBool(_providerPayoutNotificationsKey, enabled);
  }

  static Future<bool> getProviderPayoutNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_providerPayoutNotificationsKey) ?? true;
  }

  // ── PROVIDER GENERAL SETTINGS & NOTIFICATIONS ──
  static Future<bool> saveProviderNotificationSetting(
      String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    return await prefs.setBool(key, value);
  }

  static Future<bool> getProviderNotificationSetting(String key,
      {bool defaultValue = true}) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(key) ?? defaultValue;
  }

  static Future<bool> saveProviderAppPreference(
      String key, String value) async {
    final prefs = await SharedPreferences.getInstance();
    return await prefs.setString(key, value);
  }

  static Future<String> getProviderAppPreference(String key,
      {required String defaultValue}) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(key) ?? defaultValue;
  }

  // ── PROVIDER DOCUMENT VERIFICATION DRAFT ──
  static Future<bool> saveProviderVerificationDraft(Map<String, dynamic> draft) async {
    final prefs = await SharedPreferences.getInstance();
    return await prefs.setString(_providerVerificationDraftKey, jsonEncode(draft));
  }

  static Future<Map<String, dynamic>?> getProviderVerificationDraft() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_providerVerificationDraftKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {}
    return null;
  }

  static Future<bool> clearProviderVerificationDraft() async {
    final prefs = await SharedPreferences.getInstance();
    return await prefs.remove(_providerVerificationDraftKey);
  }

  static Future<void> clearProviderDemoSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_isProviderDemoSessionKey);
    await prefs.remove(_providerCompanyInfoKey);
    await prefs.remove(_providerServicesCoverageKey);
    await prefs.remove(_providerBankDetailsKey);
    await prefs.remove(_providerPayoutNotificationsKey);
    await prefs.remove(_providerVerificationDraftKey);
    await prefs.remove(providerJobRequestNotifsKey);
    await prefs.remove(providerJobUpdatesNotifsKey);
    await prefs.remove(providerPaymentNotifsKey);
    await prefs.remove(providerEmailNotifsKey);
    await prefs.remove(providerPushNotifsKey);
    await prefs.remove(providerLanguageKey);
    await prefs.remove(providerCurrencyKey);
    await prefs.remove(providerTimezoneKey);
    await prefs.remove(providerDateFormatKey);
    final role = prefs.getString(_userRoleKey);
    if (role == 'provider') {
      await prefs.remove(_userRoleKey);
      await prefs.remove(_accountTypeKey);
      await prefs.remove(_userNameKey);
      await prefs.remove(_userEmailKey);
      await prefs.remove(_providerContactPersonKey);
      await prefs.remove(_providerPhoneKey);
    }
  }
}
