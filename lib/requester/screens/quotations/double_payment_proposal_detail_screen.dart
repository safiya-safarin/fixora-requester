import '../../../shared/constants/api_list.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../providers/rfq_details_provider.dart';
import '../../providers/profile_provider.dart';
import '../../../shared/models/rfq_details_model.dart';
import '../../../shared/utils/profile_location_helper.dart';
import '../../../shared/utils/shared_preferences_helper.dart';
import '../../../shared/utils/navigation_helper.dart';
import '../payment/choose_payment_method_screen.dart';

class DoublePaymentProposalDetailScreen extends StatefulWidget {
  final String rfqId;
  final bool requiresAdvancePayment;
  final bool isProvider;
  final RfqDetailsModel? initialProposalDetail;

  const DoublePaymentProposalDetailScreen({
    super.key,
    required this.rfqId,
    required this.requiresAdvancePayment,
    this.isProvider = false,
    this.initialProposalDetail,
  });

  @override
  State<DoublePaymentProposalDetailScreen> createState() =>
      _DoublePaymentProposalDetailScreenState();
}

class _DoublePaymentProposalDetailScreenState
    extends State<DoublePaymentProposalDetailScreen> {
  bool _isBookmarked = false;
  late bool _isProviderRole;

  @override
  void initState() {
    super.initState();
    _isProviderRole = widget.isProvider;
    debugPrint(
      'ProposalDetail: initState — rfqId=${widget.rfqId}, isProvider=${widget.isProvider}',
    );

    _initSessionAndBookmark();

    if (widget.rfqId.trim().isEmpty && widget.initialProposalDetail == null) {
      debugPrint('ProposalDetail: ERROR — rfqId is empty, aborting fetch');
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.initialProposalDetail != null) {
        context.read<RfqDetailsProvider>().setRfqDetails(
          widget.initialProposalDetail!,
        );
        return;
      }
      debugPrint('ProposalDetail: Triggering initial fetch');
      context.read<RfqDetailsProvider>().fetchRfqDetails(
        widget.rfqId,
        isProvider: widget.isProvider || _isProviderRole,
      );

      final profileProvider = context.read<ProfileProvider>();
      if (profileProvider.profile == null && !profileProvider.isLoading) {
        debugPrint('ProposalDetail: Fetching profile for location');
        profileProvider.fetchProfile();
      }
    });
  }

  Future<void> _initSessionAndBookmark() async {
    final bookmarked = await SharedPreferencesHelper.isProposalBookmarked(
      widget.rfqId,
    );
    final role = await SharedPreferencesHelper.getUserRole();
    if (!mounted) return;
    setState(() {
      _isBookmarked = bookmarked;
      if (role == 'provider') {
        _isProviderRole = true;
      }
    });
  }

  Future<void> _toggleBookmark() async {
    final newStatus = await SharedPreferencesHelper.toggleProposalBookmark(
      widget.rfqId,
    );
    if (!mounted) return;
    setState(() => _isBookmarked = newStatus);
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          newStatus
              ? 'Proposal saved to bookmarks.'
              : 'Proposal removed from bookmarks.',
          style: GoogleFonts.poppins(),
        ),
        backgroundColor: const Color(0xFF0F766E),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _navigateToProviderDashboard() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      NavigationHelper.navigateToRequesterHome(context);
    }
  }

  void _showProviderProfileSheet(
    BuildContext context,
    RfqDetailsModel? detail,
  ) {
    final companyName =
        detail != null && _displayValue(detail.companyName).isNotEmpty
        ? _displayValue(detail.companyName)
        : 'ABC Facility Services';
    final companyEmail =
        detail != null && _displayValue(detail.companyEmail).isNotEmpty
        ? _displayValue(detail.companyEmail)
        : 'contact@abcfacilities.co.uk';
    final rating =
        detail != null &&
            _displayValue(detail.companyDetails?['rating']).isNotEmpty
        ? _displayValue(detail.companyDetails?['rating'])
        : '4.8';
    final projectsCount = detail != null
        ? _displayValue(
            detail.companyDetails?['projectsCount'] ??
                detail.companyDetails?['projects'],
          )
        : '250';
    final rawExp =
        detail?.companyDetails?['experience'] ??
        detail?.companyDetails?['experienceYears'];
    final experience = rawExp != null
        ? (rawExp.toString().contains('Year')
              ? rawExp.toString()
              : '$rawExp+ Years')
        : '12+ Years';
    final rawInsured =
        detail?.companyDetails?['insured'] ??
        detail?.companyDetails?['insurance'] ??
        detail?.companyDetails?['isInsured'];
    final insuredStatus = rawInsured is bool
        ? (rawInsured ? 'Insured' : 'Not Insured')
        : (rawInsured != null && rawInsured.toString().isNotEmpty
              ? rawInsured.toString()
              : 'Insured');
    final rawResponse = detail != null
        ? _displayValue(
            detail.companyDetails?['responseTime'] ??
                detail.companyDetails?['response_time'],
          )
        : '';
    final responseTime = rawResponse.isNotEmpty ? rawResponse : '2h Avg.';
    final isVerified =
        detail?.companyDetails?['isVerified'] == true ||
        detail?.companyDetails?['verified'] == true ||
        detail?.companyDetails?['is_verified'] == true ||
        detail?.companyDetails ==
            null; // Fallback to verified for default company

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: const BoxDecoration(
                        color: Color(0xFF0F766E),
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.business,
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  companyName,
                                  style: GoogleFonts.poppins(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF0F172A),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (isVerified) ...[
                                const SizedBox(width: 6),
                                const Icon(
                                  Icons.verified,
                                  color: Color(0xFF0F766E),
                                  size: 16,
                                ),
                              ],
                            ],
                          ),
                          if (companyEmail.isNotEmpty)
                            Text(
                              companyEmail,
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                color: const Color(0xFF64748B),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          Row(
                            children: [
                              const Icon(
                                Icons.star,
                                color: Color(0xFF0F766E),
                                size: 14,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                rating,
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF0F766E),
                                ),
                              ),
                              if (projectsCount.isNotEmpty) ...[
                                const SizedBox(width: 6),
                                Text(
                                  '• $projectsCount Projects',
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    color: const Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Divider(color: Color(0xFFF1F5F9)),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Column(
                      children: [
                        const Icon(
                          Icons.history,
                          color: Color(0xFF0F766E),
                          size: 20,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          experience,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF1E293B),
                          ),
                        ),
                      ],
                    ),
                    Column(
                      children: [
                        const Icon(
                          Icons.verified_user_outlined,
                          color: Color(0xFF0F766E),
                          size: 20,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          insuredStatus,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF1E293B),
                          ),
                        ),
                      ],
                    ),
                    Column(
                      children: [
                        const Icon(
                          Icons.bolt_outlined,
                          color: Color(0xFF0F766E),
                          size: 20,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          responseTime,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF1E293B),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(color: Color(0xFFF1F5F9)),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F766E),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: Text(
                      'Close',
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
          ),
        );
      },
    );
  }

  void _retryFetch() {
    if (!mounted) return;
    debugPrint('ProposalDetail: Retry triggered for rfqId=${widget.rfqId}');
    context.read<RfqDetailsProvider>().fetchRfqDetails(
      widget.rfqId,
      isProvider: widget.isProvider || _isProviderRole,
    );

    final profileProvider = context.read<ProfileProvider>();
    if (profileProvider.profile == null && !profileProvider.isLoading) {
      profileProvider.fetchProfile();
    }
  }

  String _formatDate(DateTime? dateTime) {
    if (dateTime == null) return '';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final day = dateTime.day.toString().padLeft(2, '0');
    final month = months[dateTime.month - 1];
    final year = dateTime.year.toString();
    return '$day $month $year';
  }

  String _displayValue(dynamic value) {
    if (value == null) return '';
    final text = value.toString().trim();
    if (text.isEmpty || text.toLowerCase() == 'null') {
      return '';
    }
    return text;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        titleSpacing: 16,
        title: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            GestureDetector(
              key: const Key('proposal_detail_back_button'),
              onTap: () => Navigator.pop(context),
              behavior: HitTestBehavior.opaque,
              child: const Icon(
                Icons.arrow_back,
                color: Color(0xFF1F2937),
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Proposal Detail',
                key: const Key('proposal_detail_title'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF1F2937),
                ),
              ),
            ),
          ],
        ),
        actions: [
          GestureDetector(
            key: const Key('proposal_detail_bookmark_button'),
            onTap: _toggleBookmark,
            behavior: HitTestBehavior.opaque,
            child: Icon(
              _isBookmarked
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_border_rounded,
              color: _isBookmarked
                  ? const Color(0xFF0F766E)
                  : const Color(0xFF374151),
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Consumer<RfqDetailsProvider>(
            builder: (context, provider, _) => GestureDetector(
              key: const Key('proposal_detail_avatar_button'),
              onTap: () =>
                  _showProviderProfileSheet(context, provider.rfqDetails),
              child: Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: Color(0xFF0F766E),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(
                    Icons.person_outline,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: Consumer<RfqDetailsProvider>(
        builder: (context, provider, child) {
          // ── Loading state ──────────────────────────────────────────────
          if (provider.isLoading) {
            return const Center(
              child: CircularProgressIndicator(
                key: Key('proposal_detail_loading_indicator'),
                color: Color(0xFF0F766E),
              ),
            );
          }

          // ── Error state (fetch failed, data is null) ───────────────────
          if (provider.rfqDetails == null && provider.errorMessage != null) {
            return Center(
              key: const Key('proposal_detail_error_view'),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.cloud_off_rounded,
                      size: 56,
                      color: Color(0xFF9CA3AF),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Could not load proposal',
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF1F2937),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      provider.errorMessage!,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: const Color(0xFF6B7280),
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      key: const Key('proposal_detail_retry_button'),
                      onPressed: _retryFetch,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: Text(
                        'Retry',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F766E),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          // ── Empty state (fetch succeeded but data is null) ─────────────
          if (provider.rfqDetails == null) {
            return Center(
              key: const Key('proposal_detail_empty_view'),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.inbox_rounded,
                    size: 56,
                    color: Color(0xFF9CA3AF),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No proposal data found.',
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      color: const Color(0xFF6B7280),
                    ),
                  ),
                ],
              ),
            );
          }

          // ── Success state ──────────────────────────────────────────────
          final detail = provider.rfqDetails!;

          return Stack(
            children: [
              SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.only(
                  left: 20,
                  right: 20,
                  top: 20,
                  bottom: 140,
                ),
                child: Column(
                  children: [
                    _buildProviderCard(detail),
                    const SizedBox(height: 16),
                    _buildProjectSummaryCard(detail),
                    const SizedBox(height: 16),
                    _buildScopeOfWorkCard(detail),
                    const SizedBox(height: 16),
                    if (widget.requiresAdvancePayment) ...[
                      _buildIncludedServicesCard(detail),
                      const SizedBox(height: 16),
                    ] else ...[
                      _buildExecutionTimelineCard(detail),
                      const SizedBox(height: 16),
                      _buildPaymentPolicyCard(detail),
                      const SizedBox(height: 16),
                    ],
                    _buildInvestmentBreakdownCard(detail),
                    const SizedBox(height: 80),
                  ],
                ),
              ),
              _buildBottomActionBar(context, provider, detail),
            ],
          );
        },
      ),
    );
  }

  Widget _buildProviderCard(RfqDetailsModel detail) {
    String? logoUrl;
    if (detail.companyDetails != null &&
        detail.companyDetails!['logo'] != null) {
      logoUrl = detail.companyDetails!['logo'].toString();
      if (!logoUrl.startsWith('http')) {
        logoUrl = '${ApiList.baseUrl}$logoUrl';
      }
    }

    final rating = _displayValue(detail.companyDetails?['rating']);
    final projectsCount = _displayValue(
      detail.companyDetails?['projectsCount'] ??
          detail.companyDetails?['projects'],
    );
    final rawExp =
        detail.companyDetails?['experience'] ??
        detail.companyDetails?['experienceYears'];
    final experience = rawExp != null
        ? (rawExp.toString().contains('Year')
              ? rawExp.toString()
              : '$rawExp+ Years')
        : '';
    final rawInsured =
        detail.companyDetails?['insured'] ??
        detail.companyDetails?['insurance'] ??
        detail.companyDetails?['isInsured'];
    final insuredStatus = rawInsured is bool
        ? (rawInsured ? 'Insured' : 'Not Insured')
        : (rawInsured != null && rawInsured.toString().isNotEmpty
              ? rawInsured.toString()
              : '');
    final responseTime = _displayValue(
      detail.companyDetails?['responseTime'] ??
          detail.companyDetails?['response_time'],
    );

    final isVerified =
        detail.companyDetails?['isVerified'] == true ||
        detail.companyDetails?['verified'] == true ||
        detail.companyDetails?['is_verified'] == true ||
        (detail.companyDetails == null && detail.companyName != null);

    return Container(
      key: const Key('proposal_detail_company_card'),
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left: Provider Logo
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(11),
                    child: Image.network(
                      logoUrl ??
                          'https://ui-avatars.com/api/?name=${Uri.encodeComponent(detail.companyName ?? 'C')}&background=0F766E&color=fff',
                      width: 70,
                      height: 70,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        debugPrint(
                          'ProposalDetail: Company logo failed to load: $error',
                        );
                        return Container(
                          width: 70,
                          height: 70,
                          decoration: const BoxDecoration(
                            color: Color(0xFF0F766E),
                            shape: BoxShape.circle,
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.business,
                              color: Colors.white,
                              size: 32,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),

              // Center: Company Information
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _displayValue(detail.companyName),
                      key: const Key('proposal_detail_company_name'),
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF1E293B),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _displayValue(detail.companyEmail),
                      key: const Key('proposal_detail_company_email'),
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        color: const Color(0xFF6B7280),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 5,
                      children: [
                        if (rating != '') ...[
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: List.generate(5, (index) {
                              return const Icon(
                                Icons.star,
                                color: Color(0xFF0F766E),
                                size: 14,
                              );
                            }),
                          ),
                          Text(
                            rating,
                            key: const Key('proposal_detail_rating'),
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF0F766E),
                            ),
                          ),
                          const Text(
                            '•',
                            style: TextStyle(
                              fontSize: 14,
                              color: Color(0xFF6B7280),
                            ),
                          ),
                        ],
                        Text(
                          projectsCount != '' ? '$projectsCount Projects' : '',
                          key: const Key('proposal_detail_projects_count'),
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF6B7280),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Right: Verified Badge
              if (isVerified)
                const Padding(
                  padding: EdgeInsets.only(left: 8.0, top: 2.0),
                  child: Icon(
                    Icons.verified,
                    key: Key('proposal_detail_verified_badge'),
                    color: Color(0xFF0F766E),
                    size: 16,
                  ),
                ),
            ],
          ),

          // Divider
          const Padding(
            padding: EdgeInsets.only(top: 18, bottom: 18),
            child: Divider(color: Color(0xFFE5E7EB), height: 1),
          ),

          // Stats Row
          Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    const Icon(
                      Icons.history,
                      color: Color(0xFF0F766E),
                      size: 22,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      experience.isNotEmpty ? experience : 'N/A',
                      key: const Key('proposal_detail_experience'),
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF1E293B),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    const Icon(
                      Icons.verified_user_outlined,
                      color: Color(0xFF0F766E),
                      size: 22,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      insuredStatus.isNotEmpty ? insuredStatus : 'N/A',
                      key: const Key('proposal_detail_insurance'),
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF1E293B),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    const Icon(
                      Icons.bolt_outlined,
                      color: Color(0xFF0F766E),
                      size: 22,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      responseTime.isNotEmpty ? responseTime : 'N/A',
                      key: const Key('proposal_detail_response_time'),
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF1E293B),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProjectSummaryCard(RfqDetailsModel detail) {
    final rawStatus = _displayValue(detail.status);
    final statusText = rawStatus.isNotEmpty
        ? (rawStatus.toLowerCase() == 'open' ||
                  rawStatus.toLowerCase() == 'active'
              ? 'ACTIVE PROPOSAL'
              : rawStatus.toUpperCase())
        : 'ACTIVE PROPOSAL';

    final idCandidate =
        (detail.rfqNumber != null && detail.rfqNumber!.isNotEmpty)
        ? detail.rfqNumber!
        : (detail.rfqId.isNotEmpty ? detail.rfqId : widget.rfqId);
    final rawId = _displayValue(idCandidate).replaceAll('#', '');
    final rfqIdText = rawId.isNotEmpty ? rawId : widget.rfqId;

    final profileProvider = context.watch<ProfileProvider>();
    final String locationDisplay;
    if (detail.location != null && detail.location!.trim().isNotEmpty) {
      locationDisplay = detail.location!.trim();
    } else if (profileProvider.isLoading && profileProvider.profile == null) {
      locationDisplay = '...';
    } else {
      locationDisplay = formatProfileLocation(profileProvider.profile);
    }

    final termsDisplay = formatProposalTerms(
      detail.quotationDetails?['pricingType'] ?? detail.remarks,
    );

    return Container(
      key: const Key('proposal_detail_summary_card'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Top Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                height: 30,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F766E),
                  borderRadius: BorderRadius.circular(15),
                ),
                alignment: Alignment.center,
                child: Text(
                  statusText,
                  key: const Key('proposal_detail_status_badge'),
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  'ID: #$rfqIdText',
                  key: const Key('proposal_detail_id'),
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF6B7280),
                  ),
                  textAlign: TextAlign.right,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Service Container
          Container(
            key: const Key('proposal_detail_service_type'),
            height: 60,
            decoration: BoxDecoration(
              color: const Color(0xFFEEF3FF),
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    color: Color(0xFFDDEAFE),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.cleaning_services_outlined,
                      color: Color(0xFF0F766E),
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _displayValue(detail.categoryName),
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF6B7280),
                        ),
                      ),
                      Text(
                        _displayValue(
                          detail.projectTitle ?? detail.categoryName,
                        ),
                        style: GoogleFonts.poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF1E293B),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  color: Color(0xFF9CA3AF),
                  size: 24,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Details Grid
          Row(
            children: [
              Expanded(
                child: _buildDetailGridItem(
                  icon: Icons.location_on_outlined,
                  label: 'Location',
                  value: locationDisplay.isNotEmpty ? locationDisplay : 'N/A',
                  valueKey: const Key('proposal_detail_location'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildDetailGridItem(
                  icon: Icons.calendar_today_outlined,
                  label: 'Start Date',
                  value: detail.dateAndTime != null
                      ? _formatDate(detail.dateAndTime)
                      : (_displayValue(detail.requestNumber).isNotEmpty
                            ? _displayValue(detail.requestNumber)
                            : 'N/A'),
                  valueKey: const Key('proposal_detail_start_date'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _buildDetailGridItem(
                  icon: Icons.access_time,
                  label: 'Duration',
                  value: _displayValue(detail.estimatedDuration).isNotEmpty
                      ? _displayValue(detail.estimatedDuration)
                      : 'N/A',
                  valueKey: const Key('proposal_detail_duration'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildDetailGridItem(
                  icon: Icons.payments_outlined,
                  label: 'Terms',
                  value: termsDisplay.isNotEmpty ? termsDisplay : 'Fixed Price',
                  valueKey: const Key('proposal_detail_terms'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailGridItem({
    required IconData icon,
    required String label,
    required String value,
    Key? valueKey,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: const BoxDecoration(
            color: Color(0xFFEEF2FF),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Icon(icon, color: const Color(0xFF0F766E), size: 20),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF6B7280),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                key: valueKey,
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF1E293B),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildScopeOfWorkCard(RfqDetailsModel detail) {
    final scopeItems =
        detail.requirements ??
        (detail.description != null && detail.description!.trim().isNotEmpty
            ? [detail.description!]
            : <String>[]);

    return Container(
      key: const Key('proposal_detail_scope_card'),
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Scope Of Work',
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 16),
          // ── Empty scope state — show placeholder instead of hiding card ──
          if (scopeItems.isEmpty)
            Text(
              'No specific scope items provided.',
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: const Color(0xFF9CA3AF),
              ),
            )
          else
            ...scopeItems.asMap().entries.map(
              (entry) => Padding(
                padding: const EdgeInsets.only(bottom: 12.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 6.0),
                      child: Icon(
                        Icons.circle,
                        size: 6,
                        color: Color(0xFF0F766E),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _displayValue(entry.value),
                        key: Key('proposal_detail_scope_item_${entry.key}'),
                        softWrap: true,
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w400,
                          color: const Color(0xFF475569),
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildIncludedServicesCard(RfqDetailsModel detail) {
    final services =
        (detail.requirements != null && detail.requirements!.isNotEmpty)
        ? detail.requirements!
        : (detail.categoryName != null ? [detail.categoryName!] : <String>[]);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFECFDF5),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.check_circle_outline,
                color: Color(0xFF3A6A27),
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'What\'s Included',
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF3A6A27),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (services.isEmpty)
            Text(
              '',
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: const Color(0xFF3A6A27),
              ),
            )
          else
            Wrap(
              spacing: 16,
              runSpacing: 12,
              children: services.map((service) {
                return SizedBox(
                  width:
                      (MediaQuery.of(context).size.width - 40 - 40 - 16) /
                      2, // 2 columns
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 2.0),
                        child: Icon(
                          Icons.check,
                          size: 12,
                          color: Color(0xFF3A6A27),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _displayValue(service),
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF3A6A27),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildExecutionTimelineCard(RfqDetailsModel detail) {
    List<dynamic> steps = [];
    if (detail.timeline != null && detail.timeline!['steps'] is List) {
      steps = detail.timeline!['steps'] as List;
    }

    // Create some fallback items based on status if timeline is not available
    if (steps.isEmpty) {
      final hasSentAt = detail.sentAt != null;
      final isAccepted = detail.status == 'Accepted';
      final isRejected = detail.status == 'Rejected';

      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Execution Timeline',
              style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 20),
            _buildTimelineItem(
              step: '1',
              title: 'Proposal Created',
              description: detail.createdAt != null
                  ? detail.createdAt!.toLocal().toString().split('.')[0]
                  : '',
              isActive: true,
              isLast: !hasSentAt && !isAccepted && !isRejected,
            ),
            if (hasSentAt)
              _buildTimelineItem(
                step: '2',
                title: 'Proposal Sent',
                description: detail.sentAt!.toLocal().toString().split('.')[0],
                isActive: true,
                isLast: !isAccepted && !isRejected,
              ),
            if (isAccepted)
              _buildTimelineItem(
                step: hasSentAt ? '3' : '2',
                title: 'Accepted',
                description: detail.updatedAt != null
                    ? detail.updatedAt!.toLocal().toString().split('.')[0]
                    : '',
                isActive: true,
                isLast: true,
              )
            else if (isRejected)
              _buildTimelineItem(
                step: hasSentAt ? '3' : '2',
                title: 'Rejected',
                description: detail.updatedAt != null
                    ? detail.updatedAt!.toLocal().toString().split('.')[0]
                    : '',
                isActive: true,
                isLast: true,
              ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Execution Timeline',
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 20),
          ...steps.asMap().entries.map((entry) {
            final index = entry.key;
            final item = entry.value as Map<String, dynamic>;
            return _buildTimelineItem(
              step: '${index + 1}',
              title: _displayValue(item['title'] ?? item['name']),
              description: _displayValue(item['description'] ?? item['date']),
              isActive:
                  item['isActive'] == true || item['status'] == 'completed',
              isLast: index == steps.length - 1,
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildTimelineItem({
    required String step,
    required String title,
    required String description,
    required bool isActive,
    required bool isLast,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: isActive
                      ? const Color(0xFF0F766E)
                      : const Color(0xFF99F6E4),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  step,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isActive ? Colors.white : const Color(0xFF0F766E),
                  ),
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: const Color(0xFFE2E8F0),
                    margin: const EdgeInsets.symmetric(vertical: 4),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentPolicyCard(RfqDetailsModel detail) {
    String formatCurrency(double amount) {
      return amount
          .toStringAsFixed(2)
          .replaceAllMapped(
            RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
            (Match m) => '${m[1]},',
          );
    }

    final currency = _displayValue(detail.currency);
    final amount = detail.amount != null
        ? formatCurrency(detail.amount!)
        : '0.00';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF0F766E),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.info_outline,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Payment Policy',
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF115E59),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'REQUIREMENT',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF99F6E4),
                        letterSpacing: 0.5,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF042F2E),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'MANDATORY',
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'As this quote is $currency$amount, a 100% upfront payment is required to secure the scheduling and mobilize materials.',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Funds are held in Fixora Escrow and only released to the provider upon your verified completion of the project milestones.',
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: const Color(0xFFCCFBF1),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInvestmentBreakdownCard(RfqDetailsModel detail) {
    String formatCurrency(double amount) {
      return amount
          .toStringAsFixed(2)
          .replaceAllMapped(
            RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
            (Match m) => '${m[1]},',
          );
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F9FF),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Quotation Breakdown',
            style: GoogleFonts.poppins(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1F2937),
            ),
          ),
          const SizedBox(height: 20),

          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Labour',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                      color: const Color(0xFF4B5563),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${detail.currency ?? '\$'}${formatCurrency(detail.labourCost ?? 0)}',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF1F2937),
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Materials & Supplies',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                      color: const Color(0xFF4B5563),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${detail.currency ?? '\$'}${formatCurrency(detail.materialCost ?? 0)}',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF1F2937),
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Service & Admin Charge',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                      color: const Color(0xFF4B5563),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${detail.currency ?? '\$'}${formatCurrency(detail.serviceCharge ?? 0)}',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF1F2937),
                  ),
                ),
              ],
            ),
          ),

          if ((detail.tax ?? 0) > 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Tax',
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w400,
                        color: const Color(0xFF4B5563),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${detail.currency ?? '\$'}${formatCurrency(detail.tax!)}',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF1F2937),
                    ),
                  ),
                ],
              ),
            ),

          if ((detail.discount ?? 0) > 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Discount',
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w400,
                        color: const Color(0xFFDC2626),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '-${detail.currency ?? '\$'}${formatCurrency(detail.discount!)}',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFFDC2626),
                    ),
                  ),
                ],
              ),
            ),

          const Padding(
            padding: EdgeInsets.only(top: 20, bottom: 20),
            child: Divider(color: Color(0xFFE5E7EB), height: 1, thickness: 1),
          ),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: Text(
                  'Total Quote',
                  style: GoogleFonts.poppins(
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1F2937),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 16),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    '${detail.currency ?? '\$'}${(detail.amount ?? 0).toStringAsFixed(0)}',
                    style: GoogleFonts.poppins(
                      fontSize: 33,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF0F766E),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// [detail] is passed explicitly so this method never force-unwraps
  /// provider.rfqDetails — the caller guarantees it is non-null.
  Widget _buildBottomActionBar(
    BuildContext context,
    RfqDetailsProvider provider,
    RfqDetailsModel detail,
  ) {
    final status = detail.status?.toLowerCase().trim();
    final isAccepted = status == 'accepted';
    final isRejected = status == 'rejected';

    if (isAccepted || isRejected) {
      return Positioned(
        bottom: 0,
        left: 0,
        right: 0,
        child: Container(
          key: const Key('proposal_detail_status_banner'),
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            bottom: MediaQuery.of(context).padding.bottom > 0
                ? MediaQuery.of(context).padding.bottom
                : 20,
            top: 20,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isAccepted ? Icons.check_circle : Icons.cancel,
                color: isAccepted
                    ? const Color(0xFF0F766E)
                    : const Color(0xFFDC2626),
              ),
              const SizedBox(width: 8),
              Text(
                isAccepted ? 'Proposal Accepted' : 'Proposal Rejected',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: isAccepted
                      ? const Color(0xFF0F766E)
                      : const Color(0xFFDC2626),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // ── PROVIDER VIEW: Isolated actions for Provider users ──
    if (_isProviderRole) {
      return Positioned(
        bottom: 0,
        left: 0,
        right: 0,
        child: Container(
          key: const Key('proposal_detail_provider_action_bar'),
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 16,
            bottom: MediaQuery.of(context).padding.bottom > 0
                ? MediaQuery.of(context).padding.bottom
                : 20,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                key: const Key('proposal_detail_provider_status_banner'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE6F7F5),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFF0F766E).withOpacity(0.2),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline,
                      color: Color(0xFF0F766E),
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Proposal Active • Awaiting Client Response',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF0F766E),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  key: const Key('proposal_detail_provider_back_button'),
                  onPressed: _navigateToProviderDashboard,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F766E),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    'Back to Dashboard',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          bottom: MediaQuery.of(context).padding.bottom > 0
              ? MediaQuery.of(context).padding.bottom
              : 20,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              key: const Key('proposal_detail_decline_button'),
              onTap: provider.isAccepting || provider.isRejecting
                  ? null
                  : () {
                      _showRejectDialog(context, provider);
                    },
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.only(top: 26, bottom: 24),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (provider.isRejecting)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          color: Color(0xFFDC2626),
                          strokeWidth: 2,
                        ),
                      )
                    else
                      const Icon(
                        Icons.close,
                        color: Color(0xFFDC2626),
                        size: 18,
                      ),
                    const SizedBox(width: 8),
                    Text(
                      provider.isRejecting
                          ? 'Declining...'
                          : 'Decline Proposal',
                      style: GoogleFonts.poppins(
                        fontSize: 17,
                        fontWeight: FontWeight.w500,
                        color: provider.isAccepting
                            ? Colors.grey
                            : const Color(0xFFDC2626),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              key: const Key('proposal_detail_accept_button'),
              width: double.infinity,
              height: 58,
              decoration: BoxDecoration(
                color: provider.isRejecting
                    ? Colors.grey
                    : const Color(0xFF0F766E),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: provider.isAccepting || provider.isRejecting
                      ? null
                      : () async {
                          // Capture context-dependent refs before the async gap.
                          final scaffoldMessenger = ScaffoldMessenger.of(
                            context,
                          );
                          final navigator = Navigator.of(context);

                          final success = await provider.acceptProposal(
                            widget.rfqId,
                          );
                          if (!mounted) return;

                          if (success) {
                            scaffoldMessenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Proposal accepted successfully.',
                                  style: GoogleFonts.poppins(),
                                ),
                                backgroundColor: const Color(0xFF0F766E),
                              ),
                            );
                            // Navigate to payment screens with dynamic data
                            navigator.push(
                              MaterialPageRoute(
                                builder: (context) => ChoosePaymentMethodScreen(
                                  proposalId: widget.rfqId,
                                  requiresAdvancePayment:
                                      widget.requiresAdvancePayment,
                                ),
                              ),
                            );
                          } else if (provider.actionError != null) {
                            scaffoldMessenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  provider.actionError!,
                                  style: GoogleFonts.poppins(),
                                ),
                                backgroundColor: const Color(0xFFDC2626),
                              ),
                            );
                          }
                        },
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (provider.isAccepting)
                        const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      else ...[
                        Text(
                          'Accept Proposal',
                          style: GoogleFonts.poppins(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Icon(
                          Icons.verified_outlined,
                          color: Colors.white,
                          size: 18,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showRejectDialog(BuildContext context, RfqDetailsProvider provider) {
    final reasonController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'Decline Proposal',
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1E293B),
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Are you sure you want to decline this proposal?',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: const Color(0xFF475569),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: reasonController,
                decoration: InputDecoration(
                  hintText: 'Enter reason for declining...',
                  hintStyle: GoogleFonts.poppins(
                    color: Colors.grey.shade400,
                    fontSize: 13,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: Color(0xFF0F766E)),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                ),
                maxLines: 3,
                style: GoogleFonts.poppins(fontSize: 14),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(
                'Cancel',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF64748B),
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                // Capture context-dependent ref before async gap.
                final scaffoldMessenger = ScaffoldMessenger.of(context);
                Navigator.pop(dialogContext); // Close dialog first

                final success = await provider.rejectProposal(
                  widget.rfqId,
                  rejectionReason: reasonController.text,
                );

                if (!mounted) return;

                if (success) {
                  scaffoldMessenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        'Proposal declined successfully.',
                        style: GoogleFonts.poppins(),
                      ),
                      backgroundColor: const Color(0xFFDC2626),
                    ),
                  );
                } else if (provider.actionError != null) {
                  scaffoldMessenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        provider.actionError!,
                        style: GoogleFonts.poppins(),
                      ),
                      backgroundColor: const Color(0xFFDC2626),
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                'Decline Proposal',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
