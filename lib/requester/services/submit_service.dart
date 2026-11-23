import '../../shared/api/api_client.dart';
import '../../shared/constants/api_list.dart';

class SubmitService {
  final ApiClient _apiClient;

  SubmitService(this._apiClient);

  Future<dynamic> submitProject(String projectRequestId) async {
    final response = await _apiClient.post(
      ApiList.submitProjectApi(projectRequestId),
      returnFullResponse: true,
    );
    return response;
  }
}
