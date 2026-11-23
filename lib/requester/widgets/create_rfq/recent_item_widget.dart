import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/rfq_list_model.dart';
import '../../models/service_category_model.dart';

/// Legacy pill item kept for backward compatibility.
class RecentItemWidget extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;

  const RecentItemWidget({super.key, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(9999),
            border: Border.all(color: const Color(0xFFE5E7EB), width: 1.0),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.history, size: 14, color: Color(0xFF64748B)),
              const SizedBox(width: 6),
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF1F2937),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Reusable card widget for previously booked services / requests.
/// Used consistently in both the Create RFQ "Recently booked Services"
/// horizontal preview and the complete "View All" booking list.
class RecentBookingCardWidget extends StatelessWidget {
  final RfqListModel rfq;
  final bool isSelected;
  final VoidCallback? onTap;
  final double? width;
  final List<ServiceCategoryModel>? categories;

  const RecentBookingCardWidget({
    super.key,
    required this.rfq,
    this.isSelected = false,
    this.onTap,
    this.width = 145,
    this.categories,
  });

  /// True ONLY when the backend status is 'completed'.
  /// Missing, null, pending, open, waiting, cancelled, or rejected statuses
  /// do NOT evaluate to completed.
  static bool isCompleted(RfqListModel rfq) {
    final status = rfq.status?.trim().toLowerCase();
    return status == 'completed';
  }

  static IconData getServiceIcon(String? serviceName) {
    final n = (serviceName ?? '').trim().toLowerCase();
    if (n.contains('test') ||
        n.contains('certif') ||
        n.contains('eicr') ||
        n.contains('inspect')) {
      return Icons.assignment_outlined;
    }
    if (n.contains('pat')) {
      return Icons.handyman_outlined;
    }
    if (n.contains('electric') || n.contains('wiring')) {
      return Icons.electrical_services_rounded;
    }
    if (n.contains('clean')) {
      return Icons.cleaning_services_rounded;
    }
    if (n.contains('ac') ||
        n.contains('hvac') ||
        n.contains('refrigerat') ||
        n.contains('cooling')) {
      return Icons.ac_unit_rounded;
    }
    if (n.contains('plumb') ||
        n.contains('drain') ||
        n.contains('water') ||
        n.contains('pipe')) {
      return Icons.plumbing_rounded;
    }
    if (n.contains('security') || n.contains('cctv') || n.contains('guard')) {
      return Icons.shield_outlined;
    }
    if (n.contains('paint')) {
      return Icons.format_paint_rounded;
    }
    if (n.contains('carpenter') ||
        n.contains('carpentry') ||
        n.contains('wood')) {
      return Icons.handyman_rounded;
    }
    return Icons.build_rounded;
  }

  static String? getCategorySubtitle(String name) {
    final n = name.trim().toLowerCase();
    if (n.contains('electrical testing') || n.contains('eicr')) {
      return 'Commercial & Landlord periodic safety report';
    }
    if (n.contains('pat testing')) {
      return 'Portable appliance safety testing';
    }
    if (n.contains('plumber & drainage') || n.contains('plumbing')) {
      return 'Leak repair, pipework & unblocking';
    }
    if (n.contains('hvac') ||
        n.contains('air conditioning') ||
        n.contains('ac technician')) {
      return 'Cooling, ventilation & climate control';
    }
    if (n.contains('electrician') ||
        n.contains('electrical') ||
        n.contains('wiring')) {
      return 'Wiring, sockets & electrical safety';
    }
    if (n.contains('clean')) {
      return 'Office, commercial & deep cleaning';
    }
    if (n.contains('cctv')) {
      return 'Security cameras & monitoring systems';
    }
    if (n.contains('carpenter') || n.contains('carpentry')) {
      return 'Woodwork, partitions & repairs';
    }
    if (n.contains('paint')) {
      return 'Interior & exterior coating';
    }
    return null;
  }

  static String getSubtitle(RfqListModel rfq) {
    if (rfq.projectTitle != null &&
        rfq.projectTitle!.trim().isNotEmpty &&
        rfq.projectTitle != rfq.service) {
      return rfq.projectTitle!;
    }
    final serviceName = rfq.service?.trim() ?? '';
    final catSub = getCategorySubtitle(serviceName);
    if (catSub != null && catSub.isNotEmpty) {
      return catSub;
    }
    if (rfq.companyName != null && rfq.companyName!.trim().isNotEmpty) {
      return rfq.companyName!;
    }
    if (rfq.status != null && rfq.status!.trim().isNotEmpty) {
      final s = rfq.status!.trim();
      return '${s[0].toUpperCase()}${s.substring(1)}';
    }
    return 'Service Request';
  }

  @override
  Widget build(BuildContext context) {
    final title = rfq.service?.trim().isNotEmpty == true
        ? rfq.service!
        : (rfq.projectTitle?.trim().isNotEmpty == true
              ? rfq.projectTitle!
              : 'Service Request');
    final subtitle = getSubtitle(rfq);
    final hasCompletedBadge = isCompleted(rfq);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: width,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF005C55)
                : const Color(0xFFE2E8F0),
            width: isSelected ? 2.0 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(15),
                  ),
                  child: Container(
                    height: 85,
                    width: double.infinity,
                    color: const Color(0xFFF1F5F9),
                    child: Icon(
                      getServiceIcon(title),
                      size: 38,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                ),
                // Light teal circular checkmark displayed ONLY for completed requests
                if (hasCompletedBadge)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: const BoxDecoration(
                        color: Color(0xFF85D6C1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check,
                        size: 13,
                        color: Color(0xFF005C55),
                      ),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 10.0,
                vertical: 8.0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF0F172A),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      fontWeight: FontWeight.w400,
                      color: const Color(0xFF64748B),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
