import 'package:flutter/foundation.dart';
import '../../shared/models/rfq_details_model.dart';
import '../repositories/rfq_repository.dart';

class RfqDetailsProvider with ChangeNotifier {
  final RfqRepository _repository;

  RfqDetailsProvider({RfqRepository? repository})
    : _repository = repository ?? RfqRepository();

  // ─── State ────────────────────────────────────────────────────────────────

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  RfqDetailsModel? _rfqDetails;
  RfqDetailsModel? get rfqDetails => _rfqDetails;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  String? _actionError;
  String? get actionError => _actionError;

  bool _isAccepting = false;
  bool get isAccepting => _isAccepting;

  bool _isRejecting = false;
  bool get isRejecting => _isRejecting;

  // ─── Fetch ────────────────────────────────────────────────────────────────

  void clear() {
    _isLoading = false;
    _rfqDetails = null;
    _errorMessage = null;
    _actionError = null;
    _isAccepting = false;
    _isRejecting = false;
    notifyListeners();
  }

  void setRfqDetails(RfqDetailsModel details) {
    _rfqDetails = details;
    _isLoading = false;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> fetchRfqDetails(String rfqId, {bool isProvider = false}) async {
    debugPrint(
      'ProposalDetail: START fetchRfqDetails(rfqId=$rfqId, isProvider=$isProvider)',
    );
    _isLoading = true;
    _errorMessage = null;
    _rfqDetails = null;
    notifyListeners();

    try {
      debugPrint('ProposalDetail: API request started');
      _rfqDetails = await _repository.getRfqDetails(rfqId);
      debugPrint('ProposalDetail: API response received');
      debugPrint(
        'ProposalDetail: Data mapped successfully — status=${_rfqDetails?.status}',
      );
    } catch (e) {
      debugPrint('ProposalDetail: API error: $e');
      _errorMessage = 'Failed to load proposal details. Please try again.';
      _rfqDetails = null;
    } finally {
      _isLoading = false;
      debugPrint('ProposalDetail: Loading completed');
      notifyListeners();
    }
  }

  // ─── Actions ──────────────────────────────────────────────────────────────

  /// Accepts a proposal. Only the button loading state changes — the screen
  /// is NOT reloaded via a full fetchRfqDetails call after success.
  Future<bool> acceptProposal(String rfqId) async {
    if (_isAccepting) return false; // Prevent duplicate taps
    _isAccepting = true;
    _actionError = null;
    notifyListeners();

    bool success = false;
    try {
      debugPrint('ProposalDetail: Accepting proposal rfqId=$rfqId');
      await _repository.acceptRfq(rfqId);
      // Update status locally — no full-screen reload needed.
      _updateStatus('Accepted');
      success = true;
      debugPrint('ProposalDetail: Accept succeeded');
    } catch (e) {
      _handleError(e);
    } finally {
      // ALWAYS reset the accepting flag — whether success or error.
      _isAccepting = false;
      notifyListeners();
    }
    return success;
  }

  /// Rejects a proposal. Only the button loading state changes — the screen
  /// is NOT reloaded via a full fetchRfqDetails call after success.
  Future<bool> rejectProposal(String rfqId, {String? rejectionReason}) async {
    if (_isRejecting) return false; // Prevent duplicate taps
    _isRejecting = true;
    _actionError = null;
    notifyListeners();

    bool success = false;
    try {
      debugPrint('ProposalDetail: Rejecting proposal rfqId=$rfqId');
      await _repository.rejectRfq(rfqId, rejectionReason: rejectionReason);
      // Update status locally — no full-screen reload needed.
      _updateStatus('Rejected');
      success = true;
      debugPrint('ProposalDetail: Reject succeeded');
    } catch (e) {
      _handleError(e);
    } finally {
      // ALWAYS reset the rejecting flag — whether success or error.
      _isRejecting = false;
      notifyListeners();
    }
    return success;
  }

  // ─── Helpers ──────────────────────────────────────────────────────────────

  /// Updates the proposal status in-place without triggering a full API
  /// reload. This prevents the entire screen from re-entering loading state
  /// after the user accepts or rejects.
  void _updateStatus(String newStatus) {
    if (_rfqDetails == null) return;

    // RfqDetailsModel is immutable — create a replacement preserving all
    // existing fields and updating only status.
    _rfqDetails = RfqDetailsModel(
      rfqId: _rfqDetails!.rfqId,
      rfqNumber: _rfqDetails!.rfqNumber,
      requestNumber: _rfqDetails!.requestNumber,
      companyName: _rfqDetails!.companyName,
      companyEmail: _rfqDetails!.companyEmail,
      categoryName: _rfqDetails!.categoryName,
      projectTitle: _rfqDetails!.projectTitle,
      description: _rfqDetails!.description,
      amount: _rfqDetails!.amount,
      currency: _rfqDetails!.currency,
      estimatedDuration: _rfqDetails!.estimatedDuration,
      hourlyRate: _rfqDetails!.hourlyRate,
      labourCost: _rfqDetails!.labourCost,
      materialCost: _rfqDetails!.materialCost,
      serviceCharge: _rfqDetails!.serviceCharge,
      tax: _rfqDetails!.tax,
      discount: _rfqDetails!.discount,
      remarks: _rfqDetails!.remarks,
      status: newStatus, // ← only field that changes
      sentAt: _rfqDetails!.sentAt,
      createdAt: _rfqDetails!.createdAt,
      updatedAt: _rfqDetails!.updatedAt,
      location: _rfqDetails!.location,
      frequency: _rfqDetails!.frequency,
      dateAndTime: _rfqDetails!.dateAndTime,
      budgetRange: _rfqDetails!.budgetRange,
      requirements: _rfqDetails!.requirements,
      attachments: _rfqDetails!.attachments,
      providerResponses: _rfqDetails!.providerResponses,
      rfqDetails: _rfqDetails!.rfqDetails,
      companyDetails: _rfqDetails!.companyDetails,
      projectDetails: _rfqDetails!.projectDetails,
      quotationDetails: _rfqDetails!.quotationDetails,
      timeline: _rfqDetails!.timeline,
    );
    notifyListeners();
  }

  void _handleError(dynamic error) {
    final errorString = error.toString().toLowerCase();
    if (errorString.contains('403') || errorString.contains('forbidden')) {
      _actionError = 'You don\'t have permission to perform this action.';
    } else if (errorString.contains('404') ||
        errorString.contains('not found')) {
      _actionError = 'Proposal not found.';
    } else if (errorString.contains('409') ||
        errorString.contains('conflict')) {
      _actionError = 'This proposal has already been processed.';
    } else {
      _actionError = 'Unable to process proposal. Please try again.';
    }
    debugPrint('ProposalDetail: Action error: $error');
  }
}
