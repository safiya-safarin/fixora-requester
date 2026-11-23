import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:provider/provider.dart';
import '../../../../providers/profile_provider.dart';
import '../../../../widgets/home/requester_bottom_nav_widget.dart';

class TermsConditionsScreen extends StatelessWidget {
  const TermsConditionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final isDomestic =
        Provider.of<ProfileProvider?>(context)?.isDomestic ?? false;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Column(
        children: [
          // 1. Curved Teal Header
          ClipPath(
            clipper: _TermsArchClipper(),
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(16, topPadding + 12, 16, 42),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF0F766E), // Deep Teal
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
                      'terms_conditions'.tr(),
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),

                  const SizedBox(width: 38),
                ],
              ),
            ),
          ),

          // 2. Legal Content Document Card
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Last Updated Subtitle
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 12),
                    child: Text(
                      'Last Updated: October 2023',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  ),

                  // White Rounded Document Card
                  Container(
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
                        _buildSection(
                          number: '1.',
                          title: 'Acceptance of Terms',
                          body:
                              'By accessing or using the ${isDomestic ? 'Fixora Home' : 'Fixora Commercial'} app, you agree to be bound by these Terms and Conditions. If you do not agree with any part of these terms, you must not use our services.',
                        ),
                        const SizedBox(height: 18),
                        _buildSection(
                          number: '2.',
                          title: 'User Responsibilities',
                          body:
                              'Users are responsible for maintaining the confidentiality of their account credentials and for all activities that occur under their account. You agree to provide accurate, current, and complete information during registration.',
                        ),
                        const SizedBox(height: 18),
                        _buildSection(
                          number: '3.',
                          title: 'Service Bookings & Cancellations',
                          body:
                              'All service bookings made through the app are subject to availability and confirmation. Cancellations must be made within 24 hours of the scheduled service time to avoid potential service fees.',
                        ),
                        const SizedBox(height: 18),
                        _buildSection(
                          number: '4.',
                          title: 'Payment Terms',
                          body:
                              'Payments for services rendered through Fixora are processed via our secure third-party payment gateways. By using these services, you agree to our pricing structure and any applicable transaction fees.',
                        ),
                        const SizedBox(height: 18),
                        _buildSection(
                          number: '5.',
                          title: 'Limitation of Liability',
                          body:
                              'Fixora shall not be liable for any indirect, incidental, special, or consequential damages resulting from the use or inability to use the platform. We do not guarantee continuous or secure access to our services.',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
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

  Widget _buildSection({
    required String number,
    required String title,
    required String body,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$number $title',
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1E293B),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          body,
          style: GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: FontWeight.w400,
            color: const Color(0xFF475569),
            height: 1.55,
          ),
        ),
      ],
    );
  }
}

class _TermsArchClipper extends CustomClipper<Path> {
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
