import '../../shared/utils/schedule_time_helper.dart';

class SiteVisitModel {
  final String projectRequestId;
  final String? requestNumber;
  final String serviceName;
  final String? providerName;
  final String? location;
  final DateTime? selectedDate;
  final String? selectedTimeSlot;
  final String? visitingTime; // HH:mm format for backend
  final String status;
  final String? notes;
  final String? description;
  final DateTime? submittedAt;

  SiteVisitModel({
    required this.projectRequestId,
    this.requestNumber,
    required this.serviceName,
    this.providerName,
    this.location,
    this.selectedDate,
    this.selectedTimeSlot,
    this.visitingTime,
    this.status = 'Awaiting Provider Confirmation',
    this.notes,
    this.description,
    this.submittedAt,
  });

  /// Serializes hour, minute, and AM/PM into strict 24-hour HH:mm
  /// Correctly handles midnight (12:00 AM -> 00:00) and noon (12:00 PM -> 12:00)
  static String formatVisitingTime24h(int hour, int minute, String period) {
    int hour24 = hour;
    if (period.toUpperCase() == 'PM' && hour24 != 12) {
      hour24 += 12;
    } else if (period.toUpperCase() == 'AM' && hour24 == 12) {
      hour24 = 0;
    }
    final hourStr = hour24.toString().padLeft(2, '0');
    final minStr = minute.toString().padLeft(2, '0');
    return '$hourStr:$minStr';
  }

  /// Serializes date strictly into yyyy-MM-dd
  static String formatDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  factory SiteVisitModel.fromJson(Map<String, dynamic> json) {
    final rawDate =
        json['visitingDate'] ??
        json['selectedDate'] ??
        json['date'] ??
        json['dateAndTime'];
    final desc = json['description']?.toString() ?? json['notes']?.toString();
    final rawSlot =
        json['timeSlot']?.toString() ??
        json['selectedTimeSlot']?.toString() ??
        json['visitingTime']?.toString() ??
        json['scheduledTime']?.toString();
    final rawVisiting =
        json['visitingTime']?.toString() ?? json['scheduledTime']?.toString();

    DateTime? parsedDate;
    String? parsedSlot;
    String? parsedVisiting;

    if (rawDate != null) {
      parsedDate = ScheduleTimeHelper.parseDate(rawDate);
    }

    if (rawSlot != null && rawSlot.trim().isNotEmpty) {
      parsedSlot = ScheduleTimeHelper.formatTime12h(rawSlot);
      parsedVisiting = rawVisiting ?? ScheduleTimeHelper.formatTime24h(rawSlot);
    } else if (rawDate != null && rawDate.toString().contains('T')) {
      final parsedIso = DateTime.tryParse(rawDate.toString());
      if (parsedIso != null) {
        final local = parsedIso.isUtc ? parsedIso.toLocal() : parsedIso;
        parsedSlot = ScheduleTimeHelper.formatTime12h(local);
        parsedVisiting = ScheduleTimeHelper.formatTime24h(local);
      }
    }

    return SiteVisitModel(
      projectRequestId:
          json['projectRequestId']?.toString() ??
          json['_id']?.toString() ??
          json['id']?.toString() ??
          '',
      requestNumber:
          json['requestNumber']?.toString() ?? json['rfqNumber']?.toString(),
      serviceName:
          json['serviceName']?.toString() ??
          json['categoryName']?.toString() ??
          'Service Request',
      providerName:
          json['providerName']?.toString() ?? json['companyName']?.toString(),
      location: json['location']?.toString() ?? json['address']?.toString(),
      selectedDate: parsedDate,
      selectedTimeSlot: parsedSlot,
      visitingTime: parsedVisiting,
      status: json['status']?.toString() ?? 'Awaiting Provider Confirmation',
      notes: desc,
      description: desc,
      submittedAt: json['submittedAt'] != null
          ? DateTime.tryParse(json['submittedAt'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'projectRequestId': projectRequestId,
      'requestNumber': requestNumber,
      'serviceName': serviceName,
      'providerName': providerName,
      'location': location,
      'visitingDate': selectedDate != null ? formatDate(selectedDate!) : null,
      'visitingTime': visitingTime,
      'timeSlot': selectedTimeSlot,
      'status': status,
      'notes': notes ?? description,
      'description': description ?? notes,
      'submittedAt': submittedAt?.toIso8601String(),
    };
  }

  SiteVisitModel copyWith({
    String? projectRequestId,
    String? requestNumber,
    String? serviceName,
    String? providerName,
    String? location,
    DateTime? selectedDate,
    String? selectedTimeSlot,
    String? visitingTime,
    String? status,
    String? notes,
    String? description,
    DateTime? submittedAt,
  }) {
    final effectiveDesc =
        description ?? notes ?? this.description ?? this.notes;
    return SiteVisitModel(
      projectRequestId: projectRequestId ?? this.projectRequestId,
      requestNumber: requestNumber ?? this.requestNumber,
      serviceName: serviceName ?? this.serviceName,
      providerName: providerName ?? this.providerName,
      location: location ?? this.location,
      selectedDate: selectedDate ?? this.selectedDate,
      selectedTimeSlot: selectedTimeSlot ?? this.selectedTimeSlot,
      visitingTime: visitingTime ?? this.visitingTime,
      status: status ?? this.status,
      notes: effectiveDesc,
      description: effectiveDesc,
      submittedAt: submittedAt ?? this.submittedAt,
    );
  }
}
