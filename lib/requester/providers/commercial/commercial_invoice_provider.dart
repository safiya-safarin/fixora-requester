import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import '../../../shared/api/api_client.dart';
import '../../../shared/api/api_exception.dart';
import '../../constants/commercial_api_list.dart';
import '../../models/commercial/commercial_invoice_model.dart';

class CommercialInvoiceProvider extends ChangeNotifier {
  final ApiClient? apiClient;

  List<CommercialInvoiceModel> _invoices = [];
  CommercialInvoiceSummaryModel? _summary;
  bool _isLoading = false;
  String? _errorMessage;
  String _searchQuery = '';
  String? _statusFilter; // 'PAID', 'PENDING', 'OVERDUE'
  int _currentPage = 1;
  int _totalPages = 1;

  bool _isDownloadingPdf = false;
  double _downloadProgress = 0.0;
  String? _downloadMessage;

  bool _isSendingEmail = false;

  List<CommercialInvoiceModel> get invoices => _invoices;
  CommercialInvoiceSummaryModel? get summary => _summary;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;
  String? get statusFilter => _statusFilter;
  int get currentPage => _currentPage;
  int get totalPages => _totalPages;

  bool get isDownloadingPdf => _isDownloadingPdf;
  double get downloadProgress => _downloadProgress;
  String? get downloadMessage => _downloadMessage;
  bool get isSendingEmail => _isSendingEmail;

  @visibleForTesting
  void setInvoicesForTesting(List<CommercialInvoiceModel> testInvoices) {
    _invoices = testInvoices;
    _isLoading = false;
    _errorMessage = null;
    notifyListeners();
  }

  List<CommercialInvoiceModel> get filteredInvoices {
    var list = _invoices;
    if (_statusFilter != null && _statusFilter!.isNotEmpty) {
      final filterUpper = _statusFilter!.toUpperCase();
      list = list
          .where((inv) => inv.status.name.toUpperCase() == filterUpper)
          .toList();
    }
    if (_searchQuery.trim().isNotEmpty) {
      final q = _searchQuery.trim().toLowerCase();
      list = list.where((inv) {
        return inv.invoiceNumber.toLowerCase().contains(q) ||
            inv.status.name.toLowerCase().contains(q) ||
            (inv.billedToCompany?.toLowerCase().contains(q) ?? false);
      }).toList();
    }
    return list;
  }

  CommercialInvoiceProvider({this.apiClient}) {
    if (apiClient == null) {
      _invoices = List.from(_seedInvoices);
    } else {
      fetchInvoices();
      fetchInvoiceSummary();
    }
  }

  static List<CommercialInvoiceModel> get _seedInvoices => [
    CommercialInvoiceModel(
      id: 'inv_42',
      invoiceNumber: '#INV-2026-042',
      status: CommercialInvoiceStatus.overdue,
      amount: 1250.00,
      currency: '£',
      dueDate: '10 May 2026',
      issueDate: '26 Apr 2026',
      billedToCompany: 'Acme Dynamics Ltd.',
      items: [
        CommercialInvoiceItemModel(
          title: 'Emergency Electrical Maintenance',
          quantityDescription: 'Qty: 1 × £1,250.00',
          amount: 1250.00,
        ),
      ],
      subtotal: 1250.00,
    ),
    CommercialInvoiceModel(
      id: 'inv_39',
      invoiceNumber: '#INV-2026-039',
      status: CommercialInvoiceStatus.pending,
      amount: 450.00,
      currency: '£',
      dueDate: '28 May 2026',
      issueDate: '14 May 2026',
      billedToCompany: 'Acme Dynamics Ltd.',
      items: [
        CommercialInvoiceItemModel(
          title: 'HVAC Air Filter Replacement & Diagnostics',
          quantityDescription: 'Qty: 1 × £450.00',
          amount: 450.00,
        ),
      ],
      subtotal: 450.00,
    ),
    CommercialInvoiceModel(
      id: 'inv_31',
      invoiceNumber: '#INV-2026-031',
      status: CommercialInvoiceStatus.paid,
      amount: 820.50,
      currency: '£',
      paidDate: '15 Apr 2026',
      issueDate: '10 Apr 2026',
      transactionId: 'TXN-9941-PL',
      billedToCompany: 'Acme Dynamics Ltd.',
      items: [
        CommercialInvoiceItemModel(
          title: 'Quarterly Plumbing & Water Pressure Audit',
          quantityDescription: 'Qty: 1 × £820.50',
          amount: 820.50,
        ),
      ],
      subtotal: 820.50,
    ),
    CommercialInvoiceModel(
      id: 'inv_24',
      invoiceNumber: '#INV-2026-024',
      status: CommercialInvoiceStatus.paid,
      amount: 195.00,
      currency: '£',
      paidDate: '02 Apr 2026',
      issueDate: '28 Mar 2026',
      transactionId: 'TXN-6642-SN',
      billedToCompany: 'Acme Dynamics Ltd.',
      items: [
        CommercialInvoiceItemModel(
          title: 'Sanitization & Commercial Waste Disposal',
          quantityDescription: 'Qty: 1 × £195.00',
          amount: 195.00,
        ),
      ],
      subtotal: 195.00,
    ),
    CommercialInvoiceModel(
      id: 'inv_01',
      invoiceNumber: '#INV-2026-001',
      status: CommercialInvoiceStatus.paid,
      amount: 2450.00,
      currency: '£',
      paidDate: '14 May 2026',
      issueDate: '12 May 2026',
      transactionId: 'TXN-8829-XQ',
      billedToCompany: 'Acme Dynamics Ltd.',
      items: [
        CommercialInvoiceItemModel(
          title: 'Strategic Brand Identity',
          quantityDescription: 'Qty: 1 × £1,500.00',
          amount: 1500.00,
        ),
      ],
      subtotal: 2450.00,
    ),
  ];

  // ---------------------------------------------------------------------------
  // 1. GET /api/ecommerce/invoices (Listing with search, status, pagination, sorting)
  // ---------------------------------------------------------------------------
  Future<void> fetchInvoices({
    int page = 1,
    int limit = 20,
    String? status,
    String? search,
    String? sortBy,
    String? order,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final client = apiClient;
      if (client == null) {
        if (_invoices.isEmpty) {
          _invoices = List.from(_seedInvoices);
        }
        _isLoading = false;
        notifyListeners();
        return;
      }

      final queryParams = <String, dynamic>{'page': page, 'limit': limit};
      final activeSearch = search ?? _searchQuery;
      if (activeSearch.trim().isNotEmpty) {
        queryParams['search'] = activeSearch.trim();
      }
      final activeStatus = status ?? _statusFilter;
      if (activeStatus != null && activeStatus.isNotEmpty) {
        queryParams['status'] = activeStatus.toUpperCase();
      }
      if (sortBy != null && sortBy.isNotEmpty) {
        queryParams['sortBy'] = sortBy;
      }
      if (order != null && order.isNotEmpty) {
        queryParams['order'] = order;
      }

      final response = await client.get(
        CommercialApiList.invoices,
        queryParameters: queryParams,
      );

      if (response != null) {
        final data = (response is Response) ? response.data : response;
        final dynamic rawList;
        if (data is List) {
          rawList = data;
        } else if (data is Map<String, dynamic>) {
          rawList = data['invoices'] ?? data['data'] ?? [];
          if (data['totalPages'] != null) {
            _totalPages = (data['totalPages'] as num).toInt();
          }
          if (data['page'] != null) {
            _currentPage = (data['page'] as num).toInt();
          }
        } else {
          rawList = [];
        }

        if (rawList is List) {
          final parsedList = rawList
              .whereType<Map<String, dynamic>>()
              .map((e) => CommercialInvoiceModel.fromJson(e))
              .toList();

          if (page == 1) {
            _invoices = parsedList;
          } else {
            _invoices.addAll(parsedList);
          }
          _currentPage = page;
          _isLoading = false;
          notifyListeners();
          return;
        }
      }
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = 'Failed to load invoices. Please check your connection.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // 2. GET /api/ecommerce/invoices/summary (Summary metrics: total, paid, pending, overdue)
  // ---------------------------------------------------------------------------
  Future<CommercialInvoiceSummaryModel?> fetchInvoiceSummary() async {
    final client = apiClient;
    if (client == null) return null;

    try {
      final response = await client.get(CommercialApiList.invoiceSummary);
      if (response != null) {
        final data = (response is Response) ? response.data : response;
        final jsonMap = data is Map<String, dynamic>
            ? (data['summary'] is Map<String, dynamic>
                  ? data['summary'] as Map<String, dynamic>
                  : (data['data'] is Map<String, dynamic>
                        ? data['data'] as Map<String, dynamic>
                        : data))
            : null;

        if (jsonMap != null) {
          _summary = CommercialInvoiceSummaryModel.fromJson(jsonMap);
          notifyListeners();
          return _summary;
        }
      }
    } catch (e) {
      debugPrint('[CommercialInvoiceProvider] fetchInvoiceSummary error: $e');
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // 3. GET /api/ecommerce/invoices/:invoiceId (Full invoice details)
  // ---------------------------------------------------------------------------
  Future<CommercialInvoiceModel?> fetchInvoiceDetails(String invoiceId) async {
    final client = apiClient;
    if (client == null) return getInvoiceById(invoiceId);

    try {
      final response = await client.get(CommercialApiList.invoice(invoiceId));
      if (response != null) {
        final data = (response is Response) ? response.data : response;
        final jsonMap = data is Map<String, dynamic>
            ? (data['invoice'] is Map<String, dynamic>
                  ? data['invoice'] as Map<String, dynamic>
                  : (data['data'] is Map<String, dynamic>
                        ? data['data'] as Map<String, dynamic>
                        : data))
            : null;

        if (jsonMap != null) {
          final invoice = CommercialInvoiceModel.fromJson(jsonMap);
          final idx = _invoices.indexWhere((inv) => inv.id == invoiceId);
          if (idx != -1) {
            _invoices[idx] = invoice;
            notifyListeners();
          }
          return invoice;
        }
      }
    } catch (e) {
      debugPrint('[CommercialInvoiceProvider] fetchInvoiceDetails error: $e');
    }
    return getInvoiceById(invoiceId);
  }

  CommercialInvoiceModel? getInvoiceById(String id) {
    try {
      return _invoices.firstWhere((inv) => inv.id == id);
    } catch (_) {
      return null;
    }
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setStatusFilter(String? status) {
    _statusFilter = status;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // 4. GET /api/ecommerce/invoices/:invoiceId/pdf (Private PDF download)
  // ---------------------------------------------------------------------------
  Future<({bool success, String message, String? path})> downloadInvoicePdf(
    CommercialInvoiceModel invoice,
  ) async {
    _isDownloadingPdf = true;
    _downloadProgress = 0.0;
    _downloadMessage = 'Preparing invoice PDF...';
    notifyListeners();

    try {
      final client = apiClient;
      if (client != null) {
        final dir = await getApplicationDocumentsDirectory();
        final fileName = '${invoice.invoiceNumber.replaceAll('#', '')}.pdf';
        final savePath = '${dir.path}/$fileName';

        try {
          await client.download(
            CommercialApiList.invoicePdf(invoice.id),
            savePath,
            onReceiveProgress: (received, total) {
              if (total > 0) {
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
              message: 'Invoice PDF saved to documents.',
              path: savePath,
            );
          }
        } catch (e) {
          debugPrint(
            '[CommercialInvoiceProvider] PDF endpoint failed, checking direct URL: $e',
          );
        }
      }

      // Check direct PDF URL if provided on invoice
      final directPdf = invoice.pdfUrl;
      if (directPdf != null && directPdf.isNotEmpty) {
        final dir = await getApplicationDocumentsDirectory();
        final fileName = '${invoice.invoiceNumber.replaceAll('#', '')}.pdf';
        final savePath = '${dir.path}/$fileName';

        final dio = Dio();
        await dio.download(
          directPdf,
          savePath,
          onReceiveProgress: (received, total) {
            if (total > 0) {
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
          message: 'Invoice PDF downloaded successfully.',
          path: savePath,
        );
      }

      _isDownloadingPdf = false;
      _downloadProgress = 0.0;
      _downloadMessage = null;
      notifyListeners();

      return (
        success: false,
        message:
            'Invoice PDF download is currently unavailable from the server.',
        path: null,
      );
    } catch (e) {
      _isDownloadingPdf = false;
      _downloadProgress = 0.0;
      _downloadMessage = null;
      notifyListeners();

      return (success: false, message: 'Download failed: $e', path: null);
    }
  }

  // ---------------------------------------------------------------------------
  // 5. POST /api/ecommerce/invoices/:invoiceId/send-email (Email dispatch)
  // ---------------------------------------------------------------------------
  Future<({bool success, String message})> sendInvoiceEmail(
    CommercialInvoiceModel invoice, {
    String? targetEmail,
  }) async {
    _isSendingEmail = true;
    notifyListeners();

    try {
      final client = apiClient;
      if (client != null) {
        final payload = <String, dynamic>{};
        if (targetEmail != null && targetEmail.trim().isNotEmpty) {
          payload['email'] = targetEmail.trim();
        }

        final response = await client.post(
          CommercialApiList.invoiceSendEmail(invoice.id),
          data: payload,
        );

        if (response != null) {
          _isSendingEmail = false;
          notifyListeners();
          return (
            success: true,
            message:
                'Invoice sent successfully to ${targetEmail ?? 'your email'}.',
          );
        }
      }

      _isSendingEmail = false;
      notifyListeners();
      return (
        success: false,
        message:
            'Invoice email service is currently unavailable on the backend.',
      );
    } on ApiException catch (e) {
      _isSendingEmail = false;
      notifyListeners();
      return (success: false, message: e.message);
    } catch (e) {
      _isSendingEmail = false;
      notifyListeners();
      return (success: false, message: 'Failed to send email: $e');
    }
  }

  // Legacy transition payment method for UI compatibility
  Future<({bool success, String message})> payInvoice(String invoiceId) async {
    final idx = _invoices.indexWhere((inv) => inv.id == invoiceId);
    if (idx != -1) {
      final current = _invoices[idx];
      final now = DateTime.now();
      final paidDateStr = '${now.day} ${_monthName(now.month)} ${now.year}';
      final updated = current.copyWith(
        status: CommercialInvoiceStatus.paid,
        paidDate: paidDateStr,
        transactionId:
            current.transactionId ??
            'TXN-${now.millisecondsSinceEpoch.toString().substring(7)}',
      );
      _invoices[idx] = updated;
      notifyListeners();
      return (success: true, message: 'Payment processed successfully!');
    }
    return (success: false, message: 'Invoice not found.');
  }

  static String _monthName(int month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return months[(month - 1).clamp(0, 11)];
  }
}
