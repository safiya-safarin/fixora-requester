import 'package:flutter/foundation.dart';
import '../models/project_request_model.dart';
import '../repositories/project_request_repository.dart';
import '../../shared/api/api_exception.dart';
import '../../shared/utils/shared_preferences_helper.dart';

class ProjectRequestProvider with ChangeNotifier {
  final ProjectRequestRepository _repository;

  ProjectRequestProvider(this._repository);

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String? message) {
    _errorMessage = message;
    notifyListeners();
  }

  Future<String?> submitRequest(ProjectRequestModel request) async {
    _setLoading(true);
    _setError(null);

    // Retrieve token for debugging print
    final token = await SharedPreferencesHelper.getToken();

    try {
      final rawResponse = await _repository.submitProjectRequest(request);
      _setLoading(false);

      final parsedResponse = ProjectRequestResponse.fromJson(rawResponse.data);

      if (kDebugMode) {
        debugPrint('========== PROJECT REQUEST ==========');
        debugPrint("Selected Category ID: ${request.categoryId}");
        debugPrint("Project Request JSON: ${request.toJson()}");
        debugPrint('Authorization: Bearer $token');
        debugPrint('Response Code: ${rawResponse.statusCode}');
        debugPrint('Response Body: ${rawResponse.data}');
        debugPrint('Project Request ID: ${parsedResponse.projectRequestId}');
      }

      if (parsedResponse.projectRequestId == null ||
          parsedResponse.projectRequestId!.isEmpty) {
        _setError(
          parsedResponse.message.isNotEmpty
              ? parsedResponse.message
              : 'Backend did not return a valid project request ID.',
        );
        return null;
      }

      return parsedResponse.projectRequestId;
    } on ApiException catch (e) {
      if (kDebugMode) {
        debugPrint('========== PROJECT REQUEST ==========');
        debugPrint('Response Status: Error');
        debugPrint('Response Body: ${e.toString()}');
      }
      _setError(e.toString());
      _setLoading(false);
      return null;
    } catch (e) {
      if (kDebugMode) {
        print('Response Status: Error');
        print('Response Body: ${e.toString()}');
      }
      _setError('An unexpected error occurred.');
      _setLoading(false);
      return null;
    }
  }

  Future<bool> updateServiceLocation(
    String projectRequestId,
    dynamic request,
  ) async {
    _setLoading(true);
    _setError(null);

    final token = await SharedPreferencesHelper.getToken();

    try {
      final rawResponse = await _repository.updateServiceLocation(
        projectRequestId,
        request,
      );
      _setLoading(false);

      if (kDebugMode) {
        debugPrint('========== SERVICE LOCATION ==========');
        debugPrint('Project ID: $projectRequestId');
        debugPrint('Authorization: Bearer $token');
        debugPrint('Request Body: ${request.toJson()}');
        debugPrint('Response Status: ${rawResponse.statusCode}');
        debugPrint('Response Body: ${rawResponse.data}');
      }

      return true; // We don't need to parse anything specific unless the API says otherwise.
    } on ApiException catch (e) {
      if (kDebugMode) {
        debugPrint('========== SERVICE LOCATION ==========');
        debugPrint('Response Status: Error');
        debugPrint('Response Body: ${e.toString()}');
      }
      _setError(e.toString());
      _setLoading(false);
      return false;
    } catch (e) {
      if (kDebugMode) {
        print('Response Status: Error');
        print('Response Body: ${e.toString()}');
      }
      _setError('An unexpected error occurred.');
      _setLoading(false);
      return false;
    }
  }
}
