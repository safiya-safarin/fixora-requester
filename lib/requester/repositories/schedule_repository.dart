import '../services/schedule_service.dart';

class ScheduleRepository {
  final ScheduleService _service;

  ScheduleRepository(this._service);

  Future<dynamic> updateSchedule(
    String projectRequestId,
    dynamic request,
  ) async {
    return await _service.updateSchedule(projectRequestId, request);
  }
}
