import '../services/site_visit_service.dart';

class SiteVisitRepository {
  final SiteVisitService _service;

  SiteVisitRepository({SiteVisitService? service})
    : _service = service ?? SiteVisitService();

  Future<dynamic> submitVisitingSchedule({
    required String projectRequestId,
    required String visitingDate,
    required String visitingTime,
    String? timeSlot,
    String? notes,
    String? description,
  }) async {
    return await _service.submitVisitingSchedule(
      projectRequestId: projectRequestId,
      visitingDate: visitingDate,
      visitingTime: visitingTime,
      timeSlot: timeSlot,
      notes: notes,
      description: description,
    );
  }
}
