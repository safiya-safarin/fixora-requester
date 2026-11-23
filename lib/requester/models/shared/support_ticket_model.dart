class SupportTicketRequest {
  final String subject;
  final String category;
  final String description;

  const SupportTicketRequest({
    required this.subject,
    required this.category,
    required this.description,
  });

  Map<String, dynamic> toJson() {
    return {
      'subject': subject,
      'category': category,
      'description': description,
    };
  }
}

class SupportTicketResponse {
  final bool success;
  final String? ticketNumber;
  final String message;

  const SupportTicketResponse({
    required this.success,
    this.ticketNumber,
    required this.message,
  });

  factory SupportTicketResponse.fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    return SupportTicketResponse(
      success: json['success'] == true,
      ticketNumber: data is Map<String, dynamic>
          ? (data['ticketNumber'] ?? data['id'] ?? data['referenceNumber'])
                ?.toString()
          : (json['ticketNumber'] ?? json['ticketId'])?.toString(),
      message: json['message']?.toString() ?? 'Ticket created successfully',
    );
  }
}
