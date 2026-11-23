import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:provider/provider.dart';
import '../../../../providers/profile_provider.dart';
import '../../../../../shared/utils/shared_preferences_helper.dart';
import '../../../../widgets/home/requester_bottom_nav_widget.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  bool _initialized = false;
  bool _isSaving = false;

  // Push Notifications section
  bool _bookingUpdates = true;
  bool _serviceRequestUpdates = true;
  bool _estimateNotifications = true;

  // Email Notifications section
  bool _paymentNotifications = true;
  bool _invoiceNotifications = true;
  bool _providerUpdates = true;
  bool _promotionalNotifications = false;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final sru = await SharedPreferencesHelper.getServiceRequestUpdates();
    final en = await SharedPreferencesHelper.getEstimateNotifications();
    final inotif = await SharedPreferencesHelper.getInvoiceNotifications();
    final pu = await SharedPreferencesHelper.getProviderUpdates();

    if (mounted) {
      setState(() {
        _serviceRequestUpdates = sru;
        _estimateNotifications = en;
        _invoiceNotifications = inotif;
        _providerUpdates = pu;
      });
    }

    final isDomestic = await SharedPreferencesHelper.isDomesticUser();
    if (isDomestic && mounted) {
      final provider = context.read<ProfileProvider>();
      final settings = await provider.fetchDomesticSettings();
      if (mounted && settings.isNotEmpty) {
        final notifs =
            settings['notificationPreferences'] is Map<String, dynamic>
            ? settings['notificationPreferences'] as Map<String, dynamic>
            : settings;
        setState(() {
          if (notifs['bookingUpdates'] != null) {
            _bookingUpdates = notifs['bookingUpdates'] == true;
          }
          if (notifs['paymentUpdates'] != null) {
            _paymentNotifications = notifs['paymentUpdates'] == true;
          }
          if (notifs['pushNotifications'] != null) {
            final pushVal = notifs['pushNotifications'] == true;
            _serviceRequestUpdates = pushVal;
            _estimateNotifications = pushVal;
          }
          if (notifs['emailNotifications'] != null) {
            final emailVal = notifs['emailNotifications'] == true;
            _providerUpdates = emailVal;
            _invoiceNotifications = emailVal;
          }
          if (notifs['promotionalNotifications'] != null) {
            _promotionalNotifications =
                notifs['promotionalNotifications'] == true;
          }
          _initialized = true;
        });
      }
    }
  }

  void _syncWithBackend(ProfileProvider provider) {
    if (_initialized || provider.isDomestic) return;

    final profile = provider.profile;
    final preferences = profile?.notificationPreferences;
    if (preferences != null) {
      _bookingUpdates = preferences.bookingUpdates;
      _paymentNotifications = preferences.paymentUpdates;
      _promotionalNotifications = preferences.promotionalNotifications;
      _initialized = true;
    }
  }

  Future<void> _handleSaveChanges() async {
    setState(() {
      _isSaving = true;
    });

    final provider = context.read<ProfileProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final isDomestic = await SharedPreferencesHelper.isDomesticUser();

    final bool success;
    if (isDomestic) {
      success = await provider.updateDomesticSettings(
        notificationPreferences: {
          'pushNotifications': _serviceRequestUpdates || _bookingUpdates,
          'bookingUpdates': _bookingUpdates,
          'paymentUpdates': _paymentNotifications,
          'emailNotifications': _providerUpdates || _invoiceNotifications,
          'promotionalNotifications': _promotionalNotifications,
        },
      );
    } else {
      // Commercial profile update
      success = await provider.updateNotificationSettings(
        bookingUpdates: _bookingUpdates,
        paymentUpdates: _paymentNotifications,
        emailNotifications: _providerUpdates,
        promotionalNotifications: _promotionalNotifications,
      );
    }

    // 2. Persist extended preferences locally
    await SharedPreferencesHelper.setServiceRequestUpdates(
      _serviceRequestUpdates,
    );
    await SharedPreferencesHelper.setEstimateNotifications(
      _estimateNotifications,
    );
    await SharedPreferencesHelper.setInvoiceNotifications(
      _invoiceNotifications,
    );
    await SharedPreferencesHelper.setProviderUpdates(_providerUpdates);

    if (!mounted) return;

    setState(() {
      _isSaving = false;
    });

    if (success) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'preference_updated_success'.tr(),
            style: GoogleFonts.poppins(fontSize: 13),
          ),
          backgroundColor: const Color(0xFF0F766E),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    } else {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            provider.errorMessage ?? 'Failed to update notification settings.',
            style: GoogleFonts.poppins(fontSize: 13),
          ),
          backgroundColor: const Color(0xFFEF4444),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final provider = context.watch<ProfileProvider>();
    _syncWithBackend(provider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Column(
        children: [
          // 1. Curved Teal Header
          ClipPath(
            clipper: _NotificationArchClipper(),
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
                      'push_notifications'.tr(),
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

          // 2. Settings Sections
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // SECTION 1: Push Notifications
                  _buildSectionHeader('push_notifications'.tr()),
                  const SizedBox(height: 8),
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
                        _buildSwitchTile(
                          title: 'Booking Updates',
                          value: _bookingUpdates,
                          onChanged: (val) {
                            setState(() => _bookingUpdates = val);
                          },
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16),
                          child: Divider(color: Color(0xFFF1F5F9), height: 1),
                        ),
                        _buildSwitchTile(
                          title: 'service_request_updates'.tr(),
                          value: _serviceRequestUpdates,
                          onChanged: (val) {
                            setState(() => _serviceRequestUpdates = val);
                          },
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16),
                          child: Divider(color: Color(0xFFF1F5F9), height: 1),
                        ),
                        _buildSwitchTile(
                          title: 'estimate_notifications'.tr(),
                          value: _estimateNotifications,
                          onChanged: (val) {
                            setState(() => _estimateNotifications = val);
                          },
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // SECTION 2: Email Notifications
                  _buildSectionHeader('email_notifications'.tr()),
                  const SizedBox(height: 8),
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
                        _buildSwitchTile(
                          title: 'Payment Notifications',
                          value: _paymentNotifications,
                          onChanged: (val) {
                            setState(() => _paymentNotifications = val);
                          },
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16),
                          child: Divider(color: Color(0xFFF1F5F9), height: 1),
                        ),
                        _buildSwitchTile(
                          title: 'invoice_notifications'.tr(),
                          value: _invoiceNotifications,
                          onChanged: (val) {
                            setState(() => _invoiceNotifications = val);
                          },
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16),
                          child: Divider(color: Color(0xFFF1F5F9), height: 1),
                        ),
                        _buildSwitchTile(
                          title: 'provider_updates'.tr(),
                          value: _providerUpdates,
                          onChanged: (val) {
                            setState(() => _providerUpdates = val);
                          },
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16),
                          child: Divider(color: Color(0xFFF1F5F9), height: 1),
                        ),
                        _buildSwitchTile(
                          title: 'promotional_notifications'.tr(),
                          value: _promotionalNotifications,
                          onChanged: (val) {
                            setState(() => _promotionalNotifications = val);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 3. Fixed Save Changes Button
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            decoration: BoxDecoration(
              color: Colors.white,
              border: const Border(top: BorderSide(color: Color(0xFFF1F5F9))),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _handleSaveChanges,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F766E),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          'save_changes'.tr(),
                          style: GoogleFonts.poppins(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                ),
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

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: GoogleFonts.poppins(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: const Color(0xFF1E293B),
        ),
      ),
    );
  }

  Widget _buildSwitchTile({
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              title,
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF1E293B),
              ),
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeTrackColor: const Color(0xFF0F766E),
            activeThumbColor: Colors.white,
          ),
        ],
      ),
    );
  }
}

class _NotificationArchClipper extends CustomClipper<Path> {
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
