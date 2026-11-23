import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/utils/responsive_helper.dart';
import '../../../shared/utils/shared_preferences_helper.dart';
import '../home/requester_home_screen.dart';

/// Screen displayed immediately after successful Requester login.
/// Handles both Domestic (Home) and Commercial Requesters,
/// routing each account type to its corresponding dashboard.
class LoginSuccessScreen extends StatefulWidget {
  final bool? isDomestic;
  final String? userName;
  final String? userEmail;

  const LoginSuccessScreen({
    super.key,
    this.isDomestic,
    this.userName,
    this.userEmail,
  });

  @override
  State<LoginSuccessScreen> createState() => _LoginSuccessScreenState();
}

class _LoginSuccessScreenState extends State<LoginSuccessScreen> {
  bool _isNavigating = false;

  Future<void> _handleGoToDashboard() async {
    if (_isNavigating) return;
    setState(() => _isNavigating = true);

    final isDomestic =
        widget.isDomestic ?? await SharedPreferencesHelper.isDomesticUser();

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (context) => isDomestic
            ? const DomesticHomeScreen()
            : const RequesterHomeScreen(),
      ),
      (route) => false,
    );
  }

  void _handleContactSupport() {
    debugPrint("Contact Support Clicked");
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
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
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Contact Support',
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Need assistance with your Fixora account or have questions? Our support team is here to help.',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: const Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD1FAE5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.email_outlined,
                    color: Color(0xFF0F766E),
                  ),
                ),
                title: Text(
                  'support@fixora.com',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF1E293B),
                  ),
                ),
                subtitle: Text(
                  'Average response time: under 1 hour',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: const Color(0xFF94A3B8),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F766E),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('Close'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background Painter matching curved wave design
          Positioned.fill(
            child: CustomPaint(painter: _LoginSuccessBackgroundPainter()),
          ),

          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Center(
                      child: ResponsiveHelper.constrainedCentered(
                        maxWidth: ResponsiveHelper.kMaxFormWidth,
                        child: Padding(
                          padding: ResponsiveHelper.responsiveHorizontalPadding(
                            context,
                            mobile: 24.0,
                            tablet: 36.0,
                          ),
                          child: IntrinsicHeight(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                // Top Section: Badge, Title, Subtitle
                                Column(
                                  children: [
                                    SizedBox(
                                      height:
                                          ResponsiveHelper.isShortScreen(
                                            context,
                                          )
                                          ? 24
                                          : 48,
                                    ),

                                    // Concentric Rings Checkmark Badge
                                    Center(
                                      child: _buildCheckmarkIllustration(),
                                    ).animate().scale(
                                      duration: 500.ms,
                                      curve: Curves.easeOutBack,
                                    ),

                                    SizedBox(
                                      height:
                                          ResponsiveHelper.isShortScreen(
                                            context,
                                          )
                                          ? 20
                                          : 32,
                                    ),

                                    // Main Title
                                    Text(
                                          'Login Successful',
                                          key: const Key('login_success_title'),
                                          textAlign: TextAlign.center,
                                          style: GoogleFonts.poppins(
                                            fontSize: 27,
                                            fontWeight: FontWeight.w700,
                                            color: const Color(0xFF0F766E),
                                            letterSpacing: -0.5,
                                          ),
                                        )
                                        .animate()
                                        .fadeIn(duration: 400.ms)
                                        .slideY(begin: 0.1),

                                    const SizedBox(height: 8),

                                    // Subtitle
                                    Text(
                                      'You have successfully logged in to your Fixora account.',
                                      key: const Key('login_success_subtitle'),
                                      textAlign: TextAlign.center,
                                      style: GoogleFonts.poppins(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w400,
                                        color: const Color(0xFF64748B),
                                        height: 1.4,
                                      ),
                                    ).animate().fadeIn(
                                      duration: 450.ms,
                                      delay: 100.ms,
                                    ),
                                  ],
                                ),

                                // Bottom Section: Welcome Card, Button, Footer
                                Column(
                                  children: [
                                    SizedBox(
                                      height:
                                          ResponsiveHelper.isShortScreen(
                                            context,
                                          )
                                          ? 24
                                          : 48,
                                    ),

                                    // Welcome Status Card
                                    _buildWelcomeCard()
                                        .animate()
                                        .fadeIn(duration: 400.ms, delay: 200.ms)
                                        .slideY(begin: 0.1),

                                    const SizedBox(height: 20),

                                    // Primary Action: Go to Dashboard
                                    _buildDashboardButton().animate().fadeIn(
                                      duration: 400.ms,
                                      delay: 300.ms,
                                    ),

                                    const SizedBox(height: 18),

                                    // Footer: Need help? Contact Support
                                    _buildContactSupportFooter()
                                        .animate()
                                        .fadeIn(
                                          duration: 400.ms,
                                          delay: 350.ms,
                                        ),

                                    const SizedBox(height: 16),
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
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Triple concentric ring illustration
  Widget _buildCheckmarkIllustration() {
    return Container(
      width: 176,
      height: 176,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFFD8F3E5).withValues(alpha: 0.70),
      ),
      child: Center(
        child: Container(
          width: 136,
          height: 136,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFFB9EBD8),
          ),
          child: Center(
            child: Container(
              width: 100,
              height: 100,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFF0F766E), // Dark Teal center
              ),
              child: const Icon(
                Icons.check_rounded,
                color: Colors.white,
                size: 52,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Welcome Card matching reference card styling
  Widget _buildWelcomeCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFA7F3D0), width: 1.0),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFF0F766E),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.dashboard_customize_outlined,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Workspace Ready',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Access your services, quotes, and active requests.',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: const Color(0xFF64748B),
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Primary button: Go to Dashboard
  Widget _buildDashboardButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        key: const Key('go_to_dashboard_button'),
        onPressed: _handleGoToDashboard,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Go to Dashboard',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.arrow_forward, color: Colors.white, size: 20),
          ],
        ),
      ),
    );
  }

  /// Footer: Need help? Contact Support
  Widget _buildContactSupportFooter() {
    return GestureDetector(
      key: const Key('contact_support_button'),
      onTap: _handleContactSupport,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: RichText(
          textAlign: TextAlign.center,
          text: TextSpan(
            text: 'Need help? ',
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w400,
              color: const Color(0xFF64748B),
            ),
            children: [
              TextSpan(
                text: 'Contact Support',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF1E293B),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Custom curved two-tone background painter matching Fixora theme
class _LoginSuccessBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // 1. Bottom/Base color: very soft mint
    final Paint basePaint = Paint()..color = const Color(0xFFF4FBF7);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), basePaint);

    // 2. Top curved header: soft warm sage-cream
    final Paint curvePaint = Paint()
      ..color = const Color(0xFFF3EFE6)
      ..style = PaintingStyle.fill;

    final Path path = Path();
    path.lineTo(0, size.height * 0.42);

    path.cubicTo(
      size.width * 0.25,
      size.height * 0.52,
      size.width * 0.75,
      size.height * 0.52,
      size.width,
      size.height * 0.42,
    );

    path.lineTo(size.width, 0);
    path.close();

    canvas.drawPath(path, curvePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
