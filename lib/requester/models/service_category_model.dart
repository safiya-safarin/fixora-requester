class ServiceCategoryModel {
  final String id;
  final String name;
  final String icon;
  final String? description;
  final bool isActive;

  ServiceCategoryModel({
    required this.id,
    required this.name,
    required this.icon,
    this.description,
    required this.isActive,
  });

  factory ServiceCategoryModel.fromJson(Map<String, dynamic> json) {
    return ServiceCategoryModel(
      id: json['_id'] ?? json['id'] ?? '',
      name: json['name'] ?? '',
      icon: json['icon'] ?? '',
      description: json['description'] ?? json['subtitle'],
      isActive: json['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'name': name,
      'icon': icon,
      if (description != null) 'description': description,
      'isActive': isActive,
    };
  }
}
