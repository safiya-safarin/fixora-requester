import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../../../../shared/providers/auth_provider.dart';
import '../../../../providers/profile_provider.dart';
import '../../../../../shared/providers/notification_provider.dart';
import '../../../../models/profile_model.dart';
import '../../../../../shared/widgets/profile_avatar_with_indicator.dart';
import '../../../../../shared/widgets/common_shimmer.dart';
import '../../../../../shared/utils/image_url_helper.dart';
import '../../../../../shared/utils/responsive_helper.dart';
import '../../../../screens/auth/login_screen.dart';
import '../company/company_information_screen.dart';
import '../company/edit_company_profile_screen.dart';
import '../payments/commercial_payment_methods_screen.dart';
import '../invoices/commercial_invoices_screen.dart';
import '../settings/notification_settings_screen.dart';
import '../support/help_support_screen.dart';
import '../settings/app_settings_screen.dart';
import '../verification/enterprise_verification_intro_screen.dart';
import '../verification/enterprise_verification_status_screen.dart';
import '../../../../providers/enterprise_verification_provider.dart';
import '../../../../providers/rfq_list_provider.dart';
import '../../../../models/enterprise_verification_model.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProfileProvider>().fetchProfile();
      final notifProvider = Provider.of<NotificationProvider?>(
        context,
        listen: false,
      );
      notifProvider?.fetchNotifications();
    });
  }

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
                    height: 220,
                    radius: BorderRadius.circular(24),
                  ),
                  const SizedBox(height: 16),
                  AppShimmerCard(
                    height: 180,
                    radius: BorderRadius.circular(20),
                  ),
                  const SizedBox(height: 16),
                  AppShimmerCard(
                    height: 180,
                    radius: BorderRadius.circular(20),
                  ),
                  const SizedBox(height: 16),
                  AppShimmerCard(
                    height: 260,
                    radius: BorderRadius.circular(20),
                  ),
                ],
              ),
            );
          }

          final companyName = (profile?.companyName ?? '').trim().isNotEmpty
              ? profile!.companyName!.trim()
              : 'ABC Facilities Ltd.';

          return RefreshIndicator(
            color: const Color(0xFF0F766E),
            onRefresh: () => provider.fetchProfile(force: true),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Column(
                children: [
                  // 1. Profile Header (Teal Curved Header, Avatar, Name, Badges, Edit Button)
                  _buildProfileHeader(context, profile, companyName),

                  // Main Content Cards
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    child: ResponsiveHelper.constrainedCentered(
                      maxWidth: ResponsiveHelper.kMaxCardWidth,
                      child: Column(
                        children: [
                          // 2. Company Information Card (Tapping opens CompanyInformationScreen)
                          _buildCompanyInformationCard(context, profile),
                          const SizedBox(height: 16),

                          // 3. Company Details Card
                          _buildCompanyDetailsCard(context, profile),
                          const SizedBox(height: 16),

                          // 4. Profile Menu Sections (One single white card with 6 items)
                          _buildMenuSection(context),
                          const SizedBox(height: 16),

                          // 5. Logout Card
                          _buildLogoutCard(context),
                          const SizedBox(height: 16),

                          // App Version Label
                          Text(
                            'APP VERSION 2.4.12',
                            style: GoogleFonts.poppins(
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFF94A3B8),
                              letterSpacing: 1.0,
                            ),
                          ),
                          const SizedBox(
                            height: 90,
                          ), // Bottom padding for bottom nav
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // -------------------------------------------------------------
  // 1. PROFILE HEADER
  // -------------------------------------------------------------
  Widget _buildProfileHeader(
    BuildContext context,
    ProfileModel? profile,
    String companyName,
  ) {
    final logoUrl = ImageUrlHelper.getProfileImageUrl(profile?.companyLogo);
    final isVerified = profile?.isVerified ?? false;

    return ClipPath(
      clipper: _CommercialCurvedHeaderClipper(),
      child: Container(
        width: double.infinity,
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
        padding: EdgeInsets.only(
          top: MediaQuery.of(context).padding.top + 16,
          bottom: 36,
          left: 16,
          right: 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Circular Avatar with small camera/edit indicator at bottom-right
            GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const EditCompanyProfileScreen(),
                  ),
                );
              },
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  ProfileAvatarWithIndicator(
                    radius: 46,
                    imageUrl: logoUrl,
                    name: companyName,
                    fallbackText: companyName,
                    showIndicator: true,
                    indicatorColor: const Color(0xFF22C55E),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.16),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.camera_alt,
                          size: 13,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Company Name
            Text(
              companyName,
              style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),

            // "Commercial  •  Unverified / Verified" Row
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Commercial',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
                Text(
                  '  •  ',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.35),
                      width: 0.8,
                    ),
                  ),
                  child: Text(
                    isVerified ? 'Verified' : 'Unverified',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // "Edit Company Profile" outlined/light-filled pill button directly opens EditCompanyProfileScreen
            GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const EditCompanyProfileScreen(),
                  ),
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.45),
                    width: 1,
                  ),
                ),
                child: Text(
                  'edit_company_profile'.tr(),
                  style: GoogleFonts.poppins(
                    fontSize: 12,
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
  }

  // -------------------------------------------------------------
  // 2. COMPANY INFORMATION CARD (Opens CompanyInformationScreen)
  // -------------------------------------------------------------
  Widget _buildCompanyInformationCard(
    BuildContext context,
    ProfileModel? profile,
  ) {
    final email = (profile?.email ?? '').trim().isNotEmpty
        ? profile!.email!.trim()
        : 'info@abcfacilities.com';

    final phone = (profile?.phoneNumber ?? '').trim().isNotEmpty
        ? profile!.phoneNumber!.trim()
        : '+1 800 555 0199';

    final registration = (profile?.registrationNumber ?? '').trim().isNotEmpty
        ? profile!.registrationNumber!.trim()
        : 'REG-987654321';

    final address = (profile?.address ?? '').trim().isNotEmpty
        ? profile!.address!.trim()
        : 'Business Park 4, London, UK';

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CompanyInformationScreen()),
        );
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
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
            // Header: Company Information + Edit/View Action
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'company_information'.tr(),
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1E293B),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const CompanyInformationScreen(),
                      ),
                    );
                  },
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 8, bottom: 2),
                    child: Text(
                      'edit'.tr(),
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF0F766E),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // 1. Company Email
            _buildInfoRow(
              icon: Icons.mail_outline,
              label: 'company_email'.tr(),
              value: email,
            ),
            const SizedBox(height: 14),

            // 2. Business Phone
            _buildInfoRow(
              icon: Icons.phone_outlined,
              label: 'business_phone'.tr(),
              value: phone,
            ),
            const SizedBox(height: 14),

            // 3. Company Registration
            _buildInfoRow(
              icon: Icons.badge_outlined,
              label: 'company_registration'.tr(),
              value: registration,
            ),
            const SizedBox(height: 14),

            // 4. Company Address
            _buildInfoRow(
              icon: Icons.home_outlined,
              label: 'company_address'.tr(),
              value: address,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: const Color(0xFFE8F6F4), // Light teal icon container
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
                  fontWeight: FontWeight.w400,
                  color: const Color(0xFF94A3B8),
                ),
              ),
              const SizedBox(height: 1),
              Text(
                value,
                style: GoogleFonts.poppins(
                  fontSize: 13,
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

  // -------------------------------------------------------------
  // 3. COMPANY DETAILS CARD
  // -------------------------------------------------------------
  Widget _buildCompanyDetailsCard(BuildContext context, ProfileModel? profile) {
    final companyType = (profile?.companyType ?? '').trim().isNotEmpty
        ? profile!.companyType!.trim()
        : 'Limited Liability';

    final industry = (profile?.industry ?? '').trim().isNotEmpty
        ? profile!.industry!.trim()
        : ((profile?.businessCategory ?? '').trim().isNotEmpty
              ? profile!.businessCategory!.trim()
              : 'Facility Management');

    final website = (profile?.website ?? '').trim().isNotEmpty
        ? profile!.website!.trim()
        : 'www.abcfacilities.com';

    final registeredAddress = (profile?.address ?? '').trim().isNotEmpty
        ? profile!.address!.trim()
        : 'Business Park 4, London, UK, EC1A 1BB';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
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
          // Header: Company Details + View / Edit Action
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'company_details'.tr(),
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1E293B),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const CompanyInformationScreen(),
                    ),
                  );
                },
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.only(left: 8, bottom: 2),
                  child: Text(
                    'view_edit'.tr(),
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF0F766E),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 1. Company Type
          _buildDetailRow(label: 'company_type'.tr(), value: companyType),
          _buildDetailsDivider(),

          // 2. Industry
          _buildDetailRow(label: 'industry'.tr(), value: industry),
          _buildDetailsDivider(),

          // 3. Business Website (Teal colored text)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                'business_website'.tr(),
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: const Color(0xFF64748B),
                ),
              ),
              Flexible(
                child: GestureDetector(
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Opening $website...'),
                        duration: const Duration(seconds: 1),
                      ),
                    );
                  },
                  child: Text(
                    website,
                    textAlign: TextAlign.right,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF0F766E), // Teal text for website
                      decoration: TextDecoration.underline,
                      decorationColor: const Color(0xFF0F766E),
                    ),
                  ),
                ),
              ),
            ],
          ),
          _buildDetailsDivider(),

          // 4. Registered Address (label above, address string below)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'registered_address'.tr(),
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: const Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                registeredAddress,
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
    );
  }

  Widget _buildDetailRow({required String label, required String value}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 13,
            fontWeight: FontWeight.w400,
            color: const Color(0xFF64748B),
          ),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF1E293B),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDetailsDivider() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 12),
      child: Divider(color: Color(0xFFF1F5F9), height: 1, thickness: 1),
    );
  }

  // -------------------------------------------------------------
  // 4. PROFILE MENU SECTIONS (1 single container with 6 items)
  // -------------------------------------------------------------
  Widget _buildMenuSection(BuildContext context) {
    final notifProvider = Provider.of<NotificationProvider?>(context);
    final unreadCount = notifProvider?.unreadCount ?? 0;

    return Container(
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
          // 1. Enterprise Verification
          _buildMenuItem(
            icon: Icons.verified_outlined,
            iconBgColor: const Color(0xFFDCFCE7), // Mint green
            iconColor: const Color(0xFF10B981),
            title: 'enterprise_verification'.tr(),
            onTap: () {
              final isVerified =
                  context.read<ProfileProvider>().profile?.isVerified ?? false;
              final verificationStatus = context
                  .read<EnterpriseVerificationProvider>()
                  .status;

              if (isVerified ||
                  verificationStatus == VerificationStatus.inProgress ||
                  verificationStatus == VerificationStatus.approved) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const EnterpriseVerificationStatusScreen(),
                  ),
                );
              } else {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const EnterpriseVerificationIntroScreen(),
                  ),
                );
              }
            },
          ),
          _buildMenuDivider(),

          // 2. Payment Methods
          _buildMenuItem(
            icon: Icons.credit_card_outlined,
            iconBgColor: const Color(0xFFFFEDD5), // Peach / Orange
            iconColor: const Color(0xFFF97316),
            title: 'payment_methods'.tr(),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const CommercialPaymentMethodsScreen(),
                ),
              );
            },
          ),
          _buildMenuDivider(),

          // 3. My Invoices
          _buildMenuItem(
            icon: Icons.description_outlined,
            iconBgColor: const Color(0xFFDBEAFE), // Light Blue
            iconColor: const Color(0xFF3B82F6),
            title: 'my_invoices'.tr(),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const CommercialInvoicesScreen(),
                ),
              );
            },
          ),
          _buildMenuDivider(),

          // 4. Notifications (shows unread badge if > 0)
          _buildMenuItem(
            icon: Icons.notifications_none,
            iconBgColor: const Color(0xFFF3E8FF), // Light Purple
            iconColor: const Color(0xFFA855F7),
            title: 'notifications'.tr(),
            badgeCount: unreadCount,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const NotificationSettingsScreen(),
                ),
              );
            },
          ),
          _buildMenuDivider(),

          // 5. Help & Support
          _buildMenuItem(
            icon: Icons.headset_mic_outlined,
            iconBgColor: const Color(0xFFCCFBF1), // Light Mint / Teal
            iconColor: const Color(0xFF14B8A6),
            title: 'help_and_support'.tr(),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const HelpSupportScreen()),
              );
            },
          ),
          _buildMenuDivider(),

          // 6. App Settings
          _buildMenuItem(
            icon: Icons.settings_outlined,
            iconBgColor: const Color(0xFFF1F5F9), // Light Slate
            iconColor: const Color(0xFF64748B),
            title: 'app_settings'.tr(),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AppSettingsScreen()),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
    required String title,
    required VoidCallback onTap,
    int badgeCount = 0,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: iconBgColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF1E293B),
                ),
              ),
            ),
            // Unread badge (hidden if 0)
            if (badgeCount > 0) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFEF4444), // Red badge
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  badgeCount.toString(),
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 6),
            ],
            const Icon(Icons.chevron_right, color: Color(0xFFCBD5E1), size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuDivider() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 16),
      child: Divider(color: Color(0xFFF8FAFC), height: 1, thickness: 1),
    );
  }

  // -------------------------------------------------------------
  // 5. LOGOUT SECTION
  // -------------------------------------------------------------
  Widget _buildLogoutCard(BuildContext context) {
    return Container(
      width: double.infinity,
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
      child: InkWell(
        onTap: () => _showLogoutDialog(context),
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.logout, color: Color(0xFFEF4444), size: 18),
              const SizedBox(width: 8),
              Text(
                'logout'.tr(),
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFFEF4444),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'logout'.tr(),
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.w600,
              color: const Color(0xFF1E293B),
            ),
          ),
          content: Text(
            'logout_confirmation'.tr(),
            style: GoogleFonts.poppins(color: const Color(0xFF475569)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(
                'cancel'.tr(),
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF64748B),
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(dialogContext);
                final authProvider = Provider.of<AuthProvider>(
                  context,
                  listen: false,
                );
                final profileProvider = Provider.of<ProfileProvider>(
                  context,
                  listen: false,
                );
                final notificationProvider = Provider.of<NotificationProvider?>(
                  context,
                  listen: false,
                );
                final enterpriseProvider =
                    Provider.of<EnterpriseVerificationProvider?>(
                      context,
                      listen: false,
                    );
                final rfqProvider = Provider.of<RfqListProvider?>(
                  context,
                  listen: false,
                );

                await authProvider.logout();
                profileProvider.clearProfile();
                enterpriseProvider?.clear();
                rfqProvider?.clear();
                notificationProvider?.clearNotifications();

                if (context.mounted) {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const LoginScreen(isProvider: false),
                    ),
                    (route) => false,
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                elevation: 0,
              ),
              child: Text(
                'Logout',
                style: GoogleFonts.poppins(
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

class _CommercialCurvedHeaderClipper extends CustomClipper<Path> {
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
