import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:provider/provider.dart';
import '../../../../../shared/constants/support_config.dart';
import '../../../../providers/profile_provider.dart';
import '../../../../providers/support_provider.dart';
import '../../../../widgets/home/requester_bottom_nav_widget.dart';

class CallSupportScreen extends StatefulWidget {
  const CallSupportScreen({super.key});

  @override
  State<CallSupportScreen> createState() => _CallSupportScreenState();
}

class _CallSupportScreenState extends State<CallSupportScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.read<ProfileProvider>().isDomestic) {
        context.read<SupportProvider>().fetchDomesticSupportContact();
      }
    });
  }

  Future<void> _dialNumber(String dialNumber, String display) async {
    final uri = Uri(scheme: 'tel', path: dialNumber);
    try {
      final launched = await launchUrl(uri);
      if (!launched && mounted) {
        _showContactFallbackDialog(
          title: 'Direct Support Line',
          content:
              'You can call our dedicated support team directly at:\n\n$display',
        );
      }
    } catch (_) {
      if (mounted) {
        _showContactFallbackDialog(
          title: 'Direct Support Line',
          content:
              'You can call our dedicated support team directly at:\n\n$display',
        );
      }
    }
  }

  Future<void> _sendEmail(String email) async {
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
          content: 'You can write to our support team at:\n\n$email',
        );
      }
    } catch (_) {
      if (mounted) {
        _showContactFallbackDialog(
          title: 'Email Support',
          content: 'You can write to our support team at:\n\n$email',
        );
      }
    }
  }

  Future<void> _openWebsite(String url) async {
    var formattedUrl = url;
    if (!formattedUrl.startsWith('http://') &&
        !formattedUrl.startsWith('https://')) {
      formattedUrl = 'https://$formattedUrl';
    }
    final uri = Uri.parse(formattedUrl);
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        _showContactFallbackDialog(
          title: 'Official Website',
          content: 'Visit our official website at:\n\n$url',
        );
      }
    } catch (_) {
      if (mounted) {
        _showContactFallbackDialog(
          title: 'Official Website',
          content: 'Visit our official website at:\n\n$url',
        );
      }
    }
  }

  void _showContactFallbackDialog({
    required String title,
    required String content,
  }) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          title,
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w700,
            fontSize: 16,
            color: const Color(0xFF1E293B),
          ),
        ),
        content: Text(
          content,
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
  }

  @override
  Widget build(BuildContext context) {
    final supportContact = context
        .watch<SupportProvider>()
        .domesticSupportContact;
    final directPhone =
        (supportContact?.phone != null && supportContact!.phone!.isNotEmpty)
        ? supportContact.phone!
        : SupportConfig.supportPhone;
    final directDial = directPhone.replaceAll(RegExp(r'[^0-9+]'), '');
    final email =
        (supportContact?.email != null && supportContact!.email!.isNotEmpty)
        ? supportContact.email!
        : SupportConfig.supportEmail;
    final website = supportContact?.website;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // 1. Curved Teal Header
            _buildCurvedHeader(context),

            // 2. Main Content Cards
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  const SizedBox(height: 16),

                  // Direct Support Line Card
                  _buildDirectSupportCard(
                    context,
                    phone: directPhone,
                    dialPhone: directDial,
                  ),
                  const SizedBox(height: 16),

                  // Emergency Contact Card
                  _buildEmergencyContactCard(context),
                  const SizedBox(height: 28),

                  // Prefer writing to us?
                  _buildEmailOption(email: email),

                  // Website Option if available
                  if (website != null && website.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _buildWebsiteOption(website: website),
                  ],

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
      clipper: _CallArchClipper(),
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
                'call_support'.tr(),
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
  // 2. DIRECT SUPPORT LINE CARD
  // -------------------------------------------------------------
  Widget _buildDirectSupportCard(
    BuildContext context, {
    required String phone,
    required String dialPhone,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Pastel circular headset icon
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: Color(0xFFCCFBF1), // Pastel mint/teal
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Icon(
                Icons.headset_mic_outlined,
                color: Color(0xFF0F766E),
                size: 32,
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Subtitle
          Text(
            'direct_support_line'.tr(),
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF64748B),
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 6),

          // Phone Number
          Text(
            phone,
            style: GoogleFonts.poppins(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF0F766E),
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(height: 4),

          // Hours
          Text(
            SupportConfig.supportHours,
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: const Color(0xFF94A3B8),
            ),
          ),
          const SizedBox(height: 22),

          // Call Now Button
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: () => _dialNumber(dialPhone, phone),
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
                    'call_now'.tr(),
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.arrow_forward,
                    color: Colors.white,
                    size: 16,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // 3. EMERGENCY CONTACT CARD
  // -------------------------------------------------------------
  Widget _buildEmergencyContactCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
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
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: Color(0xFFDCFCE7), // Pastel green
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(
                    Icons.emergency_outlined,
                    color: Color(0xFF16A34A),
                    size: 22,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'emergency_contact'.tr(),
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF1E293B),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'emergency_contact_desc'.tr(),
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(color: Color(0xFFF1F5F9), height: 1),
          const SizedBox(height: 14),

          // Number & Availability Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: InkWell(
                  onTap: () => _dialNumber(
                    SupportConfig.emergencyPhoneDial,
                    SupportConfig.emergencyPhone,
                  ),
                  child: Text(
                    SupportConfig.emergencyPhone,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFCCFBF1),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  'available_24_7'.tr(),
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF0F766E),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // 4. PREFER WRITING TO US? EMAIL OPTION
  // -------------------------------------------------------------
  Widget _buildEmailOption({required String email}) {
    return Column(
      children: [
        Text(
          'prefer_writing_to_us'.tr(),
          style: GoogleFonts.poppins(
            fontSize: 12,
            color: const Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: () => _sendEmail(email),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'go_to_email_support'.tr(),
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF0F766E),
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.link, color: Color(0xFF0F766E), size: 16),
            ],
          ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------
  // 5. WEBSITE OPTION
  // -------------------------------------------------------------
  Widget _buildWebsiteOption({required String website}) {
    return GestureDetector(
      onTap: () => _openWebsite(website),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.language, color: Color(0xFF0F766E), size: 16),
          const SizedBox(width: 6),
          Text(
            website,
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF0F766E),
              decoration: TextDecoration.underline,
            ),
          ),
        ],
      ),
    );
  }
}

// -------------------------------------------------------------
// CALL ARCH CLIPPER
// -------------------------------------------------------------
class _CallArchClipper extends CustomClipper<Path> {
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
