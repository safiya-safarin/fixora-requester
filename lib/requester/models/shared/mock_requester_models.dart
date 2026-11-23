import 'package:flutter/material.dart';

// Temporary testing value.
// This will later come from the backend.
double proposalAmount = 1750;

// Temporary business rule.
// Replace this with API value once backend is available.
bool get requiresAdvancePayment => proposalAmount < 1000;

class StatModel {
  final String title;
  final String value;
  final String iconAsset;
  final Color iconBgColor;

  StatModel({
    required this.title,
    required this.value,
    required this.iconAsset,
    required this.iconBgColor,
  });
}

class RfqModel {
  final String title;
  final String subtitle;
  final String status;
  final String iconAsset;
  final Color iconBgColor;
  final Color chipBgColor;
  final Color chipTextColor;

  RfqModel({
    required this.title,
    required this.subtitle,
    required this.status,
    required this.iconAsset,
    required this.iconBgColor,
    required this.chipBgColor,
    required this.chipTextColor,
  });
}

class ActivityModel {
  final String title;
  final String subtitle;
  final bool isCompleted;

  ActivityModel({
    required this.title,
    required this.subtitle,
    required this.isCompleted,
  });
}

class ProviderModel {
  final String name;
  final double rating;
  final int reviews;
  final List<String> categories;
  final bool isVerified;
  final String logoUrl;

  ProviderModel({
    required this.name,
    required this.rating,
    required this.reviews,
    required this.categories,
    required this.isVerified,
    required this.logoUrl,
  });
}

// Mock Data Source
class MockRequesterData {
  static List<StatModel> getStats() {
    return [
      StatModel(
        title: 'Jobs',
        value: '12',
        iconAsset: 'assets/images/open_rfq_icon.svg',
        iconBgColor: const Color(0xFFE8F7F4),
      ),
      StatModel(
        title: 'Req. receive',
        value: '08',
        iconAsset: 'assets/images/waiting_icon.svg',
        iconBgColor: const Color(0xFFEEF7E8),
      ),
      StatModel(
        title: 'Accepted QTS',
        value: '45',
        iconAsset: 'assets/images/award_icon.svg',
        iconBgColor: const Color(0xFFEEF4FF),
      ),
      StatModel(
        title: 'Completed',
        value: '128',
        iconAsset: 'assets/images/done_icon.svg',
        iconBgColor: const Color(0xFFF3F1FF),
      ),
    ];
  }

  static List<RfqModel> getRecentRfqs() {
    return [
      RfqModel(
        title: 'Office Cleaning',
        subtitle: '3 Quotes Received',
        status: 'ACTIVE',
        iconAsset: 'assets/images/cleaning_icon.svg',
        iconBgColor: const Color(0xFFE8F4F3), // Light Teal background
        chipBgColor: const Color(0xFFE8F4F3), // Light Teal chip bg
        chipTextColor: const Color(0xFF0F766E), // Dark Teal text
      ),
      RfqModel(
        title: 'HVAC Maintenance',
        subtitle: 'Waiting for Quotes',
        status: 'PENDING',
        iconAsset: 'assets/images/hvac_icon.svg',
        iconBgColor: const Color(0xFFEBF6E4), // Light Green background
        chipBgColor: const Color(0xFFEBF6E4), // Light Green chip bg
        chipTextColor: const Color(0xFF3E6E2B), // Dark Green text
      ),
      RfqModel(
        title: 'Electrical Repair',
        subtitle: 'Awarded to BrightWire Ltd.',
        status: 'AWARDED',
        iconAsset: 'assets/images/electric_icon.svg',
        iconBgColor: const Color(0xFFEBF2FA), // Light Blue background
        chipBgColor: const Color(0xFFDCE2F7), // Light gray chip bg
        chipTextColor: const Color(0xFF3E4947), // Dark gray text
      ),
    ];
  }

  static List<ActivityModel> getActivities() {
    return [
      ActivityModel(
        title: 'New Quote from GreenClean Solutions',
        subtitle: '2 hours ago • Office Cleaning Job',
        isCompleted: true,
      ),
      ActivityModel(
        title: 'Site visit scheduled by PureFlow HVAC',
        subtitle: 'Yesterday, 3:30 PM • HVAC Maintenance',
        isCompleted: false,
      ),
    ];
  }

  static List<ProviderModel> getRecommendedProviders() {
    return [
      ProviderModel(
        name: 'Elite Facilities Management',
        rating: 4.8,
        reviews: 128,
        categories: ['PLUMBING', 'ELECTRICAL', 'FIRE SAFETY'],
        isVerified: true,
        logoUrl:
            'https://ui-avatars.com/api/?name=Elite&background=0F766E&color=fff',
      ),
    ];
  }
}
