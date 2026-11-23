import '../../shared/api/api_client.dart';
import '../../shared/constants/api_list.dart';

class ScheduleService {
  final ApiClient _apiClient;

  ScheduleService(this._apiClient);

  Future<dynamic> updateSchedule(
    String projectRequestId,
    dynamic request,
  ) async {
    final response = await _apiClient.put(
      ApiList.updateScheduleApi(projectRequestId),
      data: request.toJson(),
      returnFullResponse: true,
    );
    return response;
  }
}
