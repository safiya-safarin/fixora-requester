import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../../providers/profile_provider.dart';
import '../../../../../shared/widgets/common_shimmer.dart';
import 'edit_company_profile_screen.dart';

class CompanyInformationScreen extends StatelessWidget {
  const CompanyInformationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Consumer<ProfileProvider>(
        builder: (context, provider, child) {
          final profile = provider.profile;

          if (provider.isLoading && profile == null) {
            return SingleChildScrollView(
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 20,
                left: 16,
                right: 16,
                bottom: 40,
              ),
              child: Column(
                children: [
                  AppShimmerCard(
                    height: 180,
                    radius: BorderRadius.circular(20),
                  ),
                  const SizedBox(height: 16),
                  AppShimmerCard(
                    height: 150,
                    radius: BorderRadius.circular(20),
                  ),
                  const SizedBox(height: 16),
                  AppShimmerCard(
                    height: 160,
                    radius: BorderRadius.circular(20),
                  ),
                ],
              ),
            );
          }

          final companyName = (profile?.companyName ?? '').trim().isNotEmpty
              ? profile!.companyName!.trim()
              : 'VERSAL AXIS Ltd.';

          final regNumber =
              (profile?.registrationNumber ?? '').trim().isNotEmpty
              ? profile!.registrationNumber!.trim()
              : 'REG-AX-99283745';

          final industry = (profile?.industry ?? '').trim().isNotEmpty
              ? profile!.industry!.trim()
              : ((profile?.businessCategory ?? '').trim().isNotEmpty
                    ? profile!.businessCategory!.trim()
                    : 'Asset Management');

          final email = (profile?.email ?? '').trim().isNotEmpty
              ? profile!.email!.trim()
              : 'admin@versalaxis.com';

          final phone = (profile?.phoneNumber ?? '').trim().isNotEmpty
              ? profile!.phoneNumber!.trim()
              : '+1 (555) 900-4050';

          final website = (profile?.website ?? '').trim().isNotEmpty
              ? profile!.website!.trim()
              : 'www.versalaxis.com';

          final registeredAddress = (profile?.address ?? '').trim().isNotEmpty
              ? profile!.address!.trim()
              : 'Level 42, Axis Tower, 100 Financial Way, London, EC2A 2BB';

          final mailingAddress = (profile?.address ?? '').trim().isNotEmpty
              ? profile!.address!.trim()
              : 'P.O. Box 7721, Central Station, London, UK';

          return RefreshIndicator(
            color: const Color(0xFF0F766E),
            onRefresh: () => provider.fetchProfile(force: true),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                children: [
                  // 1. Inverted Curved Teal Header with Overlapping Basic Info Card
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Semicircular Inverted Teal Curved Header
                      ClipPath(
                        clipper: _CompanyInfoCurvedHeaderClipper(),
                        child: Container(
                          width: double.infinity,
                          height: 180,
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color(0xFF0F766E), // Fixora Teal
                                Color(0xFF14B8A6), // Vibrant Teal
                              ],
                            ),
                          ),
                          padding: EdgeInsets.only(
                            top: MediaQuery.of(context).padding.top + 12,
                            left: 16,
                            right: 16,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              GestureDetector(
                                onTap: () => Navigator.pop(context),
                                child: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.22),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Center(
                                    child: Icon(
                                      Icons.chevron_left,
                                      color: Colors.white,
                                      size: 26,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(
                                    'Company Information',
                                    style: GoogleFonts.poppins(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Basic Info Card Overlapping the Inverted Teal Curved Header
                      Padding(
                        padding: const EdgeInsets.only(
                          top: 105,
                          left: 16,
                          right: 16,
                        ),
                        child: _buildBasicInfoCard(
                          companyName: companyName,
                          regNumber: regNumber,
                          industry: industry,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // 2. Contact Details Card
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _buildContactDetailsCard(
                      email: email,
                      phone: phone,
                      website: website,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 3. Address Details Card
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _buildAddressDetailsCard(
                      registeredAddress: registeredAddress,
                      mailingAddress: mailingAddress,
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          );
        },
      ),
      // 4. Fixed Full-Width "Edit Information" Teal Button at Bottom
      bottomNavigationBar: Container(
        color: Colors.white,
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          MediaQuery.of(context).padding.bottom + 12,
        ),
        child: SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const EditCompanyProfileScreen(),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F766E),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.edit_outlined, size: 17),
                const SizedBox(width: 8),
                Text(
                  'Edit Information',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // BASIC INFO CARD
  // -------------------------------------------------------------
  Widget _buildBasicInfoCard({
    required String companyName,
    required String regNumber,
    required String industry,
  }) {
    return _buildSectionCard(
      title: 'Basic Info',
      children: [
        // Company Name
        _buildFieldDisplay(label: 'COMPANY NAME', value: companyName),
        const SizedBox(height: 16),

        // Registration Number
        _buildFieldDisplay(label: 'REGISTRATION NUMBER', value: regNumber),
        const SizedBox(height: 16),

        // Industry (in light mint/teal pill badge)
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'INDUSTRY',
              style: GoogleFonts.poppins(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF94A3B8),
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F6F4), // Light mint / teal badge
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                industry,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF0F766E),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // -------------------------------------------------------------
  // CONTACT DETAILS CARD
  // -------------------------------------------------------------
  Widget _buildContactDetailsCard({
    required String email,
    required String phone,
    required String website,
  }) {
    return _buildSectionCard(
      title: 'Contact Details',
      children: [
        // Business Email
        _buildIconRow(
          icon: Icons.mail_outline,
          label: 'Business Email',
          value: email,
        ),
        const SizedBox(height: 14),

        // Phone Number
        _buildIconRow(
          icon: Icons.phone_outlined,
          label: 'Phone Number',
          value: phone,
        ),
        const SizedBox(height: 14),

        // Website (Teal colored text)
        _buildIconRow(
          icon: Icons.language,
          label: 'Website',
          value: website,
          valueColor: const Color(0xFF0F766E),
        ),
      ],
    );
  }

  // -------------------------------------------------------------
  // ADDRESS DETAILS CARD
  // -------------------------------------------------------------
  Widget _buildAddressDetailsCard({
    required String registeredAddress,
    required String mailingAddress,
  }) {
    return _buildSectionCard(
      title: 'Address Details',
      children: [
        // Registered Address
        _buildIconRow(
          icon: Icons.home_outlined,
          label: 'REGISTERED ADDRESS',
          value: registeredAddress,
          isLabelUppercase: true,
        ),
        const SizedBox(height: 14),

        // Mailing Address
        _buildIconRow(
          icon: Icons.markunread_mailbox_outlined,
          label: 'MAILING ADDRESS',
          value: mailingAddress,
          isLabelUppercase: true,
        ),
      ],
    );
  }

  // -------------------------------------------------------------
  // REUSABLE SECTION CARD WITH TEAL VERTICAL ACCENT
  // -------------------------------------------------------------
  Widget _buildSectionCard({
    required String title,
    required List<Widget> children,
  }) {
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
          Row(
            children: [
              Container(
                width: 4,
                height: 16,
                decoration: BoxDecoration(
                  color: const Color(0xFF0F766E),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF1E293B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          ...children,
        ],
      ),
    );
  }

  Widget _buildFieldDisplay({required String label, required String value}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF94A3B8),
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1E293B),
          ),
        ),
      ],
    );
  }

  Widget _buildIconRow({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
    bool isLabelUppercase = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: const Color(0xFFE8F6F4),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: const Color(0xFF0F766E), size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: isLabelUppercase
                      ? FontWeight.w600
                      : FontWeight.w400,
                  color: const Color(0xFF94A3B8),
                  letterSpacing: isLabelUppercase ? 0.4 : 0,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: valueColor ?? const Color(0xFF1E293B),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// Inverted curved header clipper for Company Information
class _CompanyInfoCurvedHeaderClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 35);
    path.quadraticBezierTo(
      size.width / 2,
      size.height + 15,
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
