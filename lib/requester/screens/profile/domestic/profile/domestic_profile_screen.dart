import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../../../../shared/providers/auth_provider.dart';
import '../../../../providers/profile_provider.dart';
import '../../../../providers/domestic_property_provider.dart';
import '../../../../../shared/providers/notification_provider.dart';
import '../../../../providers/rfq_list_provider.dart';
import '../../../../models/profile_model.dart';
import '../../../../models/property_model.dart';
import '../../../../../shared/widgets/profile_avatar_with_indicator.dart';
import '../../../../../shared/utils/responsive_helper.dart';
import '../../../../../shared/utils/shared_preferences_helper.dart';
import '../../../../screens/auth/login_screen.dart';
import 'edit_domestic_profile_screen.dart';
import '../properties/my_properties_screen.dart';
import '../properties/add_edit_property_screen.dart';
import '../../shared/dialogs/remove_property_dialog.dart';
import '../payments/domestic_payment_methods_screen.dart';
import '../invoices/domestic_invoices_screen.dart';
import '../../commercial/settings/notification_settings_screen.dart';
import '../../commercial/support/help_support_screen.dart';
import '../../commercial/settings/app_settings_screen.dart';

class DomesticProfileScreen extends StatefulWidget {
  const DomesticProfileScreen({super.key});

  @override
  State<DomesticProfileScreen> createState() => _DomesticProfileScreenState();
}

class _DomesticProfileScreenState extends State<DomesticProfileScreen> {
  String? _cachedUserName;
  String? _cachedUserEmail;

  @override
  void initState() {
    super.initState();
    _loadLocalUserData();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<ProfileProvider>().fetchDomesticProfile(force: true);
        final notifProvider = Provider.of<NotificationProvider?>(
          context,
          listen: false,
        );
        notifProvider?.setDomestic(true);
        notifProvider?.fetchNotifications();
      }
    });
  }

  Future<void> _loadLocalUserData() async {
    final isDom = await SharedPreferencesHelper.isDomesticUser();
    if (!isDom) return;
    final name = await SharedPreferencesHelper.getUserName();
    final email = await SharedPreferencesHelper.getUserEmail();
    if (mounted) {
      setState(() {
        _cachedUserName = name;
        _cachedUserEmail = email;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileProvider>().profile;

    final String displayName = (profile?.fullName ?? '').trim().isNotEmpty
        ? profile!.fullName!.trim()
        : ((_cachedUserName ?? '').trim().isNotEmpty
              ? _cachedUserName!.trim()
              : 'home_user'.tr());

    final String displayEmail = (profile?.email ?? '').trim().isNotEmpty
        ? profile!.email!.trim()
        : ((_cachedUserEmail ?? '').trim().isNotEmpty
              ? _cachedUserEmail!.trim()
              : 'no_email_available'.tr());

    final String displayPhone = (profile?.phoneNumber ?? '').trim().isNotEmpty
        ? profile!.phoneNumber!.trim()
        : 'no_phone_available'.tr();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Curved Teal Arch Header
            _buildCurvedHeader(context, profile, displayName),
            // Profile Content Cards
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: ResponsiveHelper.constrainedCentered(
                maxWidth: ResponsiveHelper.kMaxCardWidth,
                child: Column(
                  children: [
                    // 1. Personal Information Card
                    _buildPersonalInformationCard(
                      context,
                      displayEmail,
                      displayPhone,
                    ),
                    const SizedBox(height: 16),
                    // 2. My Properties Card
                    _buildMyPropertiesCard(context),
                    const SizedBox(height: 16),
                    // 3. Additional Menu Items Card
                    _buildMenuCard(context),
                    const SizedBox(height: 20),
                    // 4. Logout Button
                    _buildLogoutButton(context),
                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCurvedHeader(
    BuildContext context,
    ProfileModel? profile,
    String displayName,
  ) {
    return ClipPath(
      clipper: _DomesticArchClipper(),
      child: Container(
        width: double.infinity,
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
        padding: EdgeInsets.only(
          top: MediaQuery.of(context).padding.top + 20,
          bottom: 40,
          left: 16,
          right: 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Avatar with green status indicator
            ProfileAvatarWithIndicator(
              imageUrl: profile?.companyLogo,
              fallbackText: displayName,
              radius: 46,
              indicatorSize: 14,
            ),
            const SizedBox(height: 12),
            // User Full Name
            Text(
              displayName,
              style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            // "Home User" pill badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF0D5F55).withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
              child: Text(
                'Home User',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                  letterSpacing: 0.3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPersonalInformationCard(
    BuildContext context,
    String email,
    String phone,
  ) {
    const tealColor = Color(0xFF0D7C66);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'personal_information'.tr(),
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF1E293B),
                ),
              ),
              InkWell(
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const EditDomesticProfileScreen(),
                    ),
                  );
                  if (!context.mounted) return;
                  _loadLocalUserData();
                  context.read<ProfileProvider>().fetchDomesticProfile(
                    force: true,
                  );
                },
                borderRadius: BorderRadius.circular(4),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  child: Text(
                    'edit'.tr(),
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: tealColor,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Email Row
          _buildInfoRow(
            icon: Icons.mail_outline,
            label: 'Email Address',
            value: email,
          ),
          const SizedBox(height: 12),
          // Phone Row
          _buildInfoRow(
            icon: Icons.phone_outlined,
            label: 'Phone Number',
            value: phone,
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    const tealColor = Color(0xFF0D7C66);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: const Color(0xFFE6FFFA),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: tealColor, size: 18),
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
                  color: const Color(0xFF94A3B8),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF1E293B),
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMyPropertiesCard(BuildContext context) {
    const tealColor = Color(0xFF0D7C66);

    return Consumer<DomesticPropertyProvider>(
      builder: (context, provider, _) {
        final properties = provider.properties;

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row: Section title, View All, and + Add Property
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const MyPropertiesScreen(),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'my_properties'.tr(),
                          style: GoogleFonts.poppins(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF1E293B),
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.chevron_right,
                          size: 18,
                          color: Color(0xFF64748B),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      InkWell(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const MyPropertiesScreen(),
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(4),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          child: Text(
                            'view_all'.tr(),
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: tealColor,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      InkWell(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const AddEditPropertyScreen(),
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(4),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          child: Text(
                            '+ ${'add_property'.tr()}',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: tealColor,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (properties.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'no_properties_yet'.tr(),
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: const Color(0xFF94A3B8),
                    ),
                  ),
                )
              else
                Column(
                  children: properties.take(2).map((property) {
                    return _buildPropertyMiniItem(context, provider, property);
                  }).toList(),
                ),
              if (properties.isNotEmpty) ...[
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.center,
                  child: TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const MyPropertiesScreen(),
                        ),
                      );
                    },
                    child: Text(
                      properties.length > 2
                          ? 'View all ${properties.length} properties'
                          : 'view_all_properties'.tr(),
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: tealColor,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildPropertyMiniItem(
    BuildContext context,
    DomesticPropertyProvider provider,
    PropertyModel property,
  ) {
    const tealColor = Color(0xFF0D7C66);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: property.isDefault
              ? const Color(0xFF0D7C66).withValues(alpha: 0.35)
              : const Color(0xFFE2E8F0),
          width: property.isDefault ? 1.4 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(
                property.isDefault
                    ? Icons.home_outlined
                    : Icons.location_on_outlined,
                size: 18,
                color: tealColor,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  property.name,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF1E293B),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Icon(Icons.home_outlined, size: 18, color: tealColor),
            ],
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 26),
            child: Text(
              property.isDefault
                  ? '${property.type} • Primary Residence • Default'
                  : '${property.type} • ${property.addressLine}',
              style: GoogleFonts.poppins(
                fontSize: 11,
                color: const Color(0xFF64748B),
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(left: 26),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            AddEditPropertyScreen(property: property),
                      ),
                    );
                  },
                  child: Text(
                    'Edit',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: tealColor,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                GestureDetector(
                  onTap: () async {
                    final confirm = await RemovePropertyDialog.show(
                      context,
                      property,
                    );
                    if (confirm == true) {
                      await provider.deleteProperty(property.id);
                    }
                  },
                  child: Text(
                    'Remove',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFFEF4444),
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

  Widget _buildMenuCard(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Payment Methods
          _buildMenuItem(
            icon: Icons.credit_card_outlined,
            iconBg: const Color(0xFFFEF3C7),
            iconColor: const Color(0xFFD97706),
            title: 'payment_methods'.tr(),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const DomesticPaymentMethodsScreen(),
                ),
              );
            },
          ),
          _buildItemDivider(),
          // My Invoices
          _buildMenuItem(
            icon: Icons.receipt_long_outlined,
            iconBg: const Color(0xFFDBEAFE),
            iconColor: const Color(0xFF2563EB),
            title: 'my_invoices'.tr(),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const DomesticInvoicesScreen(),
                ),
              );
            },
          ),
          _buildItemDivider(),
          // Notifications with dynamic unread badge
          Builder(
            builder: (context) {
              final notifProvider = Provider.of<NotificationProvider?>(context);
              final unread = notifProvider?.unreadCount ?? 0;
              return _buildMenuItem(
                icon: Icons.notifications_none_outlined,
                iconBg: const Color(0xFFF3E8FF),
                iconColor: const Color(0xFF9333EA),
                title: 'notifications'.tr(),
                badgeCount: unread > 0 ? unread : null,
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const NotificationSettingsScreen(),
                    ),
                  );
                  if (context.mounted) {
                    final np = Provider.of<NotificationProvider?>(
                      context,
                      listen: false,
                    );
                    np?.fetchNotifications();
                  }
                },
              );
            },
          ),
          _buildItemDivider(),
          // Help & Support
          _buildMenuItem(
            icon: Icons.headset_mic_outlined,
            iconBg: const Color(0xFFD1FAE5),
            iconColor: const Color(0xFF059669),
            title: 'help_and_support'.tr(),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const HelpSupportScreen()),
              );
            },
          ),
          _buildItemDivider(),
          // App Settings
          _buildMenuItem(
            icon: Icons.settings_outlined,
            iconBg: const Color(0xFFF1F5F9),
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
    required Color iconBg,
    required Color iconColor,
    required String title,
    int? badgeCount,
    required VoidCallback onTap,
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
                color: iconBg,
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
            if (badgeCount != null && badgeCount > 0) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: const BoxDecoration(
                  color: Color(0xFFEF4444),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$badgeCount',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 6),
            ],
            const Icon(Icons.chevron_right, color: Color(0xFF94A3B8), size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildItemDivider() {
    return const Divider(
      height: 1,
      thickness: 1,
      indent: 68,
      endIndent: 16,
      color: Color(0xFFF1F5F9),
    );
  }

  Widget _buildLogoutButton(BuildContext context) {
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
      child: Material(
        color: Colors.transparent,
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
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            'logout'.tr(),
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.bold,
              color: const Color(0xFF1E293B),
            ),
          ),
          content: Text(
            'logout_confirmation'.tr(),
            style: GoogleFonts.poppins(
              color: const Color(0xFF64748B),
              fontSize: 13,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(
                'cancel'.tr(),
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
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
                final propertyProvider = Provider.of<DomesticPropertyProvider?>(
                  context,
                  listen: false,
                );
                final notificationProvider = Provider.of<NotificationProvider?>(
                  context,
                  listen: false,
                );
                final rfqProvider = Provider.of<RfqListProvider?>(
                  context,
                  listen: false,
                );

                await authProvider.logout();
                profileProvider.clearProfile();
                propertyProvider?.clear();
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
                  borderRadius: BorderRadius.circular(10),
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

class _DomesticArchClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 40);
    // Convex arch sweeping down and up
    path.quadraticBezierTo(
      size.width / 2,
      size.height + 20,
      size.width,
      size.height - 40,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}
