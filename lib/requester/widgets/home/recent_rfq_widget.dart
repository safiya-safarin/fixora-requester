import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../providers/rfq_list_provider.dart';
import '../../models/rfq_list_model.dart';
import '../../../shared/constants/app_colors.dart';
import '../../../shared/widgets/common_shimmer.dart';
import '../../screens/home/requester_home_screen.dart';
import '../../screens/quotations/double_payment_proposal_detail_screen.dart';
import '../../screens/project_completion/single_payment_completion/project_completed_screen.dart';
import '../../screens/project_completion/double_payment_completion/completed_work_details_screen.dart';

class RecentRfqWidget extends StatelessWidget {
  final bool requiresAdvancePayment;
  final VoidCallback? onViewAll;

  const RecentRfqWidget({
    super.key,
    this.requiresAdvancePayment = false,
    this.onViewAll,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<RfqListProvider>(
      builder: (context, provider, child) {
        if (!provider.hasLoadedRfqs && provider.isLoading) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: AppShimmer(width: 150, height: 16, radius: 4),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: AppShimmerCard(
                  height: 80,
                  radius: BorderRadius.circular(16),
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: AppShimmerCard(
                  height: 80,
                  radius: BorderRadius.circular(16),
                ),
              ),
            ],
          );
        }

        if (!provider.hasLoadedRfqs &&
            !provider.isLoading &&
            provider.errorMessage == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            provider.fetchRfqs();
          });
          return const SizedBox.shrink();
        }

        if (provider.errorMessage != null || provider.allRfqs.isEmpty) {
          return const SizedBox.shrink();
        }

        final rfqs = provider.allRfqs.toList();
        final available = rfqs
            .where((rfq) => rfq.rfqId.trim().isNotEmpty)
            .toList();
        if (available.isEmpty) {
          return const SizedBox.shrink();
        }

        available.sort((a, b) {
          final aTime = a.sentAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final bTime = b.sentAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          return bTime.compareTo(aTime);
        });

        final visibleRfqs = available.take(3).toList();
        final showViewAll = available.length > 3;

        if (visibleRfqs.isEmpty) {
          return const SizedBox.shrink();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Recent Jobs',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (showViewAll)
                    GestureDetector(
                      onTap: () {
                        if (onViewAll != null) {
                          onViewAll!.call();
                          return;
                        }
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ServiceRequesterHomeScreen(
                              initialIndex: 1,
                              initialRfqFilter: 'All',
                            ),
                          ),
                        );
                      },
                      child: Text(
                        'View All',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: visibleRfqs.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final rfq = visibleRfqs[index];
                return _buildRfqCard(context, provider, rfq);
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildRfqCard(
    BuildContext context,
    RfqListProvider provider,
    RfqListModel rfq,
  ) {
    final iconAsset = _iconForRfq(rfq);
    final iconBgColor = _iconBgColorForRfq(rfq);
    final status = provider.uiCategoryForStatus(rfq.status);
    final chipColor = _chipColorForStatus(status);
    final chipBgColor = chipColor.withValues(alpha: 0.12);
    final chipTextColor = chipColor;

    return GestureDetector(
      onTap: () {
        if (status == 'Completed') {
          if (requiresAdvancePayment) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => CompletedWorkDetailsScreen(
                  requiresAdvancePayment: requiresAdvancePayment,
                ),
              ),
            );
          } else {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ProjectCompletedScreen(
                  requiresAdvancePayment: requiresAdvancePayment,
                ),
              ),
            );
          }
          return;
        }

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChangeNotifierProvider.value(
              value: provider,
              child: DoublePaymentProposalDetailScreen(
                rfqId: rfq.rfqId,
                requiresAdvancePayment: requiresAdvancePayment,
              ),
            ),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
          border: Border.all(color: Colors.grey.withValues(alpha: 0.1)),
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: iconBgColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: SvgPicture.asset(iconAsset, width: 24, height: 24),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _titleForRfq(rfq),
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _subtitleForRfq(provider, rfq),
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: chipBgColor,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                status.toUpperCase(),
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: chipTextColor,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
          ],
        ),
      ),
    );
  }

  String _titleForRfq(RfqListModel rfq) {
    return rfq.projectTitle?.trim().isNotEmpty == true
        ? rfq.projectTitle!
        : (rfq.service?.trim().isNotEmpty == true ? rfq.service! : 'Job');
  }

  String _subtitleForRfq(RfqListProvider provider, RfqListModel rfq) {
    final status = provider.uiCategoryForStatus(rfq.status);
    final company = (rfq.companyName ?? '').trim();
    if (status == 'Requests') {
      return 'Waiting for Quotes';
    }
    if (status == 'Received') {
      return company.isNotEmpty
          ? 'Quotes Received from $company'
          : 'Quotes Received';
    }
    if (status == 'Accepted') {
      return company.isNotEmpty ? 'Awarded to $company' : 'Awarded';
    }
    if (status == 'Completed') {
      return 'Completed';
    }
    return rfq.status?.isNotEmpty == true ? rfq.status!.toUpperCase() : 'JOB';
  }

  Color _chipColorForStatus(String status) {
    if (status == 'Requests') return const Color(0xFF2962FF);
    if (status == 'Received') return const Color(0xFF0F766E);
    if (status == 'Accepted') return const Color(0xFF3E6E2B);
    if (status == 'Completed') return const Color(0xFF9E9E9E);
    return const Color(0xFF2962FF);
  }

  Color _iconBgColorForRfq(RfqListModel rfq) {
    final status = rfq.status?.toLowerCase() ?? '';
    if (status.contains('received')) return const Color(0xFFE8F4F3);
    if (status.contains('accepted')) return const Color(0xFFEBF2FA);
    if (status.contains('completed')) return const Color(0xFFEAEAEA);
    return const Color(0xFFE8F7F4);
  }

  String _iconForRfq(RfqListModel rfq) {
    final service = (rfq.service ?? '').trim().toLowerCase();
    final title = (rfq.projectTitle ?? '').trim().toLowerCase();
    final haystack = '$service $title';
    if (haystack.contains('clean') || haystack.contains('office')) {
      return 'assets/images/cleaning_icon.svg';
    }
    if (haystack.contains('hvac') || haystack.contains('air')) {
      return 'assets/images/hvac_icon.svg';
    }
    if (haystack.contains('elect') || haystack.contains('repair')) {
      return 'assets/images/electric_icon.svg';
    }
    return 'assets/images/open_rfq_icon.svg';
  }
}
