import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../shared/constants/app_colors.dart';
import '../../models/site_visit_model.dart';
import '../../providers/site_visit_provider.dart';
import '../../../shared/utils/schedule_time_helper.dart';
import '../../screens/site_visit/site_visit_scheduling_screen.dart';

enum SiteVisitNotificationType { requested, upcoming }

class SiteVisitNotificationCard extends StatelessWidget {
  final SiteVisitModel siteVisit;
  final SiteVisitNotificationType type;
  final VoidCallback? onDismiss;
  final VoidCallback? onSelectDateTime;
  final EdgeInsetsGeometry? margin;
  final String? timeText;
  final String? description;

  const SiteVisitNotificationCard({
    super.key,
    required this.siteVisit,
    this.type = SiteVisitNotificationType.requested,
    this.onDismiss,
    this.onSelectDateTime,
    this.margin,
    this.timeText,
    this.description,
  });

  @override
  Widget build(BuildContext context) {
    if (type == SiteVisitNotificationType.upcoming) {
      return _buildUpcomingCard(context);
    }
    return _buildRequestedCard(context);
  }

  /// Panel 1 Design: Site Visit Scheduling Requested
  Widget _buildRequestedCard(BuildContext context) {
    final refText =
        siteVisit.requestNumber ??
        (siteVisit.projectRequestId.isNotEmpty
            ? '#${siteVisit.projectRequestId.length >= 8 ? siteVisit.projectRequestId.substring(0, 8) : siteVisit.projectRequestId}'
            : 'N/A');

    return Container(
      margin: margin ?? const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Logo/dot, "Fixora • Now", Dismiss 'x'
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 14,
                    height: 14,
                    decoration: const BoxDecoration(
                      color: Color(0xFF0F766E),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(Icons.check, size: 9, color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    timeText ?? 'Fixora • Now',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: Icon(Icons.close, size: 18, color: Colors.grey.shade400),
                onPressed: () {
                  if (onDismiss != null) {
                    onDismiss!();
                  } else {
                    context
                        .read<SiteVisitProvider>()
                        .dismissSiteVisitNotification();
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Title
          Text(
            'Site Visit Scheduling Requested',
            style: GoogleFonts.poppins(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),

          // Message
          Text(
            description ??
                'We need to assess your service location before providing an accurate estimate. Please select a suitable date and time for your site visit.',
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: Colors.grey.shade600,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),

          // Details row container
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.grey.shade100),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SERVICE',
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade500,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      siteVisit.serviceName,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'REF',
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade500,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      refText,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Primary and Dismiss buttons
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: ElevatedButton(
                    onPressed: () {
                      if (onSelectDateTime != null) {
                        onSelectDateTime!();
                      } else {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                SiteVisitSchedulingScreen(siteVisit: siteVisit),
                          ),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F766E),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(100),
                      ),
                    ),
                    child: Text(
                      'Select Date & Time',
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              TextButton(
                onPressed: () {
                  if (onDismiss != null) {
                    onDismiss!();
                  } else {
                    context
                        .read<SiteVisitProvider>()
                        .dismissSiteVisitNotification();
                  }
                },
                child: Text(
                  'Dismiss',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey.shade600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Panel 4 Design: Site Visit Coming Up
  Widget _buildUpcomingCard(BuildContext context) {
    final visitDateStr = siteVisit.selectedDate != null
        ? ScheduleTimeHelper.formatDate(
            siteVisit.selectedDate!,
            pattern: 'MMM dd, yyyy',
          )
        : 'Upcoming';
    final rawUpcomingTime =
        siteVisit.selectedTimeSlot ?? siteVisit.visitingTime;
    final visitTimeStr =
        rawUpcomingTime != null && rawUpcomingTime.trim().isNotEmpty
        ? ScheduleTimeHelper.formatTime12h(rawUpcomingTime)
        : (siteVisit.selectedDate != null
              ? ScheduleTimeHelper.formatTime12h(siteVisit.selectedDate!)
              : '09:00 AM');

    final refText =
        siteVisit.requestNumber ??
        (siteVisit.projectRequestId.isNotEmpty
            ? '#${siteVisit.projectRequestId.length >= 8 ? siteVisit.projectRequestId.substring(0, 8) : siteVisit.projectRequestId}'
            : 'N/A');

    return Container(
      margin: margin ?? const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Green dot, "Fixora • Now", Dismiss 'x'
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Color(0xFF10B981),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    timeText ?? 'Fixora • Now',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: Icon(Icons.close, size: 18, color: Colors.grey.shade400),
                onPressed: () {
                  if (onDismiss != null) {
                    onDismiss!();
                  } else {
                    context
                        .read<SiteVisitProvider>()
                        .dismissUpcomingNotification();
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Icon + Title & Body
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFF0F766E).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.business_outlined,
                  size: 20,
                  color: Color(0xFF0F766E),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Site Visit Coming Up',
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Your service provider will visit your location to assess the work before preparing an accurate quotation. The provider or assigned agent will contact you to coordinate the visit.',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Summary details
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.grey.shade100),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'SERVICE',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: Colors.grey.shade500,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      siteVisit.serviceName,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'REF',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: Colors.grey.shade500,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      refText,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'VISIT',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: Colors.grey.shade500,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Row(
                      children: [
                        const Icon(
                          Icons.access_time,
                          size: 13,
                          color: Color(0xFF0F766E),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '$visitDateStr | $visitTimeStr',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                if (siteVisit.location != null &&
                    siteVisit.location!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'LOCATION',
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: Colors.grey.shade500,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Flexible(
                        child: Text(
                          siteVisit.location!,
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade700,
                          ),
                          textAlign: TextAlign.end,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Got It button
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: () {
                if (onDismiss != null) {
                  onDismiss!();
                } else {
                  context
                      .read<SiteVisitProvider>()
                      .dismissUpcomingNotification();
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F766E),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(100),
                ),
              ),
              child: Text(
                'Got It',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
