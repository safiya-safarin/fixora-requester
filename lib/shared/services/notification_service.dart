import 'dart:convert';
import 'dart:io';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../models/notification_model.dart';
import '../repositories/notification_repository.dart';
import '../utils/schedule_time_helper.dart';
import '../widgets/notification_message_card.dart';
import 'notification_navigation_handler.dart';
import 'notification_poller.dart';

// High Importance Notification Channel Definition
const AndroidNotificationChannel _fixoraNotificationChannel =
    AndroidNotificationChannel(
      'fixora_high_importance', // id
      'Fixora Notifications', // name
      description: 'High priority notifications from Fixora', // description
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    );

final FlutterLocalNotificationsPlugin _localNotificationsPluginInstance =
    FlutterLocalNotificationsPlugin();

// Runs in a separate background isolate where network access is limited
// (Android Doze) and the app's Dio/auth setup does not exist. It must NOT call
// the backend: it only shows the notification. The badge is refreshed by
// NotificationPoller when the app comes back to the foreground.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint('[FCM] Background message received: ${message.messageId}');

  // If backend sends a DATA-ONLY payload (no message.notification object),
  // Android FCM will not show a system notification automatically.
  // We trigger local notification ONLY for data-only background messages
  // to prevent duplicate notifications when a notification payload exists.
  if (message.notification == null) {
    try {
      const AndroidInitializationSettings initializationSettingsAndroid =
          AndroidInitializationSettings('@drawable/ic_notification');
      const InitializationSettings initializationSettings =
          InitializationSettings(android: initializationSettingsAndroid);

      await _localNotificationsPluginInstance.initialize(
        settings: initializationSettings,
      );

      final String title = NotificationService.formatNotificationTitle(
        message.notification?.title ?? message.data['title']?.toString(),
        message.data,
      );
      final String rawBody =
          message.notification?.body ??
          message.data['body']?.toString() ??
          message.data['message']?.toString() ??
          '';
      final String body = NotificationService.formatNotificationBody(
        rawBody,
        message.data,
        title,
      );

      await _localNotificationsPluginInstance.show(
        id: message.messageId.hashCode,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            'fixora_high_importance',
            'Fixora Notifications',
            channelDescription: 'High priority notifications from Fixora',
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
            enableVibration: true,
            icon: '@drawable/ic_notification',
            styleInformation: BigTextStyleInformation(body),
          ),
        ),
        payload: jsonEncode(message.data),
      );
      debugPrint(
        '[FCM] Local notification shown successfully for background data-only message',
      );
    } catch (e) {
      debugPrint('[FCM] Error displaying background local notification: $e');
    }
  }
}

class NotificationService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _localNotificationsPlugin =
      _localNotificationsPluginInstance;

  static bool _initialized = false;
  static NotificationRepository? _notificationRepository;
  static GlobalKey<NavigatorState>? _navigatorKey;

  @visibleForTesting
  static FlutterLocalNotificationsPlugin get localNotificationsPlugin =>
      _localNotificationsPlugin;

  @visibleForTesting
  static void handleNavigationForTest(Map<String, dynamic> data) =>
      _handleNavigation(data);

  @visibleForTesting
  static Future<void> showLocalNotificationForTest(RemoteMessage message) =>
      _showLocalNotification(message);

  static Future<void> initialize({
    required NotificationRepository repository,
    required GlobalKey<NavigatorState> navigatorKey,
  }) async {
    if (_initialized) {
      debugPrint('[FCM] NotificationService already initialized.');
      return;
    }

    _notificationRepository = repository;
    _navigatorKey = navigatorKey;

    try {
      debugPrint('[FCM] Firebase initialized');

      // 1. Configure Foreground Presentation Options for iOS ONLY
      if (!kIsWeb && Platform.isIOS) {
        await _messaging.setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );
      }

      // 2. Initialize Local Notifications Plugin
      const AndroidInitializationSettings initializationSettingsAndroid =
          AndroidInitializationSettings('@drawable/ic_notification');
      const InitializationSettings initializationSettings =
          InitializationSettings(android: initializationSettingsAndroid);

      final bool? initializedLocal = await _localNotificationsPlugin.initialize(
        settings: initializationSettings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          if (response.payload != null && response.payload!.isNotEmpty) {
            try {
              final Map<String, dynamic> data = jsonDecode(response.payload!);
              debugPrint(
                '[FCM] Notification tapped from local notification tray',
              );
              NotificationPoller.instance.refreshSoon();
              _handleNavigation(data);
            } catch (e) {
              debugPrint('[FCM] Error parsing local notification payload: $e');
            }
          }
        },
      );

      if (initializedLocal == true) {
        debugPrint('[FCM] Local notification plugin initialized successfully');
      }

      // 3. Create High Importance Channel on Android
      final androidPlugin = _localNotificationsPlugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (androidPlugin != null) {
        await androidPlugin.createNotificationChannel(
          _fixoraNotificationChannel,
        );
        debugPrint(
          '[FCM] Notification channel created: fixora_high_importance',
        );
      }

      // 4. Request FCM Notification Permissions
      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );
      debugPrint(
        '[FCM] Notification permission status: ${settings.authorizationStatus.name}',
      );

      // 5. Request Android 13+ Local Notifications Runtime Permission
      if (androidPlugin != null) {
        final granted = await androidPlugin.requestNotificationsPermission();
        debugPrint(
          '[FCM] Android 13+ POST_NOTIFICATIONS permission granted: $granted',
        );
      }

      // 6. Retrieve Initial FCM Token
      try {
        final token = await _messaging.getToken();
        debugPrint('[FCM] FCM token generated: $token');
        if (token != null && token.isNotEmpty) {
          await _registerTokenSafely(token);
        }
      } catch (e) {
        debugPrint('[FCM] Failed to generate or register initial token: $e');
      }

      // 7. Token Refresh Listener
      _messaging.onTokenRefresh.listen((newToken) async {
        debugPrint('[FCM] Token refreshed: $newToken');
        await _registerTokenSafely(newToken);
      });

      // 8. Foreground Message Listener
      FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
        debugPrint('[FCM] FOREGROUND MESSAGE RECEIVED');
        debugPrint('[FCM] Title: ${message.notification?.title}');
        debugPrint('[FCM] Body: ${message.notification?.body}');
        debugPrint('[FCM] Data: ${message.data}');

        await _showLocalNotification(message);
        // Update the unread badge shortly after a push arrives in the foreground.
        NotificationPoller.instance.refreshSoon();
      });

      // 9. Background / Minimized Notification Tap Listener
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        debugPrint(
          '[FCM] Notification tapped from background/minimized state: ${message.messageId}',
        );
        // Refresh the badge after the network is back instead of calling the
        // API immediately on resume.
        NotificationPoller.instance.refreshSoon();
        final data = _extractPayloadData(message);
        _handleNavigation(data);
      });

      // 10. Terminated State Initial Message Handler
      final initialMessage = await _messaging.getInitialMessage();
      if (initialMessage != null) {
        debugPrint(
          '[FCM] Initial notification received from terminated state: ${initialMessage.messageId}',
        );
        WidgetsBinding.instance.addPostFrameCallback((_) {
          NotificationPoller.instance.refreshSoon();
          final data = _extractPayloadData(initialMessage);
          _handleNavigation(data);
        });
      }

      _initialized = true;
      debugPrint(
        '[FCM] NotificationService initialization completed successfully',
      );
    } catch (e) {
      debugPrint('[FCM] NotificationService initialization failed: $e');
    }
  }

  static String formatNotificationTitle(
    String? initialTitle,
    Map<String, dynamic> data,
  ) {
    if (initialTitle != null && initialTitle.trim().isNotEmpty) {
      return initialTitle.trim();
    }
    final rawType = data['type']?.toString();
    if (NotificationModel.isNewJobType(rawType)) {
      return 'New Scheduled Job';
    }
    if (NotificationModel.isScheduleConfirmationType(rawType)) {
      return 'Schedule Confirmed';
    }
    if (NotificationModel.isUpcomingJobReminderType(rawType)) {
      return 'Upcoming Job Reminder';
    }
    if (NotificationModel.isScheduleUpdateType(rawType)) {
      return 'Schedule Updated';
    }
    if (NotificationModel.isCancellationType(rawType)) {
      return 'Job Cancelled';
    }
    if (NotificationModel.isSiteVisitUpcomingType(rawType)) {
      return 'Site Visit Coming Up';
    }
    if (NotificationModel.isSiteVisitSchedulingType(rawType)) {
      return 'Site Visit Scheduling Requested';
    }
    return 'Fixora Notification';
  }

  static String formatNotificationBody(
    String initialBody,
    Map<String, dynamic> data, [
    String? title,
  ]) {
    String body = initialBody.trim();
    final type = data['type']?.toString();
    final isScheduleNotification =
        NotificationModel.isAnyScheduleType(type) ||
        NotificationModel.isSiteVisitUpcomingType(type) ||
        NotificationModel.isSiteVisitSchedulingType(type) ||
        (title != null &&
            (title.toLowerCase().contains('site visit') ||
                title.toLowerCase().contains('job') ||
                title.toLowerCase().contains('schedule'))) ||
        (data['serviceName'] != null &&
            (data['visitingDate'] != null ||
                data['scheduledDate'] != null ||
                data['date'] != null ||
                data['dateAndTime'] != null));

    if (isScheduleNotification) {
      final List<String> details = [];
      final service =
          data['serviceName'] ?? data['service'] ?? data['categoryName'];
      final rawDate =
          data['visitingDate'] ??
          data['scheduledDate'] ??
          data['date'] ??
          data['dateAndTime'];
      final rawTime =
          data['visitingTime'] ??
          data['scheduledTime'] ??
          data['timeSlot'] ??
          data['time'];
      final location = data['location'] ?? data['address'];
      final ref =
          data['requestNumber'] ?? data['referenceNumber'] ?? data['rfqNumber'];

      String? date;
      String? time;

      if (rawDate != null) {
        final rawDateStr = rawDate.toString().trim();
        if (rawDateStr.contains('T') || rawDateStr.contains('Z')) {
          final parsed = ScheduleTimeHelper.parseDate(rawDateStr);
          if (parsed != null) {
            date = ScheduleTimeHelper.formatDate(parsed, pattern: 'yyyy-MM-dd');
            if (rawTime == null) {
              time = ScheduleTimeHelper.formatTime12h(parsed);
            }
          } else {
            date = rawDateStr;
          }
        } else {
          date = rawDateStr;
        }
      }

      if (rawTime != null) {
        time = rawTime.toString();
      }

      if (service != null &&
          service.toString().isNotEmpty &&
          !body.contains(service.toString())) {
        details.add('Service: $service');
      }
      if (date != null &&
          date.toString().isNotEmpty &&
          !body.contains(date.toString())) {
        if (time != null &&
            time.toString().isNotEmpty &&
            !body.contains(time.toString())) {
          details.add('Visit: $date at $time');
        } else {
          details.add('Date: $date');
        }
      } else if (time != null &&
          time.toString().isNotEmpty &&
          !body.contains(time.toString())) {
        details.add('Time: $time');
      }
      if (location != null &&
          location.toString().isNotEmpty &&
          !body.contains(location.toString())) {
        details.add('Location: $location');
      }
      if (ref != null &&
          ref.toString().isNotEmpty &&
          !body.contains(ref.toString())) {
        details.add('Ref: $ref');
      }

      if (details.isNotEmpty) {
        if (body.isNotEmpty) {
          body = '$body\n${details.join(' • ')}';
        } else {
          body = details.join(' • ');
        }
      }
    }

    if (body.isEmpty) {
      body = 'You have a new notification.';
    }
    return body;
  }

  static Future<void> _showLocalNotification(RemoteMessage message) async {
    final Map<String, dynamic> data = _extractPayloadData(message);
    final String title = formatNotificationTitle(
      message.notification?.title ?? data['title']?.toString(),
      data,
    );
    final String rawBody =
        message.notification?.body ??
        data['body']?.toString() ??
        data['message']?.toString() ??
        '';
    final String body = formatNotificationBody(rawBody, data, title);

    // A. Show Native Android/iOS Local Notification Heads-Up Banner
    if (!kIsWeb) {
      try {
        debugPrint('[FCM] Showing local notification heads-up');
        await _localNotificationsPlugin.show(
          id: message.messageId.hashCode,
          title: title,
          body: body,
          notificationDetails: NotificationDetails(
            android: AndroidNotificationDetails(
              'fixora_high_importance',
              'Fixora Notifications',
              channelDescription: 'High priority notifications from Fixora',
              importance: Importance.max,
              priority: Priority.high,
              playSound: true,
              enableVibration: true,
              icon: '@drawable/ic_notification',
              styleInformation: BigTextStyleInformation(body),
            ),
          ),
          payload: jsonEncode(data),
        );
        debugPrint('[FCM] Local notification shown successfully');
      } catch (e, stack) {
        debugPrint('[FCM] Error displaying local notification: $e\n$stack');
      }
    } else if (_navigatorKey != null) {
      // B. Web-only Fallback: Show In-App Banner Card Overlay when native local notification unavailable
      NotificationCardOverlay.show(
        navigatorKey: _navigatorKey!,
        title: title,
        message: body,
        onTap: () {
          debugPrint('[FCM] Notification tapped on in-app card overlay');
          _handleNavigation(data);
        },
      );
      debugPrint('[FCM] Web in-app notification card displayed');
    }
  }

  static Map<String, dynamic> _extractPayloadData(RemoteMessage message) {
    final Map<String, dynamic> data = Map<String, dynamic>.from(message.data);
    if (message.notification != null) {
      data['title'] ??= message.notification!.title;
      data['body'] ??= message.notification!.body;
    }
    return data;
  }

  static void _handleNavigation(Map<String, dynamic> data) {
    if (_navigatorKey != null) {
      NotificationNavigationHandler.handleNotificationNavigation(
        _navigatorKey!,
        data,
      );
    } else {
      debugPrint('[FCM] NavigatorKey is null, cannot perform navigation');
    }
  }

  static Future<void> _registerTokenSafely(String token) async {
    try {
      await _notificationRepository?.registerFcmToken(token);
      debugPrint('[FCM] Token registered');
    } catch (e) {
      debugPrint(
        '[FCM] Token registration deferred/failed (likely unauthenticated): $e',
      );
    }
  }
}
