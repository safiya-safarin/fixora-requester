import 'package:flutter/foundation.dart';
import '../repositories/schedule_repository.dart';
import '../../shared/api/api_exception.dart';
import '../../shared/constants/api_list.dart';

class ScheduleProvider with ChangeNotifier {
  final ScheduleRepository _repository;

  ScheduleProvider(this._repository);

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

  Future<bool> updateSchedule(String projectRequestId, dynamic request) async {
    _setLoading(true);
    _setError(null);

    try {
      if (kDebugMode) {
        debugPrint('========== SCHEDULE API ==========');
        debugPrint('Project Request ID: $projectRequestId');
        debugPrint('Endpoint: ${ApiList.updateScheduleApi(projectRequestId)}');
        debugPrint('Request: ${request.toJson()}');
      }

      await _repository.updateSchedule(projectRequestId, request);

      _setLoading(false);
      return true;
    } on ApiException catch (e) {
      if (kDebugMode) {
        debugPrint('========== SCHEDULE API ERROR ==========');
        debugPrint('Response Error: ${e.toString()}');
      }
      _setError(e.toString());
      _setLoading(false);
      return false;
    } catch (e) {
      if (kDebugMode) {
        print('Response Error: ${e.toString()}');
      }
      _setError('An unexpected error occurred.');
      _setLoading(false);
      return false;
    }
  }
}
