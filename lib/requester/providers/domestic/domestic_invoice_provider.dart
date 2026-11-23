import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import '../../models/domestic/domestic_invoice_model.dart';
import '../../../shared/api/api_client.dart';
import '../../../shared/api/api_exception.dart';
import '../../constants/domestic_api_list.dart';

class DomesticInvoiceProvider extends ChangeNotifier {
  final ApiClient? apiClient;

  List<DomesticInvoiceModel> _invoices = [];
  bool _isLoading = false;
  String? _errorMessage;

  bool _isDownloadingPdf = false;
  double _downloadProgress = 0.0;
  String? _downloadMessage;

  List<DomesticInvoiceModel> get invoices => _invoices;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isFeatureUnavailable =>
      _errorMessage != null &&
      (_errorMessage!.contains('501') ||
          _errorMessage!.toLowerCase().contains('unavailable'));

  bool get isDownloadingPdf => _isDownloadingPdf;
  double get downloadProgress => _downloadProgress;
  String? get downloadMessage => _downloadMessage;

  @visibleForTesting
  void setInvoicesForTesting(List<DomesticInvoiceModel> invoices) {
    _invoices = invoices;
    _isLoading = false;
    _errorMessage = null;
    notifyListeners();
  }

  DomesticInvoiceProvider({this.apiClient}) {
    fetchInvoices();
  }

  Future<void> fetchInvoices() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final client = apiClient;
      if (client != null) {
        try {
          final response = await client.get(DomesticApiList.invoices);
          if (response != null) {
            final data = (response is Response) ? response.data : response;
            final dynamic rawList = (data is List)
                ? data
                : (data is Map<String, dynamic>
                      ? (data['invoices'] ?? data['data'] ?? [])
                      : []);
            if (rawList is List && rawList.isNotEmpty) {
              _invoices = rawList
                  .whereType<Map<String, dynamic>>()
                  .map((e) => DomesticInvoiceModel.fromJson(e))
                  .toList();
              _isLoading = false;
              notifyListeners();
              return;
            }
          }
        } on ApiException catch (e) {
          _invoices = [];
          if (e.statusCode == 501) {
            _errorMessage =
                'Invoice service is currently unavailable. The backend invoice API is not yet implemented (HTTP 501).';
          } else {
            _errorMessage = e.message;
          }
          _isLoading = false;
          notifyListeners();
          return;
        } catch (e) {
          _invoices = [];
          _errorMessage =
              'Invoice service is currently unavailable. The backend invoice API is not yet implemented (HTTP 501).';
          _isLoading = false;
          notifyListeners();
          return;
        }
      }

      // No hardcoded sample invoices in production as per strict specification
      _invoices = [];
    } catch (e) {
      _errorMessage = 'Failed to load invoices. Please check your connection.';
      _invoices = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  DomesticInvoiceModel? getInvoiceById(String id) {
    try {
      return _invoices.firstWhere((inv) => inv.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<DomesticInvoiceModel?> fetchInvoiceDetails(String id) async {
    final client = apiClient;
    if (client != null) {
      try {
        final response = await client.get(DomesticApiList.invoice(id));
        if (response != null) {
          final resData = (response is Response) ? response.data : response;
          final data = resData is Map<String, dynamic>
              ? (resData['invoice'] is Map<String, dynamic>
                    ? resData['invoice'] as Map<String, dynamic>
                    : (resData['data'] is Map<String, dynamic>
                          ? resData['data'] as Map<String, dynamic>
                          : resData))
              : <String, dynamic>{};
          if (data.isNotEmpty) {
            return DomesticInvoiceModel.fromJson(data);
          }
        }
      } catch (_) {
        // Fall back to memory list
      }
    }
    return getInvoiceById(id);
  }

  Future<({bool success, String message, String? path})> downloadInvoicePdf(
    DomesticInvoiceModel invoice,
  ) async {
    _isDownloadingPdf = true;
    _downloadProgress = 0.0;
    _downloadMessage = 'Preparing download...';
    notifyListeners();

    try {
      // 1. Direct PDF URL if provided by backend
      final targetUrl = invoice.pdfUrl;
      if (targetUrl != null && targetUrl.isNotEmpty) {
        final dir = await getApplicationDocumentsDirectory();
        final savePath =
            '${dir.path}/${invoice.invoiceNumber.replaceAll('#', '')}.pdf';

        final dio = Dio();
        await dio.download(
          targetUrl,
          savePath,
          onReceiveProgress: (received, total) {
            if (total != -1) {
              _downloadProgress = received / total;
              notifyListeners();
            }
          },
        );

        _isDownloadingPdf = false;
        _downloadProgress = 1.0;
        _downloadMessage = 'Downloaded successfully.';
        notifyListeners();
        return (
          success: true,
          message: 'Invoice PDF downloaded to $savePath',
          path: savePath,
        );
      }

      // 2. Attempt backend invoice download endpoint
      final client = apiClient;
      if (client != null) {
        try {
          final dir = await getApplicationDocumentsDirectory();
          final savePath =
              '${dir.path}/${invoice.invoiceNumber.replaceAll('#', '')}.pdf';

          await client.download(
            DomesticApiList.downloadInvoice(invoice.id),
            savePath,
            onReceiveProgress: (received, total) {
              if (total != -1) {
                _downloadProgress = received / total;
                notifyListeners();
              }
            },
          );

          if (await File(savePath).exists()) {
            _isDownloadingPdf = false;
            _downloadProgress = 1.0;
            _downloadMessage = 'Downloaded successfully.';
            notifyListeners();
            return (
              success: true,
              message: 'Invoice PDF downloaded successfully.',
              path: savePath,
            );
          }
        } catch (_) {
          // Backend download endpoint not implemented / 501
        }
      }

      _isDownloadingPdf = false;
      _downloadProgress = 0.0;
      _downloadMessage = null;
      notifyListeners();

      return (
        success: false,
        message:
            'Invoice PDF download is currently unavailable. The backend PDF service is not yet implemented (HTTP 501).',
        path: null,
      );
    } catch (e) {
      _isDownloadingPdf = false;
      _downloadProgress = 0.0;
      _downloadMessage = null;
      notifyListeners();
      return (
        success: false,
        message: 'Download failed: ${e.toString()}',
        path: null,
      );
    }
  }
}
