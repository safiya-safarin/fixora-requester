import '../models/project_request_model.dart';
import '../services/project_request_service.dart';

class ProjectRequestRepository {
  final ProjectRequestService _service;

  ProjectRequestRepository(this._service);

  Future<dynamic> submitProjectRequest(ProjectRequestModel request) async {
    return await _service.submitProjectRequest(request);
  }

  Future<dynamic> updateServiceLocation(
    String projectRequestId,
    dynamic request,
  ) async {
    return await _service.updateServiceLocation(projectRequestId, request);
  }

  /// GET /api/project-request/:id
  Future<Map<String, dynamic>?> getProjectRequestDetails(String id) async {
    return await _service.getProjectRequestDetails(id);
  }
}
