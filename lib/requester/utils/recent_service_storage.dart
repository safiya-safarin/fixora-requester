import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/service_category_model.dart';
import '../../shared/utils/shared_preferences_helper.dart';

/// Lightweight model for a persisted recently-used category entry.
class RecentServiceEntry {
  final String categoryId;
  final String categoryName;

  const RecentServiceEntry({
    required this.categoryId,
    required this.categoryName,
  });

  Map<String, dynamic> toJson() => {
    'categoryId': categoryId,
    'categoryName': categoryName,
  };

  factory RecentServiceEntry.fromJson(Map<String, dynamic> json) {
    return RecentServiceEntry(
      categoryId: json['categoryId']?.toString() ?? '',
      categoryName: json['categoryName']?.toString() ?? '',
    );
  }

  factory RecentServiceEntry.fromCategory(ServiceCategoryModel category) {
    return RecentServiceEntry(
      categoryId: category.id,
      categoryName: category.name,
    );
  }

  /// Converts back to a [ServiceCategoryModel] so a recent-tap is treated
  /// identically to a normal category selection.
  ServiceCategoryModel toServiceCategoryModel() {
    return ServiceCategoryModel(
      id: categoryId,
      name: categoryName,
      icon: '',
      isActive: true,
    );
  }

  bool get isValid => categoryId.isNotEmpty && categoryName.trim().isNotEmpty;
}

/// Handles reading / writing the recently-used service category list.
/// Uses [SharedPreferences] which is already a project dependency.
class RecentServiceStorage {
  static const String _legacyKey = 'recent_service_categories';
  static const String _domesticKey = 'recent_service_categories_domestic';
  static const String _commercialKey = 'recent_service_categories_commercial';
  static const int _maxItems = 3;

  static Future<String> _getStorageKey() async {
    final isDom = await SharedPreferencesHelper.isDomesticUser();
    return isDom ? _domesticKey : _commercialKey;
  }

  /// Returns stored recent categories, newest first.
  static Future<List<RecentServiceEntry>> getRecentServices() async {
    try {
      final key = await _getStorageKey();
      final prefs = await SharedPreferences.getInstance();
      final raw =
          prefs.getStringList(key) ?? prefs.getStringList(_legacyKey) ?? [];
      return raw
          .map((s) {
            try {
              final decoded = jsonDecode(s) as Map<String, dynamic>;
              final entry = RecentServiceEntry.fromJson(decoded);
              return entry.isValid ? entry : null;
            } catch (_) {
              return null;
            }
          })
          .whereType<RecentServiceEntry>()
          .toList();
    } catch (e) {
      debugPrint('RecentServiceStorage.getRecentServices error: $e');
      return [];
    }
  }

  /// Adds [category] to the front of the list; de-duplicates by [categoryId];
  /// enforces a maximum of [_maxItems].
  static Future<void> addRecentService(ServiceCategoryModel category) async {
    if (category.id.isEmpty || category.name.trim().isEmpty) return;
    try {
      final key = await _getStorageKey();
      final current = await getRecentServices();
      // Remove existing occurrence so it is promoted to the front
      final updated = current
          .where((e) => e.categoryId != category.id)
          .toList();
      updated.insert(0, RecentServiceEntry.fromCategory(category));
      final trimmed = updated.take(_maxItems).toList();

      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        key,
        trimmed.map((e) => jsonEncode(e.toJson())).toList(),
      );
    } catch (e) {
      debugPrint('RecentServiceStorage.addRecentService error: $e');
    }
  }

  /// Clears all stored recent services across all account types.
  static Future<void> clearRecentServices() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_legacyKey);
      await prefs.remove(_domesticKey);
      await prefs.remove(_commercialKey);
    } catch (e) {
      debugPrint('RecentServiceStorage.clearRecentServices error: $e');
    }
  }
}
