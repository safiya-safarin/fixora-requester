class DomesticSupportContactModel {
  final String? email;
  final String? phone;
  final String? website;

  const DomesticSupportContactModel({this.email, this.phone, this.website});

  factory DomesticSupportContactModel.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> map = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;

    return DomesticSupportContactModel(
      email: map['email']?.toString(),
      phone: map['phone']?.toString() ?? map['phoneNumber']?.toString(),
      website: map['website']?.toString() ?? map['url']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    if (email != null) 'email': email,
    if (phone != null) 'phone': phone,
    if (website != null) 'website': website,
  };
}

class DomesticSupportTicketModel {
  final String id;
  final String subject;
  final String description;
  final String status;
  final String createdAt;
  final String? updatedAt;
  final String? ticketNumber;

  const DomesticSupportTicketModel({
    required this.id,
    required this.subject,
    required this.description,
    this.status = 'Open',
    required this.createdAt,
    this.updatedAt,
    this.ticketNumber,
  });

  factory DomesticSupportTicketModel.fromJson(Map<String, dynamic> json) {
    return DomesticSupportTicketModel(
      id: json['id']?.toString() ?? json['_id']?.toString() ?? '',
      subject: json['subject']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      status: json['status']?.toString() ?? 'Open',
      createdAt:
          json['createdAt']?.toString() ?? json['date']?.toString() ?? '',
      updatedAt: json['updatedAt']?.toString(),
      ticketNumber:
          json['ticketNumber']?.toString() ??
          json['reference']?.toString() ??
          json['id']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'subject': subject,
    'description': description,
    'status': status,
    'createdAt': createdAt,
    if (updatedAt != null) 'updatedAt': updatedAt,
    if (ticketNumber != null) 'ticketNumber': ticketNumber,
  };
}
