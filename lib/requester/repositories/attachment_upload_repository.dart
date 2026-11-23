import 'package:dio/dio.dart';
import '../services/attachment_upload_service.dart';
import '../../shared/models/upload_file_data.dart';

class AttachmentUploadRepository {
  final AttachmentUploadService _service;

  AttachmentUploadRepository(this._service);

  Future<dynamic> uploadAttachments(
    String projectRequestId,
    List<UploadFileData> files, {
    ProgressCallback? onSendProgress,
  }) async {
    return await _service.uploadAttachments(
      projectRequestId,
      files,
      onSendProgress: onSendProgress,
    );
  }
}
