import 'package:flutter/foundation.dart';
import '../models/proposal_detail_model.dart';
import '../repositories/proposal_detail_repository.dart';

class ProposalDetailProvider with ChangeNotifier {
  final ProposalDetailRepository _repository;

  ProposalDetailProvider(this._repository);

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  ProposalDetailModel? _proposalDetail;
  ProposalDetailModel? get proposalDetail => _proposalDetail;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  String? _actionError;
  String? get actionError => _actionError;

  bool _isAccepting = false;
  bool get isAccepting => _isAccepting;

  bool _isRejecting = false;
  bool get isRejecting => _isRejecting;

  void _updateStatus(String newStatus) {
    if (_proposalDetail != null) {
      _proposalDetail = ProposalDetailModel(
        id: _proposalDetail!.id,
        rfqId: _proposalDetail!.rfqId,
        status: newStatus,
        providerName: _proposalDetail!.providerName,
        providerLogoUrl: _proposalDetail!.providerLogoUrl,
        isVerified: _proposalDetail!.isVerified,
        rating: _proposalDetail!.rating,
        reviewsCount: _proposalDetail!.reviewsCount,
        experienceYears: _proposalDetail!.experienceYears,
        isInsured: _proposalDetail!.isInsured,
        responseTime: _proposalDetail!.responseTime,
        serviceType: _proposalDetail!.serviceType,
        location: _proposalDetail!.location,
        startDate: _proposalDetail!.startDate,
        duration: _proposalDetail!.duration,
        terms: _proposalDetail!.terms,
        completedProjects: _proposalDetail!.completedProjects,
        scopeOfWork: _proposalDetail!.scopeOfWork,
        includedServices: _proposalDetail!.includedServices,
        labourCost: _proposalDetail!.labourCost,
        materialsCost: _proposalDetail!.materialsCost,
        serviceCharge: _proposalDetail!.serviceCharge,
        totalAmount: _proposalDetail!.totalAmount,
        achievementBadge: _proposalDetail!.achievementBadge,
      );
      notifyListeners();
    }
  }

  void clear() {
    _isLoading = false;
    _proposalDetail = null;
    _errorMessage = null;
    _actionError = null;
    _isAccepting = false;
    _isRejecting = false;
    notifyListeners();
  }

  Future<void> fetchProposalDetail(String quotationId) async {
    _isLoading = true;
    _errorMessage = null;
    _proposalDetail = null;
    notifyListeners();

    try {
      _proposalDetail = await _repository.getProposalDetail(quotationId);
    } catch (e) {
      _errorMessage = 'Failed to load proposal details.';
      _proposalDetail = null;
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> acceptProposal(String rfqId) async {
    _isAccepting = true;
    _actionError = null;
    notifyListeners();

    bool success = false;
    try {
      await _repository.acceptRfq(rfqId);
      _updateStatus('Accepted');
      success = true;
    } catch (e) {
      _handleError(e);
    } finally {
      _isAccepting = false;
      notifyListeners();
    }
    return success;
  }

  Future<bool> rejectProposal(String rfqId, {String? rejectionReason}) async {
    _isRejecting = true;
    _actionError = null;
    notifyListeners();

    bool success = false;
    try {
      await _repository.rejectRfq(rfqId, rejectionReason: rejectionReason);
      _updateStatus('Rejected');
      success = true;
    } catch (e) {
      _handleError(e);
    } finally {
      _isRejecting = false;
      notifyListeners();
    }
    return success;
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
    debugPrint('Proposal Action Error: $error');
  }
}
