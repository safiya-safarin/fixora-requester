import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import '../../shared/api/api_client.dart';
import '../../shared/api/api_exception.dart';
import '../models/site_visit_model.dart';
import '../repositories/site_visit_repository.dart';
import '../../shared/services/notification_navigation_handler.dart';

class SiteVisitProvider with ChangeNotifier {
  final SiteVisitRepository _repository;

  SiteVisitProvider({SiteVisitRepository? repository})
    : _repository = repository ?? SiteVisitRepository();

  bool _isSubmitting = false;
  bool get isSubmitting => _isSubmitting;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  SiteVisitModel? _activeVisitRequest;
  SiteVisitModel? get activeVisitRequest => _activeVisitRequest;

  SiteVisitModel? _scheduledUpcomingVisit;
  SiteVisitModel? get scheduledUpcomingVisit => _scheduledUpcomingVisit;

  bool _isNotificationDismissed = false;
  bool get isNotificationDismissed => _isNotificationDismissed;

  bool _isUpcomingNotificationDismissed = false;
  bool get isUpcomingNotificationDismissed => _isUpcomingNotificationDismissed;

  void setActiveVisitRequest(SiteVisitModel? visit) {
    _activeVisitRequest = visit;
    _isNotificationDismissed = false;
    notifyListeners();
  }

  void setScheduledUpcomingVisit(SiteVisitModel? visit) {
    _scheduledUpcomingVisit = visit;
    _isUpcomingNotificationDismissed = false;
    notifyListeners();
  }

  void dismissSiteVisitNotification() {
    _isNotificationDismissed = true;
    notifyListeners();
  }

  void dismissUpcomingNotification() {
    _isUpcomingNotificationDismissed = true;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> submitVisitingSchedule({
    required String projectRequestId,
    required DateTime selectedDate,
    required String timeSlot, // e.g. "10:00 AM - 12:00 PM" or "11:36 AM"
    required String visitingTime, // e.g. "10:00" or "11:36" (HH:mm)
    required String serviceName,
    String? requestNumber,
    String? providerName,
    String? location,
    String? notes,
    String? description,
  }) async {
    if (_isSubmitting) return false;

    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    // Ensure projectRequestId is resolved if it's a human-readable reference number
    String targetId = projectRequestId;
    final bool isHumanReadable =
        targetId.toUpperCase().startsWith('FXR-') ||
        targetId.toUpperCase().startsWith('#FXR-') ||
        targetId.toUpperCase().startsWith('RFQ-') ||
        targetId.toUpperCase().startsWith('#RFQ-') ||
        targetId.toUpperCase().startsWith('JOB-') ||
        targetId.toUpperCase().startsWith('#JOB-') ||
        targetId.toUpperCase().startsWith('COMM-') ||
        targetId.toUpperCase().startsWith('#COMM-');

    if (isHumanReadable && !RegExp(r'^[0-9a-fA-F]{24}$').hasMatch(targetId)) {
      final resolver =
          NotificationNavigationHandler.customProjectResolver ??
          NotificationNavigationHandler.defaultProjectResolver;
      try {
        final details = await resolver(targetId);
        final resolvedMongo =
            details?['_id']?.toString() ??
            details?['id']?.toString() ??
            details?['projectRequestId']?.toString() ??
            details?['rfqId']?.toString();
        if (resolvedMongo != null &&
            RegExp(r'^[0-9a-fA-F]{24}$').hasMatch(resolvedMongo)) {
          targetId = resolvedMongo;
        }
      } catch (e) {
        debugPrint(
          '[SiteVisitProvider] Error resolving targetId $targetId: $e',
        );
      }
    }

    // Verify targetId is not an unresolved human-readable number
    final bool stillHumanReadable =
        targetId.toUpperCase().startsWith('FXR-') ||
        targetId.toUpperCase().startsWith('#FXR-') ||
        targetId.toUpperCase().startsWith('RFQ-') ||
        targetId.toUpperCase().startsWith('#RFQ-') ||
        targetId.toUpperCase().startsWith('JOB-') ||
        targetId.toUpperCase().startsWith('#JOB-') ||
        targetId.toUpperCase().startsWith('COMM-') ||
        targetId.toUpperCase().startsWith('#COMM-');

    if (stillHumanReadable) {
      _errorMessage =
          'Could not resolve project request details for $targetId.';
      _isSubmitting = false;
      notifyListeners();
      return false;
    }

    final dateFormatted = DateFormat('yyyy-MM-dd').format(selectedDate);
    final effectiveDescription = description ?? notes;

    try {
      final response = await _repository.submitVisitingSchedule(
        projectRequestId: targetId,
        visitingDate: dateFormatted,
        visitingTime: visitingTime,
        timeSlot: timeSlot,
        notes: notes,
        description: effectiveDescription,
      );

      final isSuccess =
          response != null &&
          (response['success'] == true ||
              (response['success'] != false &&
                  (response['status'] == 200 || response['data'] != null)));

      if (isSuccess) {
        final backendData = response?['data'] is Map<String, dynamic>
            ? response['data'] as Map<String, dynamic>
            : null;
        final backendStatus =
            backendData?['status']?.toString() ??
            backendData?['visitingScheduleResponseStatus']?.toString() ??
            'Awaiting Provider Confirmation';

        final confirmedVisit = SiteVisitModel(
          projectRequestId: targetId,
          requestNumber: requestNumber,
          serviceName: serviceName,
          providerName: providerName,
          location: location,
          selectedDate: selectedDate,
          selectedTimeSlot: timeSlot,
          visitingTime: visitingTime,
          status: backendStatus,
          notes: effectiveDescription,
          description: effectiveDescription,
          submittedAt: DateTime.now(),
        );

        _scheduledUpcomingVisit = confirmedVisit;
        _activeVisitRequest = null;
        _isNotificationDismissed = true;
        _isUpcomingNotificationDismissed = false;
        _errorMessage = null;
        _isSubmitting = false;
        notifyListeners();
        return true;
      } else {
        final extracted = ApiClient.extractErrorMessage(response);
        String finalMsg = extracted.isNotEmpty
            ? extracted
            : (response?['message']?.toString() ??
                  'Failed to schedule site visit. Please try again.');
        if (finalMsg.trim().toLowerCase() == 'invalid value' ||
            finalMsg.trim().toLowerCase() == 'bad request: invalid value') {
          finalMsg = 'Please select a valid visit date and time.';
        }
        _errorMessage = finalMsg;
        _isSubmitting = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      debugPrint('Error submitting site visit schedule: $e');
      String msg;
      if (e is ApiException) {
        msg = e.message;
      } else {
        msg = e
            .toString()
            .replaceFirst(RegExp(r'^[A-Za-z0-9_]*Exception:\s*'), '')
            .trim();
      }

      if (msg.isEmpty ||
          msg.trim().toLowerCase() == 'invalid value' ||
          msg.trim().toLowerCase() == 'bad request: invalid value') {
        msg = 'Please select a valid visit date and time.';
      }

      _errorMessage = msg;
      _isSubmitting = false;
      notifyListeners();
      return false;
    }
  }
}
