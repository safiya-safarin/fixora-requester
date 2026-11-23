import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../../../shared/api/api_client.dart';
import '../../../shared/api/api_exception.dart';
import '../../constants/commercial_api_list.dart';
import '../../models/commercial/enterprise_verification_model.dart';

class EnterpriseVerificationProvider with ChangeNotifier {
  final ApiClient? apiClient;

  VerificationStatus _status = VerificationStatus.notStarted;
  List<VerificationDocument> _documents = [];
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  EnterpriseVerificationProvider({this.apiClient}) {
    _initializeDefaultDocuments();
  }

  VerificationStatus get status => _status;
  List<VerificationDocument> get documents => _documents;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;

  static const int maxFileSizeBytes = 10 * 1024 * 1024; // 10 MB
  static const List<String> supportedExtensions = ['jpg', 'jpeg', 'png', 'pdf'];

  bool get canSubmit =>
      _documents.isNotEmpty && _documents.every((doc) => doc.isUploaded);

  void _initializeDefaultDocuments() {
    _documents = [
      const VerificationDocument(
        id: 'doc_biz_reg',
        type: 'business_registration',
        title: 'Business Registration',
        fileName: '',
      ),
      const VerificationDocument(
        id: 'doc_tax_id',
        type: 'tax_id',
        title: 'Tax ID Document',
        fileName: '',
      ),
      const VerificationDocument(
        id: 'doc_address_proof',
        type: 'proof_of_address',
        title: 'Proof of Address',
        fileName: '',
      ),
    ];
  }

  void clear() {
    _status = VerificationStatus.notStarted;
    _initializeDefaultDocuments();
    _isLoading = false;
    _isSubmitting = false;
    _errorMessage = null;
    notifyListeners();
  }

  /// Maps internal lowercase type to documented backend type
  static String toBackendType(String type) {
    final clean = type.toLowerCase().replaceAll('_', '');
    if (clean == 'businessregistration') {
      return 'BUSINESS_REGISTRATION';
    } else if (clean == 'taxid') {
      return 'TAX_ID';
    } else if (clean == 'proofofaddress') {
      return 'PROOF_OF_ADDRESS';
    }
    return type.toUpperCase();
  }

  /// Matches types loosely across lowercase and UPPERCASE formats
  static bool typeMatches(String typeA, String typeB) {
    final a = typeA.toLowerCase().replaceAll('_', '');
    final b = typeB.toLowerCase().replaceAll('_', '');
    return a == b;
  }

  VerificationDocument? getDocument(String type) {
    try {
      return _documents.firstWhere((d) => typeMatches(d.type, type));
    } catch (_) {
      return null;
    }
  }

  void setDocumentFile(
    String type,
    String fileName, {
    String? filePath,
    int? fileSize,
    String? fileUrl,
    String? id,
  }) {
    final index = _documents.indexWhere((d) => typeMatches(d.type, type));
    if (index != -1) {
      _documents[index] = _documents[index].copyWith(
        id: id ?? _documents[index].id,
        fileName: fileName,
        filePath: filePath,
        fileSize: fileSize,
        fileUrl: fileUrl,
        isUploaded: fileName.trim().isNotEmpty,
        uploadedAt: DateTime.now(),
      );
      notifyListeners();
    }
  }

  void removeDocumentFile(String type) {
    final index = _documents.indexWhere((d) => typeMatches(d.type, type));
    if (index != -1) {
      _documents[index] = _documents[index].copyWith(
        fileName: '',
        filePath: null,
        fileSize: null,
        fileUrl: null,
        isUploaded: false,
        uploadedAt: null,
      );
      notifyListeners();
    }
  }

  void setStatus(VerificationStatus newStatus) {
    _status = newStatus;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // 1. GET /api/ecommerce/verification (Verification state & draft)
  // ---------------------------------------------------------------------------
  Future<EnterpriseVerificationModel?> fetchVerification() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final client = apiClient;
      if (client != null) {
        final response = await client.get(CommercialApiList.verification);
        if (response != null) {
          final data = (response is Response) ? response.data : response;
          final jsonMap = data is Map<String, dynamic>
              ? (data['data'] is Map<String, dynamic>
                    ? data['data'] as Map<String, dynamic>
                    : data)
              : <String, dynamic>{};

          if (jsonMap.isNotEmpty) {
            final model = EnterpriseVerificationModel.fromJson(jsonMap);
            _status = model.status;
            if (model.documents.isNotEmpty) {
              _syncDocumentsWithServer(model.documents);
            }
            return model;
          }
        }
      }
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = 'Failed to load verification: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // 2. POST /api/ecommerce/verification/start (Create draft / start)
  // ---------------------------------------------------------------------------
  Future<bool> startVerification() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final client = apiClient;
      if (client != null) {
        final response = await client.post(CommercialApiList.verificationStart);
        if (response != null) {
          _status = VerificationStatus.pending;
          _isLoading = false;
          notifyListeners();
          return true;
        }
      }
      _status = VerificationStatus.pending;
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      _errorMessage = 'Failed to start verification: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // 3. GET /api/ecommerce/verification/documents (List uploaded documents)
  // ---------------------------------------------------------------------------
  Future<List<VerificationDocument>> fetchDocuments() async {
    final client = apiClient;
    if (client == null) return _documents;

    try {
      final response = await client.get(
        CommercialApiList.verificationDocuments,
      );
      if (response != null) {
        final data = (response is Response) ? response.data : response;
        final rawList = data is Map<String, dynamic>
            ? (data['documents'] ?? data['data'])
            : (data is List ? data : null);

        if (rawList is List) {
          final serverDocs = rawList
              .whereType<Map<String, dynamic>>()
              .map((d) => VerificationDocument.fromJson(d))
              .toList();
          _syncDocumentsWithServer(serverDocs);
        }
      }
    } catch (e) {
      debugPrint('[EnterpriseVerificationProvider] fetchDocuments error: $e');
    }
    return _documents;
  }

  // ---------------------------------------------------------------------------
  // 4. POST /api/ecommerce/verification/documents (Upload single document)
  // ---------------------------------------------------------------------------
  Future<bool> uploadDocument(
    String type, {
    required String fileName,
    String? filePath,
    int? fileSize,
    List<int>? fileBytes,
  }) async {
    final ext = fileName.split('.').last.toLowerCase();
    if (!supportedExtensions.contains(ext)) {
      _errorMessage =
          'Invalid format. Allowed formats: JPG, JPEG, PNG, and PDF.';
      notifyListeners();
      return false;
    }

    if (fileSize != null && fileSize > maxFileSizeBytes) {
      _errorMessage = 'File size exceeds maximum allowed 10 MB limit.';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final client = apiClient;
      if (client != null) {
        final backendType = toBackendType(type);
        MultipartFile multipartFile;
        if (filePath != null &&
            filePath.isNotEmpty &&
            File(filePath).existsSync()) {
          multipartFile = await MultipartFile.fromFile(
            filePath,
            filename: fileName,
          );
        } else if (fileBytes != null) {
          multipartFile = MultipartFile.fromBytes(
            fileBytes,
            filename: fileName,
          );
        } else {
          // Update local state if file path is reference
          setDocumentFile(
            type,
            fileName,
            filePath: filePath,
            fileSize: fileSize,
          );
          _isLoading = false;
          notifyListeners();
          return true;
        }

        final formData = FormData.fromMap({
          'file': multipartFile,
          'type': backendType,
          'documentType': backendType,
        });

        final response = await client.post(
          CommercialApiList.verificationDocuments,
          data: formData,
        );

        if (response != null) {
          final data = (response is Response) ? response.data : response;
          final docData = data is Map<String, dynamic>
              ? (data['data'] is Map<String, dynamic> ? data['data'] : data)
              : null;
          final uploadedDoc = docData != null
              ? VerificationDocument.fromJson(docData as Map<String, dynamic>)
              : null;

          setDocumentFile(
            type,
            fileName,
            filePath: filePath,
            fileSize: fileSize,
            fileUrl: uploadedDoc?.fileUrl,
            id: uploadedDoc?.id,
          );
          _isLoading = false;
          notifyListeners();
          return true;
        }
      }

      setDocumentFile(type, fileName, filePath: filePath, fileSize: fileSize);
      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      _errorMessage = 'Document upload failed: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // 5. DELETE /api/ecommerce/verification/documents/:documentId
  // ---------------------------------------------------------------------------
  Future<bool> deleteDocument(String type) async {
    final doc = getDocument(type);
    if (doc == null) return false;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final client = apiClient;
      if (client != null && doc.id.isNotEmpty && !doc.id.startsWith('doc_')) {
        await client.delete(CommercialApiList.verificationDocument(doc.id));
      }
      removeDocumentFile(type);
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      _errorMessage = 'Failed to delete document: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // 6. POST /api/ecommerce/verification/submit (Submit when all 3 docs ready)
  // ---------------------------------------------------------------------------
  Future<bool> submitVerification() async {
    if (!canSubmit) {
      _errorMessage = 'Please upload all 3 required documents.';
      notifyListeners();
      return false;
    }

    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final client = apiClient;
      if (client != null) {
        final payload = {
          'documents': _documents.map((d) {
            return {
              'id': d.id,
              'type': toBackendType(d.type),
              'fileName': d.fileName,
              if (d.fileUrl != null) 'fileUrl': d.fileUrl,
            };
          }).toList(),
        };

        await client.post(CommercialApiList.verificationSubmit, data: payload);
      }

      _status = VerificationStatus.inProgress;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // 7. GET /api/ecommerce/verification/status (Current verification status)
  // ---------------------------------------------------------------------------
  Future<void> fetchVerificationStatus({bool isAccountVerified = false}) async {
    if (isAccountVerified) {
      _status = VerificationStatus.approved;
      notifyListeners();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final client = apiClient;
      if (client != null) {
        final response = await client.get(CommercialApiList.verificationStatus);
        if (response != null) {
          final data = (response is Response) ? response.data : response;
          final jsonMap = data is Map<String, dynamic>
              ? (data['data'] is Map<String, dynamic>
                    ? data['data'] as Map<String, dynamic>
                    : data)
              : <String, dynamic>{};

          if (jsonMap.isNotEmpty) {
            final model = EnterpriseVerificationModel.fromJson(jsonMap);
            _status = model.status;
            if (model.documents.isNotEmpty) {
              _syncDocumentsWithServer(model.documents);
            }
          }
        }
      }
    } on ApiException catch (e) {
      if (e.statusCode != 404) {
        _errorMessage = e.message;
      }
    } catch (_) {
      // Backend status unavailable, preserves current status
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _syncDocumentsWithServer(List<VerificationDocument> serverDocs) {
    for (final sDoc in serverDocs) {
      final index = _documents.indexWhere(
        (d) => typeMatches(d.type, sDoc.type),
      );
      if (index != -1) {
        _documents[index] = _documents[index].copyWith(
          id: sDoc.id,
          fileName: sDoc.fileName,
          fileUrl: sDoc.fileUrl,
          fileSize: sDoc.fileSize,
          isUploaded: sDoc.isUploaded || sDoc.fileName.isNotEmpty,
          uploadedAt: sDoc.uploadedAt,
        );
      } else {
        _documents.add(sDoc);
      }
    }
  }
}
