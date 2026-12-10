import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';

import '../api/api_exception.dart';
import '../providers/notification_provider.dart';
import '../utils/shared_preferences_helper.dart';

/// The only place that refreshes notifications / the unread badge in the
/// background.
///
/// Why: Android blocks network access while the app is in the background or
/// the screen is off (Doze), and right after resume or a notification tap the
/// network is often not up yet. Calling the API at those moments fails with
/// "Failed host lookup". This poller:
///  * polls only while the app is in the foreground (resumed),
///  * waits [_startDelay] after resume / tap before the first request,
///  * waits for connectivity when the device is offline,
///  * retries network errors silently and never shows errors or logs out.
class NotificationPoller with WidgetsBindingObserver {
  NotificationPoller._();

  static final NotificationPoller instance = NotificationPoller._();

  static const Duration _interval = Duration(seconds: 60);
  static const Duration _startDelay = Duration(milliseconds: 1500);
  static const Duration _retryDelay = Duration(seconds: 3);
  static const int _maxRetries = 2;

  final Connectivity _connectivity = Connectivity();

  NotificationProvider? _provider;
  Timer? _timer;
  Timer? _delayTimer;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  bool _attached = false;
  bool _running = false;
  bool _fetching = false;
  bool _isForeground = true;

  /// Unread count from the last successful refresh (mirrors the provider).
  final ValueNotifier<int> unreadCount = ValueNotifier<int>(0);

  /// Call once at app start, before [start].
  void attach(NotificationProvider provider) {
    _provider = provider;
    if (_attached) return;
    _attached = true;
    WidgetsBinding.instance.addObserver(this);
  }

  /// Start polling (after login, or at app start with a saved session).
  void start() {
    if (_provider == null) {
      debugPrint('[NotificationPoller] start() called before attach()');
      return;
    }
    _running = true;
    if (_isForeground) _scheduleTimer();
    refreshSoon();
  }

  /// Stop polling and forget the badge (logout).
  void stop() {
    _running = false;
    _cancelAll();
    unreadCount.value = 0;
  }

  /// Refresh after a short delay, giving Wi-Fi / mobile data time to come back
  /// (app resume, notification tap, push received in the foreground).
  void refreshSoon() {
    if (!_running) return;
    _delayTimer?.cancel();
    _delayTimer = Timer(_startDelay, _refreshNow);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _isForeground = true;
        if (_running) {
          _scheduleTimer();
          refreshSoon();
        }
        break;
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        _isForeground = false;
        _cancelAll();
        break;
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
        break;
    }
  }

  void _scheduleTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(_interval, (_) => _refreshNow());
  }

  void _cancelAll() {
    _timer?.cancel();
    _timer = null;
    _delayTimer?.cancel();
    _delayTimer = null;
    _connectivitySub?.cancel();
    _connectivitySub = null;
  }

  Future<bool> _isOnline() async {
    try {
      final results = await _connectivity.checkConnectivity();
      return results.any((r) => r != ConnectivityResult.none);
    } catch (_) {
      // If connectivity cannot be read, just try the request.
      return true;
    }
  }

  /// Fetch as soon as the device reports a network connection again.
  void _waitForNetwork() {
    if (_connectivitySub != null) return;
    _connectivitySub = _connectivity.onConnectivityChanged.listen((results) {
      if (results.any((r) => r != ConnectivityResult.none)) {
        _connectivitySub?.cancel();
        _connectivitySub = null;
        refreshSoon();
      }
    });
  }

  Future<void> _refreshNow() async {
    final provider = _provider;
    if (!_running || !_isForeground || provider == null || _fetching) return;

    final token = await SharedPreferencesHelper.getToken();
    final isLoggedIn = await SharedPreferencesHelper.isLoggedIn();
    if ((token == null || token.isEmpty) && !isLoggedIn) return;

    if (!await _isOnline()) {
      _waitForNetwork();
      return;
    }

    _fetching = true;
    try {
      for (var attempt = 0; attempt <= _maxRetries; attempt++) {
        if (!_running || !_isForeground) return;
        try {
          await provider.refreshSilently();
          unreadCount.value = provider.unreadCount;
          return;
        } on ApiException catch (e) {
          if (!e.isNetworkError) return;
          if (attempt == _maxRetries) {
            debugPrint(
              '[NotificationPoller] network still unavailable: ${e.message}',
            );
            _waitForNetwork();
            return;
          }
          await Future<void>.delayed(_retryDelay);
        } catch (e) {
          debugPrint('[NotificationPoller] refresh skipped: $e');
          return;
        }
      }
    } finally {
      _fetching = false;
    }
  }
}
