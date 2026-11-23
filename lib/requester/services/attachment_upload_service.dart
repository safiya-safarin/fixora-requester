import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb, kDebugMode, debugPrint;
import 'package:http_parser/http_parser.dart';
import '../../shared/api/api_client.dart';
import '../../shared/constants/api_list.dart';
import '../../shared/models/upload_file_data.dart';

class AttachmentUploadService {
  final ApiClient _apiClient;

  AttachmentUploadService(this._apiClient);

  Future<dynamic> uploadAttachments(
    String projectRequestId,
    List<UploadFileData> files, {
    ProgressCallback? onSendProgress,
  }) async {
    final Stopwatch totalStopwatch = Stopwatch()..start();
    final Stopwatch prepStopwatch = Stopwatch()..start();

    final formData = FormData();

    for (var file in files) {
      final MediaType mediaType = MediaType.parse(file.mimeType);

      if (kIsWeb && file.bytes != null) {
        formData.files.add(
          MapEntry(
            'files',
            MultipartFile.fromBytes(
              file.bytes!,
              filename: file.name,
              contentType: mediaType,
            ),
          ),
        );
      } else {
        formData.files.add(
          MapEntry(
            'files',
            await MultipartFile.fromFile(
              file.path,
              filename: file.name,
              contentType: mediaType,
            ),
          ),
        );
      }
    }

    prepStopwatch.stop();
    debugPrint(
      '[UPLOAD] Preparation & FormData creation completed in ${prepStopwatch.elapsedMilliseconds} ms',
    );

    // Custom Options for Attachment Upload (5-minute send/receive timeouts specifically for large files)
    final uploadOptions = Options(
      sendTimeout: const Duration(minutes: 5),
      receiveTimeout: const Duration(minutes: 5),
    );

    final Stopwatch networkStopwatch = Stopwatch();
    final Stopwatch backendStopwatch = Stopwatch();
    bool isTransferComplete = false;

    void wrappedProgress(int sent, int total) {
      if (sent >= total && !isTransferComplete) {
        isTransferComplete = true;
        if (networkStopwatch.isRunning) networkStopwatch.stop();
        backendStopwatch.start();
        debugPrint(
          '[UPLOAD] Network transfer completed in ${(networkStopwatch.elapsedMilliseconds / 1000).toStringAsFixed(2)}s ($sent bytes transferred)',
        );
        debugPrint('[UPLOAD] Waiting for backend response/processing...');
      }
      onSendProgress?.call(sent, total);
    }

    int retries = 0;
    const int maxRetries = 2;
    dynamic response;

    while (retries <= maxRetries) {
      try {
        if (retries > 0) {
          debugPrint(
            '[UPLOAD] Retrying upload attempt $retries of $maxRetries...',
          );
          await Future.delayed(Duration(seconds: retries * 2));
        }

        isTransferComplete = false;
        networkStopwatch.reset();
        backendStopwatch.reset();

        debugPrint('[UPLOAD] Network transfer started');
        networkStopwatch.start();

        response = await _apiClient.post(
          ApiList.uploadAttachmentsApi(projectRequestId),
          data: formData,
          returnFullResponse: true,
          onSendProgress: wrappedProgress,
          options: uploadOptions,
        );

        if (backendStopwatch.isRunning) backendStopwatch.stop();
        totalStopwatch.stop();

        final double backendTimeSec = backendStopwatch.elapsedMilliseconds > 0
            ? backendStopwatch.elapsedMilliseconds / 1000
            : 0.0;
        final double totalTimeSec = totalStopwatch.elapsedMilliseconds / 1000;

        debugPrint(
          '[UPLOAD] Backend processing completed in ${backendTimeSec.toStringAsFixed(2)}s',
        );
        debugPrint(
          '[UPLOAD] Total upload time: ${totalTimeSec.toStringAsFixed(2)}s',
        );

        if (kDebugMode) {
          debugPrint('========== ATTACHMENT UPLOAD RESPONSE ==========');
          if (response is Response) {
            debugPrint('Status Code: ${response.statusCode}');
            debugPrint('Response Body: ${response.data}');
          } else {
            debugPrint('Response Body: $response');
          }
          debugPrint('================================================');
        }

        return response;
      } on DioException catch (e) {
        if (backendStopwatch.isRunning) backendStopwatch.stop();
        if (networkStopwatch.isRunning) networkStopwatch.stop();

        // Retry only transient network timeouts/connection errors (not 4xx errors)
        final bool isTransient =
            e.type == DioExceptionType.connectionTimeout ||
            e.type == DioExceptionType.sendTimeout ||
            e.type == DioExceptionType.receiveTimeout ||
            e.type == DioExceptionType.connectionError;

        if (isTransient && retries < maxRetries) {
          retries++;
          debugPrint(
            '[UPLOAD] Transient network error encountered: ${e.message}. Retrying...',
          );
          continue;
        }

        totalStopwatch.stop();
        debugPrint(
          '[UPLOAD] Upload failed after ${totalStopwatch.elapsed.inSeconds}s: $e',
        );
        rethrow;
      } catch (e) {
        totalStopwatch.stop();
        debugPrint('[UPLOAD] Unexpected error during upload: $e');
        rethrow;
      }
    }

    return response;
  }
}
