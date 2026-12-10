import 'dart:io';

import 'package:flutter/foundation.dart';
import '../api/api_client.dart';
import '../constants/api_list.dart';
import '../../requester/constants/domestic_api_list.dart';

class NotificationRepository {
  final ApiClient _apiClient;

  NotificationRepository(this._apiClient);

  Future<dynamic> fetchNotifications({int page = 1, int limit = 50}) async {
    final response = await _apiClient.get(
      ApiList.notificationsApi,
      queryParameters: {'page': page, 'limit': limit},
    );
    return response;
  }

  Future<dynamic> markNotificationAsRead(String notificationId) async {
    final response = await _apiClient.put(
      ApiList.markNotificationAsReadApi(notificationId),
    );
    return response;
  }

  Future<dynamic> markAllNotificationsAsRead() async {
    final response = await _apiClient.put(
      ApiList.markAllNotificationsAsReadApi,
    );
    return response;
  }

  // --- Domestic (Home) Notification Endpoints ---

  Future<dynamic> fetchDomesticNotifications({
    int page = 1,
    int limit = 20,
  }) async {
    final response = await _apiClient.get(
      DomesticApiList.notifications,
      queryParameters: {'page': page, 'limit': limit},
    );
    return response;
  }

  Future<dynamic> markDomesticNotificationAsRead(String notificationId) async {
    final response = await _apiClient.patch(
      DomesticApiList.markNotificationRead(notificationId),
    );
    return response;
  }

  Future<dynamic> markAllDomesticNotificationsAsRead() async {
    final response = await _apiClient.patch(
      DomesticApiList.markAllNotificationsRead,
    );
    return response;
  }

  /// Returns null when the count cannot be read. With [rethrowErrors] the
  /// underlying [ApiException] is rethrown instead (used by the background
  /// poller to tell network failures apart and retry).
  Future<int?> getDomesticUnreadCount({bool rethrowErrors = false}) async {
    try {
      final response = await _apiClient.get(DomesticApiList.unreadCount);
      if (response != null && response is Map<String, dynamic>) {
        if (response['count'] != null) {
          return (response['count'] as num).toInt();
        }
        if (response['unreadCount'] != null) {
          return (response['unreadCount'] as num).toInt();
        }
        if (response['data'] is Map) {
          final data = response['data'] as Map;
          if (data['count'] != null) {
            return (data['count'] as num).toInt();
          }
          if (data['unreadCount'] != null) {
            return (data['unreadCount'] as num).toInt();
          }
        }
      }
    } catch (e) {
      debugPrint('[NotificationRepository] getDomesticUnreadCount failed: $e');
      if (rethrowErrors) rethrow;
    }
    return null;
  }

  Future<void> registerFcmToken(String token) async {
    if (token.isEmpty) {
      debugPrint(
        'NotificationRepository: Skipping FCM registration – token is empty.',
      );
      return;
    }

    // Determine device type. Only register on Android (and iOS if needed later).
    // Do NOT run on web to avoid Firebase Web / VAPID issues.
    if (kIsWeb) {
      debugPrint('NotificationRepository: Skipping FCM registration on Web.');
      return;
    }

    final String deviceType = Platform.isAndroid ? 'android' : 'ios';

    try {
      final response = await _apiClient.post(
        ApiList.registerFcmTokenApi,
        data: {'fcmToken': token, 'deviceType': deviceType},
      );

      debugPrint('[FCM] Token registered successfully: $response');
    } catch (e) {
      debugPrint('NotificationRepository: Failed to register FCM token: $e');
      // Rethrow so callers can decide whether to surface the error.
      rethrow;
    }
  }

  Future<void> unregisterFcmToken() async {
    try {
      debugPrint('NotificationRepository: Prepared to unregister FCM token');
    } catch (e) {
      debugPrint('NotificationRepository: Failed to unregister FCM token: $e');
    }
  }
}
