import 'package:flutter/foundation.dart';
import '../repositories/attachment_upload_repository.dart';
import '../../shared/api/api_exception.dart';
import '../../shared/constants/api_list.dart';
import '../../shared/models/upload_file_data.dart';

class AttachmentUploadProvider with ChangeNotifier {
  final AttachmentUploadRepository _repository;

  AttachmentUploadProvider(this._repository);

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isPreparing = false;
  bool get isPreparing => _isPreparing;

  double _uploadProgress = 0.0;
  double get uploadProgress => _uploadProgress;

  String _statusMessage = '';
  String get statusMessage => _statusMessage;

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

  void _updateProgress(int sent, int total) {
    if (total > 0) {
      _uploadProgress = sent / total;
      _isPreparing = false;
      if (sent < total) {
        _statusMessage =
            'Uploading attachments... ${(_uploadProgress * 100).toInt()}%';
      } else {
        _statusMessage = 'Processing upload...';
      }
      notifyListeners();
    }
  }

  Future<bool> uploadAttachments(
    String projectRequestId,
    List<UploadFileData> files,
  ) async {
    _setLoading(true);
    _setError(null);
    _uploadProgress = 0.0;
    _isPreparing = true;
    _statusMessage = 'Preparing files...';
    notifyListeners();

    try {
      debugPrint('========== ATTACHMENT UPLOAD ==========');
      debugPrint('Platform: ${kIsWeb ? 'Web' : 'Mobile (Android/iOS)'}');
      debugPrint('Project Request ID: $projectRequestId');
      debugPrint('Endpoint: ${ApiList.uploadAttachmentsApi(projectRequestId)}');
      debugPrint('Number of files: ${files.length}');

      for (var file in files) {
        debugPrint(
          '[UPLOAD] ${file.name} → ${file.formattedSize} (${file.mimeType})',
        );
      }
      debugPrint('=========================================');

      await _repository.uploadAttachments(
        projectRequestId,
        files,
        onSendProgress: _updateProgress,
      );

      _uploadProgress = 1.0;
      _statusMessage = 'Upload complete!';
      _setLoading(false);
      return true;
    } on ApiException catch (e) {
      debugPrint('========== ATTACHMENT UPLOAD ERROR ==========');
      debugPrint('Response Error: ${e.toString()}');
      _setError(e.toString());
      _setLoading(false);
      return false;
    } catch (e) {
      debugPrint('Response Error: ${e.toString()}');
      _setError('An unexpected error occurred during attachment upload.');
      _setLoading(false);
      return false;
    }
  }
}
