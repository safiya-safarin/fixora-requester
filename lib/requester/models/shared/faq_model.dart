import 'package:flutter/material.dart';

class FaqItemModel {
  final String id;
  final String question;
  final String answer;
  final String category;
  final IconData icon;
  final Color iconBgColor;
  final Color iconColor;
  final List<String>? steps;
  final String? shortDescription;

  const FaqItemModel({
    required this.id,
    required this.question,
    required this.answer,
    required this.category,
    required this.icon,
    required this.iconBgColor,
    required this.iconColor,
    this.steps,
    this.shortDescription,
  });

  factory FaqItemModel.fromJson(Map<String, dynamic> json) {
    return FaqItemModel(
      id: json['id']?.toString() ?? '',
      question: json['question']?.toString() ?? '',
      answer: json['answer']?.toString() ?? '',
      category: json['category']?.toString() ?? 'General',
      icon: Icons.help_outline,
      iconBgColor: const Color(0xFFDBEAFE),
      iconColor: const Color(0xFF2563EB),
      steps: json['steps'] != null ? List<String>.from(json['steps']) : null,
      shortDescription: json['shortDescription']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'question': question,
      'answer': answer,
      'category': category,
      if (steps != null) 'steps': steps,
      if (shortDescription != null) 'shortDescription': shortDescription,
    };
  }
}
