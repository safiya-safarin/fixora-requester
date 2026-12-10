class ApiList {
  // AWS backend (the old Render host no longer resolves).
  static const String baseUrl = 'https://fixora-api.versalaxis.com';

  // Auth Endpoints
  static const String loginApi = '$baseUrl/api/auth/login';
  static const String signupApi = '$baseUrl/api/auth/signup';
  static const String homeSignupApi = '$baseUrl/api/auth/home-signup';
  static const String providerLoginApi = '$baseUrl/api/provider/login';
  static const String providerSignupApi = '$baseUrl/api/provider/signup';

  // Onboarding Endpoints
  static const String accountSelectionApi =
      '$baseUrl/api/onboarding/account-selection';
  static String propertyOwnershipApi(String onboardingId) =>
      '$baseUrl/api/onboarding/$onboardingId/property-ownership';

  // Category Endpoints
  static const String categoriesApi = '$baseUrl/api/categories';

  // Quick Fix Endpoints
  static const String quickFixServicesApi = '$baseUrl/api/quick-fix-services';
  static const String quickFixSelectionApi = '$baseUrl/api/quick-fix-services/selection';

  // Project Request Endpoints
  static const String projectRequestApi = '$baseUrl/api/project-request';
  static String projectRequestDetailsApi(String id) => '$projectRequestApi/$id';
  static const String myProjectRequestsApi = '$projectRequestApi/my-requests';
  static String updateServiceLocationApi(String projectRequestId) =>
      '$projectRequestApi/$projectRequestId/location';
  static String updateScheduleApi(String projectRequestId) =>
      '$projectRequestApi/$projectRequestId/schedule';
  static String uploadAttachmentsApi(String projectRequestId) =>
      '$projectRequestApi/$projectRequestId/attachments';
  static String submitProjectApi(String projectRequestId) =>
      '$projectRequestApi/$projectRequestId/submit';
  static String visitingScheduleApi(String projectRequestId) =>
      '$projectRequestApi/$projectRequestId/visiting-schedule';

  // RFQs
  static const String requesterRfqsApi = '$baseUrl/api/requester/rfqs';
  static String requesterRfqDetailsApi(String rfqId) => '$requesterRfqsApi/$rfqId';
  static String acceptRequesterRfqApi(String rfqId) => '$requesterRfqsApi/$rfqId/accept';
  static String rejectRequesterRfqApi(String rfqId) => '$requesterRfqsApi/$rfqId/reject';

  // Profile
  static const String profileApi = '$baseUrl/api/profile';
  static const String uploadProfileImageApi = '$baseUrl/api/profile/upload-image';
  static const String notificationSettingsApi = '$baseUrl/api/profile/notification-settings';
  static const String changePasswordApi = '$baseUrl/api/profile/change-password';

  // Notifications
  static const String notificationsApi = '$baseUrl/api/notifications';
  static String markNotificationAsReadApi(String notificationId) =>
      '$notificationsApi/$notificationId/read';
  static const String markAllNotificationsAsReadApi =
      '$notificationsApi/read-all';
  static const String fcmTokenApi = '$baseUrl/api/notifications/fcm-token';
  static const String registerFcmTokenApi =
      '$baseUrl/api/notifications/register-token';
}
