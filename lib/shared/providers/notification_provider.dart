import 'package:flutter/material.dart';
import '../api/api_exception.dart';
import '../models/notification_model.dart';
import '../repositories/notification_repository.dart';
import '../utils/shared_preferences_helper.dart';

class NotificationProvider with ChangeNotifier {
  final NotificationRepository _notificationRepository;

  NotificationProvider(this._notificationRepository) {
    checkDomesticStatus();
  }

  List<NotificationModel> _notifications = [];
  String _selectedFilter = 'All';
  bool _isLoading = false;
  String? _errorMessage;
  final Set<String> _markingAsReadIds = {};
  bool _isMarkingAllAsRead = false;
  bool _isDomestic = false;
  int? _serverUnreadCount;

  List<NotificationModel> get allNotifications => _notifications;
  String get selectedFilter => _selectedFilter;
  bool get isLoading => _isLoading;
  bool get isMarkingAllAsRead => _isMarkingAllAsRead;
  String? get errorMessage => _errorMessage;
  bool get isDomestic => _isDomestic;

  void setDomestic(bool value) {
    if (_isDomestic != value) {
      _isDomestic = value;
      notifyListeners();
    }
  }

  void clearNotifications() {
    _notifications = [];
    _serverUnreadCount = 0;
    _isDomestic = false;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> checkDomesticStatus() async {
    final dom = await SharedPreferencesHelper.isDomesticUser();
    if (_isDomestic != dom) {
      _isDomestic = dom;
      notifyListeners();
    }
  }

  int get unreadCount {
    if (_serverUnreadCount != null) {
      return _serverUnreadCount! > 0 ? _serverUnreadCount! : 0;
    }
    final localCount = _notifications.where((n) => !n.isRead).length;
    return localCount > 0 ? localCount : 0;
  }

  List<NotificationModel> get filteredNotifications {
    if (_selectedFilter == 'All') return _notifications;

    return _notifications.where((n) {
      if (_selectedFilter == 'Requests') {
        return n.referenceType == 'RFQ';
      } else if (_selectedFilter == 'Projects') {
        return n.referenceType == 'PROJECT';
      } else if (_selectedFilter == 'Payments') {
        return n.referenceType == 'INVOICE' || n.referenceType == 'PAYMENT';
      }
      return true;
    }).toList();
  }

  Future<void> fetchNotifications({int page = 1, int limit = 20}) =>
      _loadNotifications(page: page, limit: limit, silent: false);

  /// Background refresh used by [NotificationPoller].
  ///
  /// Never shows the loading spinner or an error message and keeps the current
  /// list when the request fails. Network errors (offline, "Failed host
  /// lookup", timeouts) are rethrown so the poller can retry later.
  Future<void> refreshSilently() async {
    await checkDomesticStatus();
    await _loadNotifications(page: 1, limit: 20, silent: true);
  }

  Future<void> _loadNotifications({
    required int page,
    required int limit,
    required bool silent,
  }) async {
    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final dynamic response;
      if (_isDomestic) {
        response = await _notificationRepository.fetchDomesticNotifications(
          page: page,
          limit: limit,
        );
        final unread = await _notificationRepository.getDomesticUnreadCount(
          rethrowErrors: silent,
        );
        if (unread != null) {
          _serverUnreadCount = unread;
        }
      } else {
        response = await _notificationRepository.fetchNotifications(
          page: page,
          limit: limit,
        );
      }

      if (response != null && response is Map<String, dynamic>) {
        if (response['success'] == false) {
          // A background refresh keeps what is already on screen.
          if (silent) return;
          _errorMessage =
              response['message']?.toString() ??
              'Failed to load notifications.';
          _notifications = [];
          if (_isDomestic && _serverUnreadCount == null) {
            _serverUnreadCount = 0;
          }
        } else {
          final rawData = response['data'] ?? response['notifications'];
          if (rawData is List) {
            _notifications = rawData
                .map(
                  (json) =>
                      NotificationModel.fromJson(json as Map<String, dynamic>),
                )
                .toList();
          } else {
            _notifications = [];
          }
          if (!_isDomestic || _serverUnreadCount == null) {
            _serverUnreadCount = _notifications.where((n) => !n.isRead).length;
          }
        }
      } else if (response is List) {
        _notifications = response
            .map(
              (json) =>
                  NotificationModel.fromJson(json as Map<String, dynamic>),
            )
            .toList();
        if (!_isDomestic || _serverUnreadCount == null) {
          _serverUnreadCount = _notifications.where((n) => !n.isRead).length;
        }
      } else {
        if (silent) return;
        _errorMessage =
            response?['message']?.toString() ?? 'Failed to load notifications.';
        if (_isDomestic && _serverUnreadCount == null) {
          _serverUnreadCount = 0;
        }
      }
    } catch (e) {
      final isNetworkError = e is ApiException && e.isNetworkError;
      if (silent) {
        // Keep the current list and badge. Let the poller retry network errors;
        // anything else (e.g. 401) is ignored here and never logs the user out.
        if (isNetworkError) rethrow;
        return;
      }
      if (isNetworkError) {
        // Network hiccup: keep the list and badge already shown and only
        // report a problem when there is nothing to show.
        if (_notifications.isEmpty) {
          _errorMessage = e.message;
        }
      } else {
        if (e is ApiException) {
          _errorMessage = e.message;
        } else {
          _errorMessage = 'An error occurred: $e';
        }
        _serverUnreadCount = 0;
        _notifications = [];
      }
    } finally {
      if (!silent) {
        _isLoading = false;
      }
      notifyListeners();
    }
  }

  Future<int?> fetchUnreadCount() async {
    if (_isDomestic) {
      try {
        final count = await _notificationRepository.getDomesticUnreadCount();
        if (count != null) {
          _serverUnreadCount = count;
          notifyListeners();
          return count;
        } else {
          _serverUnreadCount = 0;
          notifyListeners();
          return 0;
        }
      } catch (e) {
        _serverUnreadCount = 0;
        notifyListeners();
        return 0;
      }
    }
    return unreadCount;
  }

  void setFilter(String filter) {
    _selectedFilter = filter;
    notifyListeners();
  }

  Future<void> markNotificationAsRead(String notificationId) async {
    if (notificationId.isEmpty) return;
    if (_markingAsReadIds.contains(notificationId)) return;

    _markingAsReadIds.add(notificationId);

    try {
      final dynamic response;
      if (_isDomestic) {
        response = await _notificationRepository.markDomesticNotificationAsRead(
          notificationId,
        );
      } else {
        response = await _notificationRepository.markNotificationAsRead(
          notificationId,
        );
      }

      if (response != null &&
          (response['success'] == true || response['status'] == 200)) {
        final index = _notifications.indexWhere(
          (n) => n.notificationId == notificationId,
        );
        if (index != -1 && !_notifications[index].isRead) {
          _notifications[index] = _notifications[index].copyWith(isRead: true);
          if (_serverUnreadCount != null && _serverUnreadCount! > 0) {
            _serverUnreadCount = _serverUnreadCount! - 1;
          }
          notifyListeners();
        }
      }
    } catch (e) {
      debugPrint('Error marking notification as read: $e');
      rethrow;
    } finally {
      _markingAsReadIds.remove(notificationId);
    }
  }

  // Synchronous local-only fallback method
  void markAsRead(String id) {
    final index = _notifications.indexWhere((n) => n.notificationId == id);
    if (index != -1 && !_notifications[index].isRead) {
      _notifications[index] = _notifications[index].copyWith(isRead: true);
      if (_serverUnreadCount != null && _serverUnreadCount! > 0) {
        _serverUnreadCount = _serverUnreadCount! - 1;
      }
      notifyListeners();
      markNotificationAsRead(id).catchError((_) {});
    }
  }

  Future<void> markAllNotificationsAsRead() async {
    if (unreadCount == 0) return;
    if (_isMarkingAllAsRead) return;

    _isMarkingAllAsRead = true;
    notifyListeners();

    try {
      final dynamic response;
      if (_isDomestic) {
        response = await _notificationRepository
            .markAllDomesticNotificationsAsRead();
      } else {
        response = await _notificationRepository.markAllNotificationsAsRead();
      }

      if (response != null &&
          (response['success'] == true || response['status'] == 200)) {
        for (int i = 0; i < _notifications.length; i++) {
          if (!_notifications[i].isRead) {
            _notifications[i] = _notifications[i].copyWith(isRead: true);
          }
        }
        _serverUnreadCount = 0;
      }
    } catch (e) {
      debugPrint('Error marking all notifications as read: $e');
      rethrow;
    } finally {
      _isMarkingAllAsRead = false;
      notifyListeners();
    }
  }

  // Synchronous local-only fallback method
  void markAllAsRead() {
    bool changed = false;
    for (int i = 0; i < _notifications.length; i++) {
      if (!_notifications[i].isRead) {
        _notifications[i] = _notifications[i].copyWith(isRead: true);
        changed = true;
      }
    }
    if (changed || (_serverUnreadCount != null && _serverUnreadCount! > 0)) {
      _serverUnreadCount = 0;
      notifyListeners();
      markAllNotificationsAsRead().catchError((_) {});
    }
  }
}
