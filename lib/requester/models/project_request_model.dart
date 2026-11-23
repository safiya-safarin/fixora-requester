class ProjectRequestModel {
  final String categoryId;
  final String title;
  final String description;
  final String priority;
  final bool? isQuickFix;
  final String? quickFixSelectionDraftId;
  final double? quickFixSubtotal;
  final String? quickFixCurrency;
  final List<Map<String, dynamic>>? quickFixItems;

  ProjectRequestModel({
    required this.categoryId,
    required this.title,
    required this.description,
    required this.priority,
    this.isQuickFix,
    this.quickFixSelectionDraftId,
    this.quickFixSubtotal,
    this.quickFixCurrency,
    this.quickFixItems,
  });

  Map<String, dynamic> toJson() {
    return {
      'categoryId': categoryId,
      'title': title,
      'description': description,
      'priority': priority,
      if (isQuickFix != null) 'isQuickFix': isQuickFix,
      if (quickFixSelectionDraftId != null)
        'quickFixSelectionDraftId': quickFixSelectionDraftId,
      if (quickFixSubtotal != null) 'quickFixSubtotal': quickFixSubtotal,
      if (quickFixCurrency != null) 'quickFixCurrency': quickFixCurrency,
      if (quickFixItems != null) 'quickFixItems': quickFixItems,
    };
  }
}

class ProjectRequestResponse {
  final bool success;
  final String message;
  final String? projectRequestId;

  ProjectRequestResponse({
    required this.success,
    required this.message,
    this.projectRequestId,
  });

  factory ProjectRequestResponse.fromJson(Map<String, dynamic> json) {
    return ProjectRequestResponse(
      success: json['success'] ?? true,
      message: json['message'] ?? '',
      projectRequestId:
          json['data']?['projectRequestId']?.toString() ??
          json['data']?['id']?.toString() ??
          json['data']?['_id']?.toString() ??
          json['projectRequestId']?.toString() ??
          json['id']?.toString() ??
          json['_id']?.toString(),
    );
  }
}
