import 'package:flutter/material.dart';

class HomeServiceItem {
  final String id;
  final String title;
  final String subtitle;
  final String altSubtitle;
  final String category;
  final List<String> categories;
  final List<String> keywords;
  final Color bgColor;
  final Color borderColor;
  final String imageAsset;
  final IconData icon;
  final Color iconColor;

  const HomeServiceItem({
    required this.id,
    required this.title,
    required this.subtitle,
    this.altSubtitle = '',
    required this.category,
    this.categories = const [],
    this.keywords = const [],
    required this.bgColor,
    required this.borderColor,
    required this.imageAsset,
    required this.icon,
    required this.iconColor,
  });

  bool matchesCategory(String categoryFilter) {
    final filter = categoryFilter.trim().toLowerCase();
    if (filter.isEmpty || filter == 'all') {
      return true;
    }
    if (category.toLowerCase() == filter) {
      return true;
    }
    if (categories.any((c) => c.toLowerCase() == filter)) {
      return true;
    }
    // Also match aliases e.g. "HVAC/AC" vs "AC & HVAC", "Electrical" vs "Electrician"
    if (filter == 'cleaning' && category.toLowerCase().contains('clean')) {
      return true;
    }
    if (filter == 'plumbing' && category.toLowerCase().contains('plumb')) {
      return true;
    }
    if (filter == 'electrical' &&
        (category.toLowerCase().contains('electr') ||
            categories.any((c) => c.toLowerCase().contains('electr')))) {
      return true;
    }
    if ((filter == 'ac & hvac' || filter == 'hvac/ac') &&
        (category.toLowerCase().contains('ac') ||
            category.toLowerCase().contains('hvac') ||
            categories.any((c) => c.toLowerCase().contains('ac')))) {
      return true;
    }
    if (filter == 'it solutions' &&
        (category.toLowerCase().contains('it') ||
            categories.any((c) => c.toLowerCase().contains('it')))) {
      return true;
    }
    return false;
  }

  bool matchesSearchQuery(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) {
      return true;
    }

    // 1. Check keywords
    for (final kw in keywords) {
      final kwLower = kw.toLowerCase();
      if (kwLower == q || kwLower.startsWith(q)) return true;
      if (q.length >= 3 && kwLower.contains(q)) return true;
    }

    // 2. Check title words
    final titleWords = title
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .split(RegExp(r'\s+'));
    for (final w in titleWords) {
      if (w == q || w.startsWith(q)) return true;
      if (q.length >= 3 && w.contains(q)) return true;
    }

    // 3. Check category & categories
    if (category.toLowerCase() == q ||
        category.toLowerCase().startsWith(q) ||
        categories.any((c) => c.toLowerCase() == q || c.toLowerCase().startsWith(q))) {
      return true;
    }

    // 4. Check subtitle words
    final subWords = subtitle
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .split(RegExp(r'\s+'));
    for (final w in subWords) {
      if (w == q || w.startsWith(q)) return true;
      if (q.length >= 3 && w.contains(q)) return true;
    }

    return false;
  }
}
