import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../providers/rfq_list_provider.dart';
import '../../screens/home/requester_home_screen.dart';
import '../../../shared/widgets/common_shimmer.dart';

class StatsGridWidget extends StatelessWidget {
  final bool requiresAdvancePayment;
  final Function(String)? onNavigateToRfq;

  const StatsGridWidget({
    super.key,
    required this.requiresAdvancePayment,
    this.onNavigateToRfq,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<RfqListProvider>(
      builder: (context, provider, child) {
        if (!provider.hasLoadedRfqs && provider.isLoading) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 4,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 1.4,
              ),
              itemBuilder: (context, index) {
                return AppShimmerCard(
                  height: 150,
                  radius: BorderRadius.circular(24),
                );
              },
            ),
          );
        }

        if (!provider.hasLoadedRfqs &&
            !provider.isLoading &&
            provider.errorMessage == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            provider.fetchRfqs();
          });
        }

        final stats = [
          _StatData(
            title: 'Jobs',
            value: provider.getCountForFilter('All').toString(),
            iconAsset: 'assets/images/open_rfq_icon.svg',
            iconBgColor: const Color(0xFFE8F7F4),
          ),
          _StatData(
            title: 'Req. receive',
            value: provider.getCountForFilter('Received').toString(),
            iconAsset: 'assets/images/waiting_icon.svg',
            iconBgColor: const Color(0xFFEEF7E8),
          ),
          _StatData(
            title: 'Accepted QTS',
            value: provider.getCountForFilter('Accepted').toString(),
            iconAsset: 'assets/images/award_icon.svg',
            iconBgColor: const Color(0xFFEEF4FF),
          ),
          _StatData(
            title: 'Completed',
            value: provider.getCountForFilter('Completed').toString(),
            iconAsset: 'assets/images/done_icon.svg',
            iconBgColor: const Color(0xFFF3F1FF),
          ),
        ];

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: LayoutBuilder(
            builder: (context, constraints) {
              int crossAxisCount = 2;
              if (constraints.maxWidth > 900) {
                crossAxisCount = 4;
              } else if (constraints.maxWidth > 600) {
                crossAxisCount = 3;
              }

              double availableWidth = constraints.maxWidth;
              double crossAxisSpacing = 16.0;
              double mainAxisSpacing = 16.0;

              double cardWidth =
                  (availableWidth - (crossAxisSpacing * (crossAxisCount - 1))) /
                  crossAxisCount;
              double cardHeight = constraints.maxWidth <= 360 ? 158.0 : 150.0;
              double childAspectRatio = cardWidth / cardHeight;

              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: stats.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: crossAxisSpacing,
                  mainAxisSpacing: mainAxisSpacing,
                  childAspectRatio: childAspectRatio,
                ),
                itemBuilder: (context, index) {
                  return _buildStatCard(context, stats[index], onNavigateToRfq);
                },
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildStatCard(
    BuildContext context,
    _StatData stat,
    Function(String)? onNavigateToRfq,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.015),
            blurRadius: 10,
            offset: const Offset(0, 4),
            spreadRadius: 0,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () {
            String filter = '';
            if (stat.title == 'Jobs' || stat.title == 'RFQs') {
              filter = 'Requests';
            } else if (stat.title == 'Req. receive') {
              filter = 'Received';
            } else if (stat.title == 'Accepted QTS') {
              filter = 'Accepted';
            } else if (stat.title == 'Completed') {
              filter = 'Completed';
            }

            if (filter.isNotEmpty) {
              if (onNavigateToRfq != null) {
                onNavigateToRfq(filter);
                return;
              }

              context.read<RfqListProvider>().setFilter(filter);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ServiceRequesterHomeScreen(
                    initialIndex: 1,
                    initialRfqFilter: filter,
                  ),
                ),
              );
            }
          },
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xCCE2E8F0), width: 1),
                ),
                padding: EdgeInsets.all(
                  MediaQuery.sizeOf(context).width <= 360 ? 16.0 : 20.0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: stat.iconBgColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: SvgPicture.asset(
                        stat.iconAsset,
                        width: 20,
                        height: 20,
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          stat.value,
                          style: GoogleFonts.poppins(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF0F172A),
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          stat.title,
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                            color: const Color(0xFF64748B),
                            height: 1.2,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatData {
  final String title;
  final String value;
  final String iconAsset;
  final Color iconBgColor;

  _StatData({
    required this.title,
    required this.value,
    required this.iconAsset,
    required this.iconBgColor,
  });
}
