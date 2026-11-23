import 'package:flutter/foundation.dart';
import '../../shared/api/api_client.dart';
import '../../shared/constants/api_list.dart';
import '../models/rfq_list_model.dart';
import '../../shared/models/rfq_details_model.dart';

class RfqRepository {
  final ApiClient _apiClient = ApiClient();

  Future<List<RfqListModel>> getRfqs() async {
    // 1. Fetch both project requests and RFQs concurrently
    final results = await Future.wait([
      _apiClient.get(ApiList.myProjectRequestsApi).catchError((e) {
        debugPrint('Error fetching my-requests: $e');
        return null;
      }),
      _apiClient.get(ApiList.requesterRfqsApi).catchError((e) {
        debugPrint('Error fetching requester rfqs: $e');
        return null;
      }),
    ]);

    final List<RfqListModel> combinedList = [];
    final Set<String> seenIds = {};

    // 2. Process RFQ proposals first (they have higher specificity if quoted)
    final rfqResponse = results[1];
    if (rfqResponse != null && rfqResponse['success'] == true) {
      final List<dynamic> data = rfqResponse['data'] ?? [];
      for (final item in data) {
        if (item is Map<String, dynamic>) {
          final model = RfqListModel.fromJson(item);
          if (model.rfqId.isNotEmpty) {
            seenIds.add(model.rfqId);
          }
          if (model.requestNumber != null && model.requestNumber!.isNotEmpty) {
            seenIds.add(model.requestNumber!);
          }
          if (model.rfqNumber != null && model.rfqNumber!.isNotEmpty) {
            seenIds.add(model.rfqNumber!);
          }
          combinedList.add(model);
        }
      }
    }

    // 3. Process submitted project requests (both Quick Fix and normal RFQs)
    final projectRequestResponse = results[0];
    if (projectRequestResponse != null &&
        projectRequestResponse['success'] == true) {
      final List<dynamic> data = projectRequestResponse['data'] ?? [];
      for (final item in data) {
        if (item is Map<String, dynamic>) {
          final model = RfqListModel.fromJson(item);
          final id = model.rfqId;
          final reqNo = model.requestNumber;
          final rfqNo = model.rfqNumber;

          // Deduplicate if already present in RFQs
          final bool isDuplicate =
              (id.isNotEmpty && seenIds.contains(id)) ||
              (reqNo != null && reqNo.isNotEmpty && seenIds.contains(reqNo)) ||
              (rfqNo != null && rfqNo.isNotEmpty && seenIds.contains(rfqNo));

          if (!isDuplicate) {
            if (id.isNotEmpty) seenIds.add(id);
            if (reqNo != null && reqNo.isNotEmpty) seenIds.add(reqNo);
            if (rfqNo != null && rfqNo.isNotEmpty) seenIds.add(rfqNo);
            combinedList.add(model);
          }
        }
      }
    }

    // Sort by sentAt descending (newest first)
    combinedList.sort((a, b) {
      final aDate = a.sentAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bDate = b.sentAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bDate.compareTo(aDate);
    });

    return combinedList;
  }

  Future<RfqDetailsModel> getRfqDetails(String rfqId) async {
    try {
      final response = await _apiClient.get(
        ApiList.requesterRfqDetailsApi(rfqId),
      );
      if (response != null &&
          response['success'] == true &&
          response['data'] != null) {
        return RfqDetailsModel.fromJson(response['data']);
      }
    } catch (e) {
      debugPrint('getRfqDetails failed from requesterRfqDetailsApi: $e');
    }

    try {
      final prResponse = await _apiClient.get(
        '${ApiList.projectRequestApi}/$rfqId',
      );
      if (prResponse != null &&
          prResponse['success'] == true &&
          prResponse['data'] != null) {
        return RfqDetailsModel.fromJson(prResponse['data']);
      }
    } catch (e) {
      debugPrint('getRfqDetails failed from projectRequestApi: $e');
    }

    throw Exception('Failed to load Job details');
  }

  Future<void> acceptRfq(String rfqId) async {
    await _apiClient.put(ApiList.acceptRequesterRfqApi(rfqId));
  }

  Future<void> rejectRfq(String rfqId, {String? rejectionReason}) async {
    final body = (rejectionReason != null && rejectionReason.trim().isNotEmpty)
        ? {'rejectionReason': rejectionReason.trim()}
        : null;
    await _apiClient.put(ApiList.rejectRequesterRfqApi(rfqId), data: body);
  }
}
