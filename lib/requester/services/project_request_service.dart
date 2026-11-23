import '../../shared/api/api_client.dart';
import '../models/project_request_model.dart';
import '../../shared/constants/api_list.dart';
import '../../shared/services/notification_navigation_handler.dart';

class ProjectRequestService {
  final ApiClient _apiClient;

  ProjectRequestService([ApiClient? apiClient])
    : _apiClient = apiClient ?? ApiClient();

  Future<dynamic> submitProjectRequest(ProjectRequestModel request) async {
    final response = await _apiClient.post(
      ApiList.projectRequestApi,
      data: request.toJson(),
      returnFullResponse: true,
    );
    return response;
  }

  Future<dynamic> updateServiceLocation(
    String projectRequestId,
    dynamic request,
  ) async {
    final response = await _apiClient.put(
      ApiList.updateServiceLocationApi(projectRequestId),
      data: request.toJson(),
      returnFullResponse: true,
    );
    return response;
  }

  /// GET /api/project-request/:id
  /// Reuses NotificationNavigationHandler resolution to preserve the 6 schedule fields:
  /// requestNumber, visitingScheduleRequestStatus, visitingScheduleRequestedAt,
  /// visitingScheduleNotificationStatus, requesterVisitingSchedule, visitingScheduleResponseStatus
  Future<Map<String, dynamic>?> getProjectRequestDetails(String id) async {
    return await NotificationNavigationHandler.defaultProjectResolver(
      id,
      apiClient: _apiClient,
    );
  }
}
