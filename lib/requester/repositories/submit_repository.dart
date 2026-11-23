import '../services/submit_service.dart';

class SubmitRepository {
  final SubmitService _service;

  SubmitRepository(this._service);

  Future<dynamic> submitProject(String projectRequestId) async {
    return await _service.submitProject(projectRequestId);
  }
}
