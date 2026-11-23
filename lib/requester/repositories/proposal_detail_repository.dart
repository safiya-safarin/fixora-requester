import '../models/proposal_detail_model.dart';
import '../services/proposal_detail_service.dart';

class ProposalDetailRepository {
  final ProposalDetailService _service;

  ProposalDetailRepository(this._service);

  Future<ProposalDetailModel> getProposalDetail(String quotationId) async {
    return await _service.getProposalDetail(quotationId);
  }

  Future<void> acceptRfq(String rfqId) async {
    return await _service.acceptRfq(rfqId);
  }

  Future<void> rejectRfq(String rfqId, {String? rejectionReason}) async {
    return await _service.rejectRfq(rfqId, rejectionReason: rejectionReason);
  }
}
