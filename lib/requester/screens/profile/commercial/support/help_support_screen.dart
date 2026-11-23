import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../../../../shared/constants/support_config.dart';
import '../../../../models/support_ticket_model.dart';
import '../../../../providers/profile_provider.dart';
import '../../../../providers/support_provider.dart';
import '../../../../../shared/widgets/profile_avatar_with_indicator.dart';
import '../../../../widgets/home/requester_bottom_nav_widget.dart';
import '../../../../../shared/utils/image_url_helper.dart';
import '../../../../../shared/utils/responsive_helper.dart';
import '../settings/account_security_screen.dart';
import 'call_support_screen.dart';
import 'chat_support_screen.dart';
import '../../shared/faq/common_faqs_screen.dart';
import '../../shared/faq/faq_details_screen.dart';
import '../../shared/faq/search_results_screen.dart';

class HelpSupportScreen extends StatefulWidget {
  const HelpSupportScreen({super.key});

  @override
  State<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends State<HelpSupportScreen> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _subjectController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final GlobalKey _ticketFormKey = GlobalKey();

  String? _selectedCategory;
  final Set<String> _expandedFaqIds = {'faq_1'}; // Default first FAQ open

  // Form validation errors
  String? _subjectError;
  String? _categoryError;
  String? _descriptionError;

  final List<String> _issueCategories = [
    'Account & Security',
    'Payments & Billing',
    'Service Management',
    'Technical Issue',
    'Other Inquiries',
  ];

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      context.read<SupportProvider>().setSearchQuery(_searchController.text);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.read<ProfileProvider>().isDomestic) {
        context.read<SupportProvider>().fetchDomesticSupportContact();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _subjectController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _toggleFaq(String faqId) {
    setState(() {
      if (_expandedFaqIds.contains(faqId)) {
        _expandedFaqIds.remove(faqId);
      } else {
        _expandedFaqIds.add(faqId);
      }
    });
  }

  Future<void> _handleEmailContact() async {
    final supportContact = context
        .read<SupportProvider>()
        .domesticSupportContact;
    final email =
        (supportContact?.email != null && supportContact!.email!.isNotEmpty)
        ? supportContact.email!
        : SupportConfig.supportEmail;

    final uri = Uri(
      scheme: 'mailto',
      path: email,
      queryParameters: {'subject': 'Fixora Support Request'},
    );

    try {
      final launched = await launchUrl(uri);
      if (!launched && mounted) {
        _showContactFallbackDialog(
          title: 'Email Support',
          content: 'You can reach our dedicated support team at:\n\n$email',
        );
      }
    } catch (_) {
      if (mounted) {
        _showContactFallbackDialog(
          title: 'Email Support',
          content: 'You can reach our dedicated support team at:\n\n$email',
        );
      }
    }
  }

  void _handleCallContact() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CallSupportScreen()),
    );
  }

  void _handleChatContact() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ChatSupportScreen()),
    );
  }

  void _showContactFallbackDialog({
    required String title,
    required String content,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          title,
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1E293B),
          ),
        ),
        content: Text(
          content,
          style: GoogleFonts.poppins(
            fontSize: 14,
            color: const Color(0xFF475569),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Close',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                color: const Color(0xFF0F766E),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _scrollToTicketForm() {
    final context = _ticketFormKey.currentContext;
    if (context != null) {
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _submitTicket() async {
    final subject = _subjectController.text.trim();
    final category = _selectedCategory?.trim() ?? '';
    final description = _descriptionController.text.trim();

    setState(() {
      _subjectError = subject.isEmpty ? 'subject_required'.tr() : null;
      _categoryError = category.isEmpty ? 'category_required'.tr() : null;
      _descriptionError = description.isEmpty
          ? 'description_required'.tr()
          : null;
    });

    if (_subjectError != null ||
        _categoryError != null ||
        _descriptionError != null) {
      return;
    }

    final provider = context.read<SupportProvider>();
    final success = await provider.submitSupportTicket(
      SupportTicketRequest(
        subject: subject,
        category: category,
        description: description,
      ),
    );

    if (!mounted) return;

    if (success) {
      final ticketRef = provider.submittedTicketNumber ?? 'N/A';
      _subjectController.clear();
      _descriptionController.clear();
      setState(() {
        _selectedCategory = null;
      });

      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              const Icon(
                Icons.check_circle_outline,
                color: Color(0xFF10B981),
                size: 26,
              ),
              const SizedBox(width: 8),
              Text(
                'request_submitted'.tr(),
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          content: Text(
            'Your ticket has been recorded. Ticket reference: $ticketRef.\nOur team will review your inquiry shortly.',
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: const Color(0xFF475569),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                'ok'.tr(),
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF0F766E),
                ),
              ),
            ),
          ],
        ),
      );
    } else {
      final errorMsg =
          provider.ticketError ?? 'Failed to submit support request.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMsg, style: GoogleFonts.poppins(fontSize: 13)),
          backgroundColor: const Color(0xFFEF4444),
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  void _openViewAllFaqs(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CommonFaqsScreen()),
    );
  }

  void _openCategoryArticles(String categoryName) {
    if (categoryName.toLowerCase() == 'account & security') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const AccountSecurityScreen()),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CommonFaqsScreen(initialCategory: categoryName),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileProvider = context.watch<ProfileProvider>();
    final isDomestic = profileProvider.isDomestic;
    final profile = profileProvider.profile;
    final avatarUrl = ImageUrlHelper.getProfileImageUrl(profile?.companyLogo);
    final displayName =
        profile?.companyName ??
        profile?.fullName ??
        (isDomestic ? 'Home User' : 'Commercial User');

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Curved Teal Header with Profile Avatar
            _buildCurvedHeader(context, avatarUrl, displayName),

            // 2. Main Body Content
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ResponsiveHelper.constrainedCentered(
                maxWidth: ResponsiveHelper.kMaxCardWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),

                    // Quick Contact Options (Email, Chat, Call)
                    _buildQuickContactOptions(),
                    const SizedBox(height: 24),

                    // Common FAQs Section
                    _buildCommonFaqsSection(context),
                    const SizedBox(height: 24),

                    // Categories Section
                    _buildCategoriesSection(),
                    const SizedBox(height: 24),

                    // "Still need help?" Card
                    _buildStillNeedHelpCard(),
                    const SizedBox(height: 24),

                    // Create Support Ticket Form
                    Container(
                      key: _ticketFormKey,
                      child: _buildCreateTicketForm(),
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: RequesterBottomNavWidget(
        currentIndex: 3,
        onTap: (index) {
          if (index != 3) {
            Navigator.popUntil(context, (route) => route.isFirst);
          }
        },
      ),
    );
  }

  // -------------------------------------------------------------
  // 1. CURVED TEAL HEADER WITH SEARCH
  // -------------------------------------------------------------
  Widget _buildCurvedHeader(
    BuildContext context,
    String? avatarUrl,
    String displayName,
  ) {
    final topPadding = MediaQuery.of(context).padding.top;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Curved teal arch background
        ClipPath(
          clipper: _HelpSupportArchClipper(),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(16, topPadding + 12, 16, 52),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF0F766E), // Deep Fixora Teal
                  Color(0xFF14B8A6), // Vibrant Teal
                ],
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Back Button (circular translucent)
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.arrow_back_ios_new,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
                ),

                // Title
                Expanded(
                  child: Text(
                    'help_and_support'.tr(),
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),

                // Profile Avatar with green indicator
                ProfileAvatarWithIndicator(
                  radius: 20,
                  imageUrl: avatarUrl,
                  fallbackText: displayName,
                  showIndicator: true,
                  indicatorColor: const Color(0xFF22C55E),
                ),
              ],
            ),
          ),
        ),

        // Search bar floating directly below header
        Positioned(
          left: 16,
          right: 16,
          bottom: 0,
          child: Container(
            height: 50,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                const Icon(Icons.search, color: Color(0xFF94A3B8), size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (query) {
                      if (query.trim().isNotEmpty) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                SearchResultsScreen(initialQuery: query.trim()),
                          ),
                        );
                      }
                    },
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: const Color(0xFF1E293B),
                    ),
                    decoration: InputDecoration(
                      hintText: 'search_help_articles'.tr(),
                      hintStyle: GoogleFonts.poppins(
                        fontSize: 13,
                        color: const Color(0xFF94A3B8),
                      ),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                  ),
                ),
                if (_searchController.text.isNotEmpty)
                  GestureDetector(
                    onTap: () {
                      _searchController.clear();
                      context.read<SupportProvider>().setSearchQuery('');
                    },
                    child: const Icon(
                      Icons.close,
                      color: Color(0xFF94A3B8),
                      size: 18,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------
  // 2. QUICK CONTACT OPTIONS (Email, Chat, Call)
  // -------------------------------------------------------------
  Widget _buildQuickContactOptions() {
    return Row(
      children: [
        // Email Card
        Expanded(
          child: _buildContactCard(
            label: 'email'.tr(),
            icon: Icons.mail_outline,
            iconBgColor: const Color(0xFFCCFBF1), // Pastel mint/cyan
            iconColor: const Color(0xFF0F766E),
            onTap: _handleEmailContact,
          ),
        ),
        const SizedBox(width: 12),

        // Chat Card
        Expanded(
          child: _buildContactCard(
            label: 'chat'.tr(),
            icon: Icons.chat_bubble_outline,
            iconBgColor: const Color(0xFFFFEDD5), // Pastel peach/orange
            iconColor: const Color(0xFFF97316),
            onTap: _handleChatContact,
          ),
        ),
        const SizedBox(width: 12),

        // Call Card
        Expanded(
          child: _buildContactCard(
            label: 'call'.tr(),
            icon: Icons.phone_outlined,
            iconBgColor: const Color(0xFFDCFCE7), // Pastel light green
            iconColor: const Color(0xFF16A34A),
            onTap: _handleCallContact,
          ),
        ),
      ],
    );
  }

  Widget _buildContactCard({
    required String label,
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFF1F5F9)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: iconBgColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF1E293B),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // 3. COMMON FAQS SECTION
  // -------------------------------------------------------------
  Widget _buildCommonFaqsSection(BuildContext context) {
    final supportProvider = context.watch<SupportProvider>();
    final faqs = supportProvider.filteredFaqs;
    final isSearching = supportProvider.searchQuery.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'common_faqs'.tr(),
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1E293B),
              ),
            ),
            GestureDetector(
              onTap: () => _openViewAllFaqs(context),
              child: Text(
                'view_all'.tr(),
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF0F766E),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFF1F5F9)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: faqs.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      isSearching
                          ? 'No articles found matching "${supportProvider.searchQuery}".'
                          : 'No FAQs available.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: const Color(0xFF94A3B8),
                      ),
                    ),
                  ),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  itemCount: isSearching ? faqs.length : faqs.take(4).length,
                  separatorBuilder: (context, index) => const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Divider(color: Color(0xFFF8FAFC), height: 1),
                  ),
                  itemBuilder: (context, index) {
                    final faq = faqs[index];
                    final isExpanded = _expandedFaqIds.contains(faq.id);

                    return InkWell(
                      onTap: () => _toggleFaq(faq.id),
                      borderRadius: BorderRadius.circular(16),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: faq.iconBgColor,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    faq.icon,
                                    color: faq.iconColor,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Text(
                                    faq.question,
                                    style: GoogleFonts.poppins(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF1E293B),
                                    ),
                                  ),
                                ),
                                Icon(
                                  isExpanded
                                      ? Icons.keyboard_arrow_down
                                      : Icons.chevron_right,
                                  color: const Color(0xFF94A3B8),
                                  size: 18,
                                ),
                              ],
                            ),
                            if (isExpanded) ...[
                              const SizedBox(height: 10),
                              Padding(
                                padding: const EdgeInsets.only(left: 52),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      faq.answer,
                                      style: GoogleFonts.poppins(
                                        fontSize: 12,
                                        color: const Color(0xFF64748B),
                                        height: 1.5,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    GestureDetector(
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                FaqDetailsScreen(faq: faq),
                                          ),
                                        );
                                      },
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            'read_full_guide'.tr(),
                                            style: GoogleFonts.poppins(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: const Color(0xFF0F766E),
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          const Icon(
                                            Icons.arrow_forward,
                                            size: 14,
                                            color: Color(0xFF0F766E),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------
  // 4. CATEGORIES SECTION
  // -------------------------------------------------------------
  Widget _buildCategoriesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'categories_header'.tr(),
          style: GoogleFonts.poppins(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF64748B),
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFF1F5F9)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            children: [
              _buildCategoryTile(
                icon: Icons.home_outlined,
                title: 'category_account_security'.tr(),
                onTap: () => _openCategoryArticles('Account & Security'),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Divider(color: Color(0xFFF1F5F9), height: 1),
              ),
              _buildCategoryTile(
                icon: Icons.credit_card_outlined,
                title: 'category_payments_billing'.tr(),
                onTap: () => _openCategoryArticles('Payments & Billing'),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Divider(color: Color(0xFFF1F5F9), height: 1),
              ),
              _buildCategoryTile(
                icon: Icons.add,
                title: 'category_service_management'.tr(),
                onTap: () => _openCategoryArticles('Service Management'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF0F766E), size: 20),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF1E293B),
                ),
              ),
            ),
            const Icon(Icons.chevron_right, color: Color(0xFFCBD5E1), size: 18),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // 5. "STILL NEED HELP?" CARD
  // -------------------------------------------------------------
  Widget _buildStillNeedHelpCard() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0F766E), // Deep Teal
            Color(0xFF14B8A6), // Vibrant Teal
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F766E).withValues(alpha: 0.18),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Decorative background watermark circles
          Positioned(
            right: -20,
            bottom: -30,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
          ),
          Positioned(
            right: 40,
            bottom: -50,
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.05),
              ),
            ),
          ),

          // Content
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'still_need_help'.tr(),
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'still_need_help_desc'.tr(),
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: Colors.white.withValues(alpha: 0.9),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _scrollToTicketForm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    'create_a_ticket'.tr(),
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
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // 6. CREATE SUPPORT TICKET FORM
  // -------------------------------------------------------------
  Widget _buildCreateTicketForm() {
    final supportProvider = context.watch<SupportProvider>();
    final isSubmitting = supportProvider.isSubmittingTicket;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Subject Field
          Text(
            'subject'.tr(),
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(12),
              border: _subjectError != null
                  ? Border.all(color: const Color(0xFFEF4444))
                  : null,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: TextField(
              controller: _subjectController,
              enabled: !isSubmitting,
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: const Color(0xFF1E293B),
              ),
              decoration: InputDecoration(
                hintText: 'enter_request_subject'.tr(),
                hintStyle: GoogleFonts.poppins(
                  fontSize: 13,
                  color: const Color(0xFF94A3B8),
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          if (_subjectError != null) ...[
            const SizedBox(height: 4),
            Text(
              _subjectError!,
              style: GoogleFonts.poppins(
                fontSize: 11,
                color: const Color(0xFFEF4444),
              ),
            ),
          ],
          const SizedBox(height: 16),

          // 2. Select Issue Category Dropdown
          Text(
            'select_issue_category'.tr(),
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(12),
              border: _categoryError != null
                  ? Border.all(color: const Color(0xFFEF4444))
                  : null,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedCategory,
                hint: Text(
                  'choose_a_category'.tr(),
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    color: const Color(0xFF94A3B8),
                  ),
                ),
                isExpanded: true,
                icon: const Icon(
                  Icons.keyboard_arrow_down,
                  color: Color(0xFF94A3B8),
                  size: 20,
                ),
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: const Color(0xFF1E293B),
                ),
                items: _issueCategories.map((category) {
                  return DropdownMenuItem<String>(
                    value: category,
                    child: Text(category),
                  );
                }).toList(),
                onChanged: isSubmitting
                    ? null
                    : (val) {
                        setState(() {
                          _selectedCategory = val;
                          _categoryError = null;
                        });
                      },
              ),
            ),
          ),
          if (_categoryError != null) ...[
            const SizedBox(height: 4),
            Text(
              _categoryError!,
              style: GoogleFonts.poppins(
                fontSize: 11,
                color: const Color(0xFFEF4444),
              ),
            ),
          ],
          const SizedBox(height: 16),

          // 3. Describe Your Issue Field
          Text(
            'describe_your_issue'.tr(),
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(12),
              border: _descriptionError != null
                  ? Border.all(color: const Color(0xFFEF4444))
                  : null,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: TextField(
              controller: _descriptionController,
              enabled: !isSubmitting,
              maxLines: 4,
              minLines: 3,
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: const Color(0xFF1E293B),
              ),
              decoration: InputDecoration(
                hintText: 'tell_us_more'.tr(),
                hintStyle: GoogleFonts.poppins(
                  fontSize: 13,
                  color: const Color(0xFF94A3B8),
                ),
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
          if (_descriptionError != null) ...[
            const SizedBox(height: 4),
            Text(
              _descriptionError!,
              style: GoogleFonts.poppins(
                fontSize: 11,
                color: const Color(0xFFEF4444),
              ),
            ),
          ],
          const SizedBox(height: 20),

          // Submit Request Button
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton(
              onPressed: isSubmitting ? null : _submitTicket,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F766E),
                disabledBackgroundColor: const Color(
                  0xFF0F766E,
                ).withValues(alpha: 0.6),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: isSubmitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      'submit_request'.tr(),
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

// -------------------------------------------------------------
// CURVED ARCH CLIPPER
// -------------------------------------------------------------
class _HelpSupportArchClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 35);
    path.quadraticBezierTo(
      size.width / 2,
      size.height + 20,
      size.width,
      size.height - 35,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}
