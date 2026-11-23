import 'package:flutter/foundation.dart';
import '../repositories/submit_repository.dart';
import '../../shared/api/api_exception.dart';
import '../../shared/constants/api_list.dart';
import '../../shared/utils/shared_preferences_helper.dart';

class SubmitProvider with ChangeNotifier {
  final SubmitRepository _repository;

  SubmitProvider(this._repository);

  final bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isSubmitting = false;
  bool get isSubmitting => _isSubmitting;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  void _setSubmitting(bool value) {
    _isSubmitting = value;
    notifyListeners();
  }

  void _setError(String? message) {
    _errorMessage = message;
    notifyListeners();
  }

  Future<String?> submitProject(String projectRequestId) async {
    _setSubmitting(true);
    _setError(null);

    try {
      if (kDebugMode) {
        final token = await SharedPreferencesHelper.getToken();
        debugPrint('========== RFQ SUBMITTED ==========');
        debugPrint('Project ID: $projectRequestId');
        debugPrint('Endpoint: ${ApiList.submitProjectApi(projectRequestId)}');
        debugPrint('Authorization: Bearer $token');
      }

      final response = await _repository.submitProject(projectRequestId);

      if (kDebugMode) {
        debugPrint('Status Code: ${response.statusCode}');
        debugPrint('Response: ${response.data}');
        debugPrint('Request Number: ${response.data['data']['requestNumber']}');
      }

      final resData = response.data;
      String? reqNumber;
      if (resData is Map) {
        reqNumber =
            resData['data']?['requestNumber']?.toString() ??
            resData['requestNumber']?.toString() ??
            resData['data']?['_id']?.toString() ??
            resData['data']?['id']?.toString() ??
            resData['_id']?.toString();
      }

      _setSubmitting(false);
      return reqNumber;
    } on ApiException catch (e) {
      if (kDebugMode) {
        debugPrint('========== PROJECT SUBMIT ERROR ==========');
        debugPrint('Response Error: ${e.toString()}');
      }
      _setError(e.toString());
      _setSubmitting(false);
      return null;
    } catch (e) {
      if (kDebugMode) {
        print('Response Error: ${e.toString()}');
      }
      _setError('An unexpected error occurred while submitting.');
      _setSubmitting(false);
      return null;
    }
  }
}
