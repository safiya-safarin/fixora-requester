import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../../../models/faq_model.dart';
import '../../../../providers/support_provider.dart';
import '../../../../widgets/home/requester_bottom_nav_widget.dart';
import '../../commercial/support/chat_support_screen.dart';

class FaqDetailsScreen extends StatefulWidget {
  final FaqItemModel faq;

  const FaqDetailsScreen({super.key, required this.faq});

  @override
  State<FaqDetailsScreen> createState() => _FaqDetailsScreenState();
}

class _FaqDetailsScreenState extends State<FaqDetailsScreen> {
  bool? _isHelpful;

  void _recordFeedback(bool helpful) {
    setState(() {
      _isHelpful = helpful;
    });

    context.read<SupportProvider>().submitFaqFeedback(widget.faq.id, helpful);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'feedback_submitted'.tr(),
          style: GoogleFonts.poppins(fontSize: 13),
        ),
        backgroundColor: const Color(0xFF0F766E),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  List<FaqItemModel> _getRelatedArticles(List<FaqItemModel> allFaqs) {
    return allFaqs
        .where(
          (f) => f.id != widget.faq.id && f.category == widget.faq.category,
        )
        .take(2)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final supportProvider = context.watch<SupportProvider>();
    final relatedArticles = _getRelatedArticles(supportProvider.allFaqs);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Curved Teal Header
            _buildCurvedHeader(context),

            // 2. Main Article Content
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),

                  // Article Card
                  _buildArticleCard(),
                  const SizedBox(height: 24),

                  // Related Articles
                  if (relatedArticles.isNotEmpty) ...[
                    Text(
                      'related_articles'.tr(),
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF1E293B),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...relatedArticles.map(
                      (relFaq) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _buildRelatedCard(relFaq),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Contact Support Button & Avg response time
                  _buildContactSupportButton(context),
                  const SizedBox(height: 40),
                ],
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
  // 1. CURVED HEADER
  // -------------------------------------------------------------
  Widget _buildCurvedHeader(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    return ClipPath(
      clipper: _FaqDetailsArchClipper(),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(16, topPadding + 12, 16, 42),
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
            // Back Button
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
                'faq_details'.tr(),
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),

            // Balancing spacer
            const SizedBox(width: 38),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // 2. MAIN ARTICLE CARD
  // -------------------------------------------------------------
  Widget _buildArticleCard() {
    final steps = widget.faq.steps;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Question Title
          Text(
            widget.faq.question,
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 12),

          // Intro / Answer Text
          Text(
            widget.faq.answer,
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w400,
              color: const Color(0xFF64748B),
              height: 1.5,
            ),
          ),

          // Step-by-step items if available
          if (steps != null && steps.isNotEmpty) ...[
            const SizedBox(height: 16),
            ...steps.asMap().entries.map((entry) {
              final stepIndex = entry.key + 1;
              final stepText = entry.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      decoration: const BoxDecoration(
                        color: Color(0xFFCCFBF1), // Pastel mint
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          '$stepIndex',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF0F766E),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        stepText,
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                          color: const Color(0xFF334155),
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],

          const SizedBox(height: 18),
          const Divider(color: Color(0xFFF1F5F9), height: 1),
          const SizedBox(height: 16),

          // Was this helpful? Section
          Center(
            child: Column(
              children: [
                Text(
                  'was_this_helpful'.tr(),
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Yes Button
                    OutlinedButton.icon(
                      onPressed: () => _recordFeedback(true),
                      icon: Icon(
                        Icons.thumb_up_alt_outlined,
                        size: 16,
                        color: _isHelpful == true
                            ? const Color(0xFF0F766E)
                            : const Color(0xFF64748B),
                      ),
                      label: Text(
                        'yes'.tr(),
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _isHelpful == true
                              ? const Color(0xFF0F766E)
                              : const Color(0xFF1E293B),
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: _isHelpful == true
                            ? const Color(0xFFCCFBF1)
                            : Colors.white,
                        side: BorderSide(
                          color: _isHelpful == true
                              ? const Color(0xFF0F766E)
                              : const Color(0xFFE2E8F0),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // No Button
                    OutlinedButton.icon(
                      onPressed: () => _recordFeedback(false),
                      icon: Icon(
                        Icons.thumb_down_alt_outlined,
                        size: 16,
                        color: _isHelpful == false
                            ? const Color(0xFFEF4444)
                            : const Color(0xFF64748B),
                      ),
                      label: Text(
                        'no'.tr(),
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _isHelpful == false
                              ? const Color(0xFFEF4444)
                              : const Color(0xFF1E293B),
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: _isHelpful == false
                            ? const Color(0xFFFEE2E2)
                            : Colors.white,
                        side: BorderSide(
                          color: _isHelpful == false
                              ? const Color(0xFFEF4444)
                              : const Color(0xFFE2E8F0),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // 3. RELATED ARTICLE CARD
  // -------------------------------------------------------------
  Widget _buildRelatedCard(FaqItemModel relFaq) {
    return InkWell(
      onTap: () {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => FaqDetailsScreen(faq: relFaq)),
        );
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFF1F5F9)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: relFaq.iconBgColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(relFaq.icon, color: relFaq.iconColor, size: 18),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                relFaq.question,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF1E293B),
                ),
              ),
            ),
            const Icon(Icons.chevron_right, color: Color(0xFFCBD5E1), size: 20),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // 4. CONTACT SUPPORT BUTTON
  // -------------------------------------------------------------
  Widget _buildContactSupportButton(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ChatSupportScreen()),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F766E),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'contact_support'.tr(),
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_forward, color: Colors.white, size: 16),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'avg_response_time'.tr(),
          style: GoogleFonts.poppins(
            fontSize: 11,
            color: const Color(0xFF94A3B8),
          ),
        ),
      ],
    );
  }
}

// -------------------------------------------------------------
// FAQ DETAILS ARCH CLIPPER
// -------------------------------------------------------------
class _FaqDetailsArchClipper extends CustomClipper<Path> {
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
