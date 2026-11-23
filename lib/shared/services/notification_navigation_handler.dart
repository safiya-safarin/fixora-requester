import 'package:flutter/material.dart';
import '../api/api_client.dart';
import '../constants/api_list.dart';
import '../models/notification_model.dart';
import '../../requester/models/site_visit_model.dart';
import '../utils/schedule_time_helper.dart';
import '../../requester/screens/notifications/notification_list_screen.dart';
import '../../requester/screens/quotations/quotations_screen.dart';
import '../../requester/screens/site_visit/site_visit_details_screen.dart';
import '../../requester/screens/site_visit/site_visit_scheduling_screen.dart';

typedef ProjectRequestResolver =
    Future<Map<String, dynamic>?> Function(String identifier);

class NotificationNavigationHandler {
  /// Optional mock or custom resolver for testing or dependency injection
  static ProjectRequestResolver? customProjectResolver;

  static Future<void> handleNotificationNavigation(
    GlobalKey<NavigatorState> navigatorKey,
    Map<String, dynamic> data, {
    ProjectRequestResolver? resolver,
    BuildContext? context,
  }) async {
    final navState =
        navigatorKey.currentState ??
        (context != null ? Navigator.maybeOf(context) : null);
    final effectiveContext = context ?? navigatorKey.currentContext;

    if (navState == null) {
      debugPrint('[FCM] NavigationHandler: Navigator state is null');
      return;
    }

    final String? type = data['type']?.toString();
    final String? referenceType = data['referenceType']?.toString();
    final Map<String, dynamic>? metadata =
        data['metadata'] is Map<String, dynamic>
        ? data['metadata'] as Map<String, dynamic>
        : (data['data'] is Map<String, dynamic>
              ? data['data'] as Map<String, dynamic>
              : null);

    final String? metaType = metadata?['type']?.toString();
    final String? metaAction = metadata?['action']?.toString();

    final String rawType =
        type ?? referenceType ?? metaType ?? metaAction ?? '';
    final String normalizedType = NotificationModel.normalizeType(rawType);

    debugPrint(
      '[FCM] Navigating to normalized: $normalizedType (raw: $rawType) with data: $data',
    );

    if (normalizedType.isEmpty) {
      debugPrint(
        '[FCM] NavigationHandler: Missing notification type, falling back to NotificationListScreen',
      );
      _navigateToNotificationList(navState);
      return;
    }

    // 1. Site Visit Scheduling Notifications
    if (NotificationModel.isSiteVisitSchedulingType(normalizedType)) {
      await _handleSiteVisitSchedulingNavigation(
        navState,
        effectiveContext,
        data,
        metadata,
        resolver: resolver ?? customProjectResolver,
      );
      return;
    }

    // 2. Site Visit Upcoming / Confirmed / Details Notifications
    if (NotificationModel.isSiteVisitUpcomingType(normalizedType) ||
        normalizedType == 'SITE_VISIT_DETAILS' ||
        normalizedType == 'SITE_VISIT_COMING_UP') {
      await _handleSiteVisitDetailsNavigation(
        navState,
        effectiveContext,
        data,
        metadata,
        resolver: resolver ?? customProjectResolver,
      );
      return;
    }

    // 2. Standard Notifications Routing
    switch (normalizedType) {
      case 'NEW_PROPOSAL':
      case 'RFQ_SENT':
      case 'RFQ':
        navState.push(
          MaterialPageRoute(builder: (_) => const QuotationsScreen()),
        );
        break;

      case 'PROPOSAL_ACCEPTED':
      case 'BOOKING_CONFIRMED':
        final bookingId =
            data['bookingId'] ??
            data['proposalId'] ??
            data['referenceId'] ??
            metadata?['bookingId'] ??
            metadata?['proposalId'];
        if (bookingId == null || bookingId.toString().isEmpty) {
          debugPrint(
            '[FCM] NavigationHandler: Missing bookingId/proposalId, opening NotificationListScreen',
          );
          _navigateToNotificationList(navState);
          return;
        }
        _navigateToNotificationList(navState);
        break;

      default:
        debugPrint(
          '[FCM] NavigationHandler: Fallback for type $normalizedType -> opening NotificationListScreen',
        );
        _navigateToNotificationList(navState);
        break;
    }
  }

  static Future<void> _handleSiteVisitSchedulingNavigation(
    NavigatorState navState,
    BuildContext? context,
    Map<String, dynamic> data,
    Map<String, dynamic>? metadata, {
    ProjectRequestResolver? resolver,
  }) async {
    final identifier = _extractIdentifier(data, metadata);

    if (identifier == null || identifier.trim().isEmpty) {
      debugPrint('[FCM] Site visit notification missing request identifier');
      _showError(
        context,
        'Missing project request identifier in notification.',
      );
      return;
    }

    // Verify that referenceType == "ProjectRequest" when provided
    final String? refType =
        data['referenceType']?.toString() ??
        metadata?['referenceType']?.toString();
    if (refType != null && refType.trim().isNotEmpty) {
      final normalizedRefType = refType
          .trim()
          .replaceAll(RegExp(r'[\s\-_]+'), '')
          .toLowerCase();
      if (normalizedRefType != 'projectrequest') {
        debugPrint(
          '[FCM] Invalid referenceType for site visit scheduling: $refType',
        );
        _showError(
          context,
          'Invalid reference type for site visit scheduling.',
        );
        return;
      }
    }

    final trimmedId = identifier.trim();

    // Resolve details from backend
    Map<String, dynamic>? backendDetails;
    final activeResolver = resolver ?? (id) => defaultProjectResolver(id);

    try {
      backendDetails = await activeResolver(trimmedId);
    } catch (e) {
      debugPrint('[FCM] Error resolving project request $trimmedId: $e');
    }

    if (context != null && !context.mounted) return;

    if (backendDetails == null) {
      debugPrint(
        '[FCM] Could not fetch project request details for $trimmedId',
      );
      _showError(
        context,
        'Could not find project request details for $trimmedId.',
        onRetry: () => _handleSiteVisitSchedulingNavigation(
          navState,
          context,
          data,
          metadata,
          resolver: resolver,
        ),
      );
      return;
    }

    final String? resolvedMongoId =
        backendDetails['_id']?.toString() ??
        backendDetails['id']?.toString() ??
        backendDetails['projectRequestId']?.toString();

    // Never pass a human-readable request number as the MongoDB ID
    if (resolvedMongoId == null ||
        resolvedMongoId.isEmpty ||
        resolvedMongoId.toUpperCase().startsWith('FXR-')) {
      debugPrint(
        '[FCM] Could not resolve MongoDB ObjectId for $trimmedId (got: $resolvedMongoId)',
      );
      _showError(
        context,
        'Could not find project request details for $trimmedId.',
        onRetry: () => _handleSiteVisitSchedulingNavigation(
          navState,
          context,
          data,
          metadata,
          resolver: resolver,
        ),
      );
      return;
    }

    final String resolvedReqNumber =
        backendDetails['requestNumber']?.toString() ??
        backendDetails['rfqNumber']?.toString() ??
        data['requestNumber']?.toString() ??
        metadata?['requestNumber']?.toString() ??
        '#${resolvedMongoId.length >= 8 ? resolvedMongoId.substring(0, 8) : resolvedMongoId}';

    final String resolvedService =
        backendDetails['title']?.toString() ??
        backendDetails['service']?.toString() ??
        backendDetails['serviceName']?.toString() ??
        backendDetails['categoryName']?.toString() ??
        data['serviceName']?.toString() ??
        metadata?['serviceName']?.toString() ??
        'Service Request';

    final String? resolvedProvider =
        backendDetails['providerName']?.toString() ??
        backendDetails['companyName']?.toString() ??
        backendDetails['provider']?.toString() ??
        data['providerName']?.toString() ??
        metadata?['providerName']?.toString();

    final String? resolvedLocation =
        backendDetails['location']?.toString() ??
        backendDetails['address']?.toString() ??
        data['location']?.toString() ??
        metadata?['location']?.toString();

    await navState.push(
      MaterialPageRoute(
        builder: (_) => SiteVisitSchedulingScreen(
          siteVisit: SiteVisitModel(
            projectRequestId: resolvedMongoId,
            requestNumber: resolvedReqNumber,
            serviceName: resolvedService,
            providerName: resolvedProvider,
            location: resolvedLocation,
          ),
        ),
      ),
    );
  }

  static Future<void> _handleSiteVisitDetailsNavigation(
    NavigatorState navState,
    BuildContext? context,
    Map<String, dynamic> data,
    Map<String, dynamic>? metadata, {
    ProjectRequestResolver? resolver,
  }) async {
    final identifier = _extractIdentifier(data, metadata);
    final activeResolver = resolver ?? (id) => defaultProjectResolver(id);

    Map<String, dynamic>? backendDetails;
    if (identifier != null && identifier.trim().isNotEmpty) {
      try {
        backendDetails = await activeResolver(identifier.trim());
      } catch (e) {
        debugPrint(
          '[FCM] Error resolving project request details for $identifier: $e',
        );
      }
    }

    if (context != null && !context.mounted) return;

    final String resolvedMongoId =
        backendDetails?['_id']?.toString() ??
        backendDetails?['id']?.toString() ??
        backendDetails?['projectRequestId']?.toString() ??
        identifier ??
        '';

    final String resolvedReqNumber =
        backendDetails?['requestNumber']?.toString() ??
        backendDetails?['rfqNumber']?.toString() ??
        data['requestNumber']?.toString() ??
        metadata?['requestNumber']?.toString() ??
        (resolvedMongoId.isNotEmpty
            ? (resolvedMongoId.startsWith('FXR-')
                  ? resolvedMongoId
                  : '#${resolvedMongoId.length >= 8 ? resolvedMongoId.substring(0, 8) : resolvedMongoId}')
            : '#SR-VISIT');

    final String resolvedService =
        backendDetails?['title']?.toString() ??
        backendDetails?['service']?.toString() ??
        backendDetails?['serviceName']?.toString() ??
        backendDetails?['categoryName']?.toString() ??
        data['serviceName']?.toString() ??
        metadata?['serviceName']?.toString() ??
        'Service Request';

    final String? resolvedProvider =
        backendDetails?['providerName']?.toString() ??
        backendDetails?['companyName']?.toString() ??
        backendDetails?['provider']?.toString() ??
        data['providerName']?.toString() ??
        metadata?['providerName']?.toString();

    final String? resolvedLocation =
        backendDetails?['location']?.toString() ??
        backendDetails?['address']?.toString() ??
        data['location']?.toString() ??
        metadata?['location']?.toString();

    DateTime? resolvedDate;
    final rawDate =
        backendDetails?['visitingDate'] ??
        backendDetails?['scheduledDate'] ??
        data['visitingDate'] ??
        data['scheduledDate'] ??
        metadata?['visitingDate'] ??
        metadata?['scheduledDate'];
    if (rawDate != null) {
      resolvedDate = ScheduleTimeHelper.parseDate(rawDate);
    }

    String? resolvedTime =
        backendDetails?['visitingTime']?.toString() ??
        backendDetails?['scheduledTime']?.toString() ??
        backendDetails?['timeSlot']?.toString() ??
        data['visitingTime']?.toString() ??
        data['scheduledTime']?.toString() ??
        data['timeSlot']?.toString() ??
        metadata?['visitingTime']?.toString() ??
        metadata?['scheduledTime']?.toString() ??
        metadata?['timeSlot']?.toString();

    if (resolvedTime != null && resolvedTime.trim().isNotEmpty) {
      resolvedTime = ScheduleTimeHelper.formatTime12h(resolvedTime);
    } else if (rawDate != null && rawDate.toString().contains('T')) {
      final parsedIso = DateTime.tryParse(rawDate.toString());
      if (parsedIso != null) {
        final local = parsedIso.isUtc ? parsedIso.toLocal() : parsedIso;
        resolvedTime = ScheduleTimeHelper.formatTime12h(local);
      }
    }

    final String resolvedStatus =
        backendDetails?['status']?.toString() ??
        backendDetails?['visitingScheduleResponseStatus']?.toString() ??
        data['status']?.toString() ??
        metadata?['status']?.toString() ??
        'Upcoming';

    final String? resolvedDesc =
        backendDetails?['description']?.toString() ??
        backendDetails?['notes']?.toString() ??
        data['description']?.toString() ??
        data['notes']?.toString() ??
        metadata?['description']?.toString() ??
        metadata?['notes']?.toString();

    final siteVisit = SiteVisitModel(
      projectRequestId: resolvedMongoId,
      requestNumber: resolvedReqNumber,
      serviceName: resolvedService,
      providerName: resolvedProvider,
      location: resolvedLocation,
      selectedDate: resolvedDate,
      selectedTimeSlot: resolvedTime,
      visitingTime: resolvedTime,
      status: resolvedStatus,
      description: resolvedDesc,
      notes: resolvedDesc,
    );

    await navState.push(
      MaterialPageRoute(
        builder: (_) => SiteVisitDetailsScreen(siteVisit: siteVisit),
      ),
    );
  }

  static String? _extractIdentifier(
    Map<String, dynamic> data,
    Map<String, dynamic>? metadata,
  ) {
    final candidates = [
      data['referenceId'],
      metadata?['referenceId'],
      data['projectRequestId'],
      metadata?['projectRequestId'],
      data['rfqId'],
      metadata?['rfqId'],
      data['requestId'],
      metadata?['requestId'],
      data['requestNumber'],
      metadata?['requestNumber'],
      data['rfqNumber'],
      metadata?['rfqNumber'],
    ];

    for (final c in candidates) {
      if (c != null && c.toString().trim().isNotEmpty) {
        return c.toString().trim();
      }
    }

    final msg =
        data['message']?.toString() ?? metadata?['message']?.toString() ?? '';
    final title =
        data['title']?.toString() ?? metadata?['title']?.toString() ?? '';
    final combined = '$title $msg';

    // 1. Match FXR-YYYY-XXXXXX format (e.g. FXR-2026-000073)
    final fxrMatch = RegExp(
      r'\b(FXR-\d{4}-\d+)\b',
      caseSensitive: false,
    ).firstMatch(combined);
    if (fxrMatch != null) {
      return fxrMatch.group(1);
    }

    // 2. Match standard 24-character hex MongoDB ObjectId
    final hexMatch = RegExp(r'\b([0-9a-fA-F]{24})\b').firstMatch(combined);
    if (hexMatch != null) {
      return hexMatch.group(1);
    }

    // 3. Match generic reference formats (e.g. SR-2940, RFQ-1234)
    final genMatch = RegExp(r'#?([A-Za-z]{2,5}-\d{3,})').firstMatch(combined);
    if (genMatch != null) {
      return genMatch.group(1);
    }

    return null;
  }

  static Future<Map<String, dynamic>?> defaultProjectResolver(
    String identifier, {
    ApiClient? apiClient,
  }) async {
    final client = apiClient ?? ApiClient();

    // 1. Direct fetch: GET /api/project-request/{referenceId}
    try {
      final prResponse = await client.get(
        '${ApiList.projectRequestApi}/$identifier',
      );
      if (prResponse != null && prResponse is Map<String, dynamic>) {
        if (prResponse['success'] == true &&
            prResponse['data'] is Map<String, dynamic>) {
          return prResponse['data'] as Map<String, dynamic>;
        }
        if (prResponse['data'] is Map<String, dynamic>) {
          return prResponse['data'] as Map<String, dynamic>;
        }
        if (prResponse.containsKey('_id') ||
            prResponse.containsKey('requestNumber')) {
          return prResponse;
        }
      }
    } catch (e) {
      debugPrint('[FCM] defaultProjectResolver direct ID fetch error: $e');
    }

    // 2. Fallback: Search /api/project-request/my-requests if identifier is a request number not found directly
    try {
      final response = await client.get(ApiList.myProjectRequestsApi);
      final List<dynamic>? items = response is Map<String, dynamic>
          ? (response['data'] is List ? response['data'] as List : null)
          : (response is List ? response : null);

      if (items != null) {
        for (final item in items) {
          if (item is Map<String, dynamic>) {
            final id = item['_id']?.toString() ?? item['id']?.toString() ?? '';
            final reqNo =
                item['requestNumber']?.toString() ??
                item['rfqNumber']?.toString() ??
                '';
            if (_matchesIdentifier(id, identifier) ||
                _matchesIdentifier(reqNo, identifier)) {
              return item;
            }
          }
        }
      }
    } catch (e) {
      debugPrint(
        '[FCM] defaultProjectResolver fallback error fetching myProjectRequests: $e',
      );
    }

    // 3. Fallback for Commercial RFQs: Search /api/requester/rfqs
    try {
      final rfqResponse = await client.get(ApiList.requesterRfqsApi);
      final List<dynamic>? rfqItems = rfqResponse is Map<String, dynamic>
          ? (rfqResponse['data'] is List ? rfqResponse['data'] as List : null)
          : (rfqResponse is List ? rfqResponse : null);

      if (rfqItems != null) {
        for (final item in rfqItems) {
          if (item is Map<String, dynamic>) {
            final id = item['rfqId']?.toString() ??
                item['_id']?.toString() ??
                item['id']?.toString() ??
                item['projectRequestId']?.toString() ??
                '';
            final reqNo =
                item['requestNumber']?.toString() ??
                item['rfqNumber']?.toString() ??
                '';
            if (_matchesIdentifier(id, identifier) ||
                _matchesIdentifier(reqNo, identifier)) {
              return item;
            }
          }
        }
      }
    } catch (e) {
      debugPrint(
        '[FCM] defaultProjectResolver fallback error fetching requesterRfqs: $e',
      );
    }

    return null;
  }

  static bool _matchesIdentifier(String value, String identifier) {
    if (value.isEmpty || identifier.isEmpty) return false;
    final v = value.trim().toLowerCase().replaceAll('#', '');
    final id = identifier.trim().toLowerCase().replaceAll('#', '');
    return v == id;
  }

  static void _showError(
    BuildContext? context,
    String message, {
    VoidCallback? onRetry,
  }) {
    if (context != null && context.mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red.shade700,
          duration: const Duration(seconds: 4),
          action: onRetry != null
              ? SnackBarAction(
                  label: 'Retry',
                  textColor: Colors.white,
                  onPressed: onRetry,
                )
              : null,
        ),
      );
    }
  }

  static void _navigateToNotificationList(NavigatorState navState) {
    navState.push(
      MaterialPageRoute(builder: (_) => const NotificationListScreen()),
    );
  }
}
