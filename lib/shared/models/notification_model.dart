import '../../requester/models/site_visit_model.dart';
import '../utils/schedule_time_helper.dart';

class NotificationModel {
  final String? notificationId;
  final String? title;
  final String? message;
  final String? type;
  final bool isRead;
  final DateTime? createdAt;
  final String? referenceId;
  final String? referenceType;
  final Map<String, dynamic>? metadata;
  final String? serviceName;
  final String? requestNumber;
  final String? providerName;
  final String? location;
  final DateTime? scheduledDate;
  final String? scheduledTime;

  NotificationModel({
    this.notificationId,
    this.title,
    this.message,
    this.type,
    this.isRead = false,
    this.createdAt,
    this.referenceId,
    this.referenceType,
    this.metadata,
    this.serviceName,
    this.requestNumber,
    this.providerName,
    this.location,
    this.scheduledDate,
    this.scheduledTime,
  });

  /// Normalizes type string by trimming, uppercasing, and converting spaces/hyphens/underscores to single underscore.
  static String normalizeType(String? input) {
    if (input == null) return '';
    return input.trim().toUpperCase().replaceAll(RegExp(r'[\s\-_]+'), '_');
  }

  /// Identifies if a type is a new scheduled job notification type.
  static bool isNewJobType(String? input) {
    final norm = normalizeType(input);
    return norm == 'NEW_SCHEDULED_JOB' ||
        norm == 'JOB_SCHEDULED' ||
        norm == 'NEW_JOB' ||
        norm == 'NEW_JOB_SCHEDULED' ||
        norm == 'SITE_VISIT_SCHEDULED';
  }

  /// Identifies if a type is a schedule confirmation notification type.
  static bool isScheduleConfirmationType(String? input) {
    final norm = normalizeType(input);
    return norm == 'SCHEDULE_CONFIRMATION' ||
        norm == 'SCHEDULE_CONFIRMED' ||
        norm == 'JOB_CONFIRMED' ||
        norm == 'SITE_VISIT_CONFIRMED' ||
        norm == 'VISIT_CONFIRMED';
  }

  /// Identifies if a type is a provider job confirmed notification type.
  static bool isJobConfirmedType(String? input) {
    final norm = normalizeType(input);
    return norm == 'JOB_CONFIRMED' ||
        norm == 'JOB_CONFIRMATION' ||
        norm == 'PROVIDER_JOB_CONFIRMED';
  }

  /// Identifies if a type is an upcoming job reminder notification type.
  static bool isUpcomingJobReminderType(String? input) {
    final norm = normalizeType(input);
    return norm == 'UPCOMING_JOB_REMINDER' ||
        norm == 'JOB_REMINDER' ||
        norm == 'SITE_VISIT_UPCOMING' ||
        norm == 'SITE_VISIT_COMING_UP' ||
        norm == 'VISIT_UPCOMING' ||
        norm == 'UPCOMING_SITE_VISIT';
  }

  /// Identifies if a type is a schedule update / reschedule notification type.
  static bool isScheduleUpdateType(String? input) {
    final norm = normalizeType(input);
    return norm == 'SCHEDULE_UPDATE' ||
        norm == 'SCHEDULE_UPDATED' ||
        norm == 'SCHEDULE_RESCHEDULED' ||
        norm == 'JOB_RESCHEDULED' ||
        norm == 'JOB_RESCHEDULE' ||
        norm == 'RESCHEDULE';
  }

  /// Identifies if a type is a job cancellation notification type.
  static bool isCancellationType(String? input) {
    final norm = normalizeType(input);
    return norm == 'SCHEDULE_CANCELLED' ||
        norm == 'JOB_CANCELLED' ||
        norm == 'SITE_VISIT_CANCELLED' ||
        norm == 'BOOKING_CANCELLED' ||
        norm == 'VISIT_CANCELLED';
  }

  /// Checks if any scheduling notification type matches.
  static bool isAnyScheduleType(String? input) {
    return isSiteVisitSchedulingType(input) ||
        isSiteVisitUpcomingType(input) ||
        isNewJobType(input) ||
        isScheduleConfirmationType(input) ||
        isUpcomingJobReminderType(input) ||
        isScheduleUpdateType(input) ||
        isCancellationType(input);
  }

  /// Identifies if a type is a site visit scheduling notification type.
  static bool isSiteVisitSchedulingType(String? input) {
    final norm = normalizeType(input);
    return norm == 'VISITING_SCHEDULE_REQUESTED' ||
        norm == 'VISIT_SCHEDULE_REQUESTED' ||
        norm == 'SITE_VISIT_SCHEDULING_REQUESTED' ||
        norm == 'SITE_VISIT_REQUESTED' ||
        norm == 'VISIT_REQUESTED' ||
        norm == 'VISITING_SCHEDULE' ||
        norm == 'SITE_VISIT';
  }

  /// Identifies if a type is an upcoming/confirmed site visit notification type.
  static bool isSiteVisitUpcomingType(String? input) {
    final norm = normalizeType(input);
    return norm == 'SITE_VISIT_SCHEDULED' ||
        norm == 'SITE_VISIT_UPCOMING' ||
        norm == 'SITE_VISIT_COMING_UP' ||
        norm == 'VISIT_SCHEDULED' ||
        norm == 'VISIT_UPCOMING' ||
        norm == 'VISITING_SCHEDULED' ||
        norm == 'SITE_VISIT_CONFIRMED' ||
        norm == 'VISIT_CONFIRMED' ||
        norm == 'UPCOMING_SITE_VISIT' ||
        norm == 'SITE_VISIT_DETAILS' ||
        norm == 'NEW_SCHEDULED_JOB' ||
        norm == 'JOB_SCHEDULED' ||
        norm == 'UPCOMING_JOB_REMINDER';
  }

  bool get isSiteVisitRequest {
    return isSiteVisitSchedulingType(type) ||
        isSiteVisitSchedulingType(referenceType) ||
        isSiteVisitSchedulingType(metadata?['type']?.toString()) ||
        isSiteVisitSchedulingType(metadata?['action']?.toString());
  }

  bool get isSiteVisitUpcoming {
    return isSiteVisitUpcomingType(type) ||
        isSiteVisitUpcomingType(referenceType) ||
        isSiteVisitUpcomingType(metadata?['type']?.toString()) ||
        isSiteVisitUpcomingType(metadata?['action']?.toString());
  }

  SiteVisitModel toSiteVisitModel() {
    final prId = (referenceId ?? metadata?['projectRequestId'] ?? '').toString();
    final reqNum = requestNumber ??
        metadata?['requestNumber']?.toString() ??
        (prId.isNotEmpty
            ? (prId.startsWith('FXR-') ? prId : '#${prId.length >= 8 ? prId.substring(0, 8) : prId}')
            : null);
    final sName = serviceName ??
        metadata?['serviceName']?.toString() ??
        metadata?['categoryName']?.toString() ??
        'Service Request';
    final pName = providerName ??
        metadata?['providerName']?.toString() ??
        metadata?['companyName']?.toString();
    final loc = location ??
        metadata?['location']?.toString() ??
        metadata?['address']?.toString();

    return SiteVisitModel(
      projectRequestId: prId,
      requestNumber: reqNum,
      serviceName: sName,
      providerName: pName,
      location: loc,
      selectedDate: scheduledDate,
      selectedTimeSlot: scheduledTime,
      visitingTime: scheduledTime != null ? ScheduleTimeHelper.formatTime24h(scheduledTime) : null,
    );
  }

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    final meta = json['metadata'] is Map<String, dynamic>
        ? json['metadata'] as Map<String, dynamic>
        : (json['data'] is Map<String, dynamic> ? json['data'] as Map<String, dynamic> : null);

    final rawScheduledDate = json['scheduledDate'] ??
        json['visitingDate'] ??
        meta?['scheduledDate'] ??
        meta?['visitingDate'] ??
        json['date'] ??
        meta?['date'] ??
        json['dateAndTime'] ??
        meta?['dateAndTime'];
    final rawScheduledTime = json['scheduledTime'] ??
        json['visitingTime'] ??
        json['timeSlot'] ??
        meta?['scheduledTime'] ??
        meta?['visitingTime'] ??
        meta?['timeSlot'] ??
        json['time'] ??
        meta?['time'];

    DateTime? parsedDate;
    String? parsedTime;

    if (rawScheduledDate != null || rawScheduledTime != null) {
      parsedDate = ScheduleTimeHelper.parseDate(rawScheduledDate);
      if (rawScheduledTime != null && rawScheduledTime.toString().trim().isNotEmpty) {
        parsedTime = ScheduleTimeHelper.formatTime12h(rawScheduledTime);
      } else if (rawScheduledDate != null && rawScheduledDate.toString().contains('T')) {
        final parsedIso = DateTime.tryParse(rawScheduledDate.toString());
        if (parsedIso != null) {
          final local = parsedIso.isUtc ? parsedIso.toLocal() : parsedIso;
          parsedTime = ScheduleTimeHelper.formatTime12h(local);
        }
      }
    }

    // Read referenceId directly. Do not extract the project request ID from the notification message when referenceId is available.
    final rawPrId = (json['referenceId'] ??
            json['projectRequestId'] ??
            meta?['referenceId'] ??
            meta?['projectRequestId'] ??
            meta?['rfqId'] ??
            meta?['requestId'])
        ?.toString();

    String? prId = (rawPrId != null && rawPrId.trim().isNotEmpty) ? rawPrId.trim() : null;
    String? extractedReqNum;

    if (prId == null) {
      final messageText = json['message']?.toString() ?? '';
      final titleText = json['title']?.toString() ?? '';
      final combinedText = '$titleText $messageText';
      final fxrMatch = RegExp(r'\b(FXR-\d{4}-\d+)\b', caseSensitive: false).firstMatch(combinedText);
      extractedReqNum = fxrMatch?.group(1);
      prId = extractedReqNum;
    }

    final sName = json['serviceName']?.toString() ??
        meta?['serviceName']?.toString() ??
        meta?['title']?.toString() ??
        json['title']?.toString() ??
        meta?['categoryName']?.toString() ??
        meta?['service']?.toString();

    final rNum = json['requestNumber']?.toString() ??
        meta?['requestNumber']?.toString() ??
        meta?['rfqNumber']?.toString() ??
        meta?['referenceNumber']?.toString() ??
        extractedReqNum;

    final pName = json['providerName']?.toString() ??
        meta?['providerName']?.toString() ??
        meta?['companyName']?.toString() ??
        meta?['provider']?.toString();

    final loc = json['location']?.toString() ??
        meta?['location']?.toString() ??
        meta?['address']?.toString() ??
        meta?['serviceLocation']?.toString();

    return NotificationModel(
      notificationId: (json['notificationId'] ?? json['_id'] ?? json['id'])?.toString(),
      title: json['title'] as String?,
      message: json['message'] as String?,
      type: json['type'] as String?,
      isRead: json['isRead'] == true,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      referenceId: prId,
      referenceType: (json['referenceType'] ?? meta?['referenceType'])?.toString(),
      metadata: meta,
      serviceName: sName,
      requestNumber: rNum,
      providerName: pName,
      location: loc,
      scheduledDate: parsedDate,
      scheduledTime: parsedTime,
    );
  }

  NotificationModel copyWith({
    String? notificationId,
    String? title,
    String? message,
    String? type,
    bool? isRead,
    DateTime? createdAt,
    String? referenceId,
    String? referenceType,
    Map<String, dynamic>? metadata,
    String? serviceName,
    String? requestNumber,
    String? providerName,
    String? location,
    DateTime? scheduledDate,
    String? scheduledTime,
  }) {
    return NotificationModel(
      notificationId: notificationId ?? this.notificationId,
      title: title ?? this.title,
      message: message ?? this.message,
      type: type ?? this.type,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
      referenceId: referenceId ?? this.referenceId,
      referenceType: referenceType ?? this.referenceType,
      metadata: metadata ?? this.metadata,
      serviceName: serviceName ?? this.serviceName,
      requestNumber: requestNumber ?? this.requestNumber,
      providerName: providerName ?? this.providerName,
      location: location ?? this.location,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      scheduledTime: scheduledTime ?? this.scheduledTime,
    );
  }
}
