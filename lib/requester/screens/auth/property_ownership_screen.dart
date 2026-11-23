import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../shared/constants/app_colors.dart';
import 'login_screen.dart';

import '../../../shared/api/api_exception.dart';
import '../../models/onboarding_models.dart';
import '../../services/onboarding_service.dart';
import '../../../shared/utils/responsive_helper.dart';
import '../../../shared/utils/shared_preferences_helper.dart';

/// Property Ownership screen in the requester onboarding flow.
/// Implements Own / Rental selection with conditional rental-specific UI.
class PropertyOwnershipScreen extends StatefulWidget {
  final String? onboardingId;
  final OnboardingService? onboardingService;

  const PropertyOwnershipScreen({
    super.key,
    this.onboardingId,
    this.onboardingService,
  });

  @override
  State<PropertyOwnershipScreen> createState() =>
      _PropertyOwnershipScreenState();
}

class _PropertyOwnershipScreenState extends State<PropertyOwnershipScreen> {
  /// `null` = nothing selected, `'own_property'` or `'rental_property'`
  String? _selectedType;

  /// Rental-specific state
  bool _permissionChecked = false;
  bool _shareEstimate = false;
  final TextEditingController _emailController = TextEditingController();
  bool _isLoading = false;

  late final OnboardingService _onboardingService;

  static const Color _teal = AppColors.primary;
  static const Color _iconBg = Color(0xFFD1FAE5);
  static const Color _warningBg = Color(0xFFFFF7ED);
  static const Color _warningIcon = Color(0xFFF97316);
  static const Color _warningText = Color(0xFF92400E);

  bool get _isRental => _selectedType == 'rental_property';

  @override
  void initState() {
    super.initState();
    _onboardingService = widget.onboardingService ?? OnboardingService();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    final savedEmail = await SharedPreferencesHelper.getLandlordEmail();
    if (savedEmail != null && savedEmail.isNotEmpty && mounted) {
      _emailController.text = savedEmail;
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _onSelectType(String value) {
    setState(() {
      _selectedType = value;
      // Reset rental state whenever selection changes
      if (value == 'own_property') {
        _permissionChecked = false;
        _shareEstimate = false;
        _emailController.clear();
      }
    });
  }

  Future<void> _onContinue() async {
    if (_isLoading) return;

    // 1. Nothing selected
    if (_selectedType == null) {
      _showSnack('Please select a property type to continue.');
      return;
    }

    // 2. Rental — must confirm permission
    if (_isRental && !_permissionChecked) {
      _showSnack('Please confirm landlord/owner permission to continue.');
      return;
    }

    // Landlord email validation when sharing toggle is ON
    if (_isRental && _shareEstimate) {
      final email = _emailController.text.trim();
      if (email.isEmpty) {
        _showSnack('Please enter landlord email to share estimate.');
        return;
      } else if (!email.contains('@')) {
        _showSnack('Please enter a valid email address');
        return;
      }
      // Preserve landlord email in local onboarding session state
      await SharedPreferencesHelper.saveLandlordEmail(email);
    }

    // Determine onboarding session ID
    String? effectiveOnboardingId = widget.onboardingId;
    if (effectiveOnboardingId == null || effectiveOnboardingId.trim().isEmpty) {
      effectiveOnboardingId = await SharedPreferencesHelper.getOnboardingId();
    }

    if (effectiveOnboardingId == null || effectiveOnboardingId.trim().isEmpty) {
      _showSnack(
        'Missing onboarding session. Please go back and select your account.',
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final PropertyOwnershipRequest request;
      if (_selectedType == 'rental_property') {
        request = PropertyOwnershipRequest.rental(
          permissionConfirmed: true,
          shareDigitalEstimateWithLandlord: _shareEstimate,
        );
      } else {
        request = PropertyOwnershipRequest.own();
      }

      await _onboardingService.updatePropertyOwnership(
        effectiveOnboardingId,
        request,
      );

      if (!mounted) return;

      // 3. Navigate to shared login only after API succeeds
      Navigator.of(context).push(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) =>
              LoginScreen(onboardingId: effectiveOnboardingId, isHome: true),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            const begin = Offset(1.0, 0.0);
            const end = Offset.zero;
            final tween = Tween(
              begin: begin,
              end: end,
            ).chain(CurveTween(curve: Curves.easeInOut));
            return SlideTransition(
              position: animation.drive(tween),
              child: child,
            );
          },
          transitionDuration: const Duration(milliseconds: 300),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      final errorMessage = e is ApiException
          ? e.message
          : 'Failed to save property ownership. Please try again.';
      _showSnack(errorMessage);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // ── Top bar ──────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        icon: const Icon(
                          Icons.arrow_back_ios,
                          color: Color(0xFF1F2937),
                          size: 18,
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.architecture, color: _teal, size: 22),
                        const SizedBox(width: 6),
                        Text(
                          'Fixora',
                          style: GoogleFonts.poppins(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF1F2937),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // ── Scrollable body ──────────────────────────────────────────
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ResponsiveHelper.constrainedCentered(
                  maxWidth: ResponsiveHelper.kMaxFormWidth,
                  child: SingleChildScrollView(
                    padding: ResponsiveHelper.responsiveHorizontalPadding(
                      context,
                      mobile: 20.0,
                      tablet: 32.0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 20),

                        Center(
                          child: Text(
                            'Property Ownership',
                            style: GoogleFonts.poppins(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF1F2937),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Center(
                          child: Text(
                            'Do you own or rent this space? Choose your property\ntype to set up billing and authorization preferences.',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              color: Colors.grey[500],
                              height: 1.55,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(height: 24),

                        // ── Own Property card ─────────────────────────────────
                        _PropertyCard(
                          value: 'own_property',
                          selectedType: _selectedType,
                          icon: Icons.home_outlined,
                          iconBg: _iconBg,
                          title: 'Own Property',
                          badgeLabel: 'Sweethome',
                          description:
                              'I own this home or residential property with full authority to approve repairs & upgrades.',
                          badges: const ['Full Approval', 'Direct Billing'],
                          onTap: _onSelectType,
                        ),
                        const SizedBox(height: 16),

                        // ── Rental Property card ──────────────────────────────
                        _PropertyCard(
                          value: 'rental_property',
                          selectedType: _selectedType,
                          icon: Icons.vpn_key_outlined,
                          iconBg: _iconBg,
                          title: 'Rental Property',
                          badgeLabel: 'Rented /\nLeased',
                          description:
                              'I am a tenant or leaseholder renting this residential property.',
                          badges: const [
                            'Tenant Safe',
                            'Landlord Verification',
                          ],
                          onTap: _onSelectType,
                        ),

                        // ── Rental-specific sections (animated reveal) ────────
                        AnimatedSize(
                          duration: const Duration(milliseconds: 280),
                          curve: Curves.easeInOut,
                          child: _isRental
                              ? _buildRentalSection()
                              : const SizedBox.shrink(),
                        ),

                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // ── Fixed bottom ─────────────────────────────────────────────
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: SafeArea(
                top: false,
                child: ResponsiveHelper.constrainedCentered(
                  maxWidth: ResponsiveHelper.kMaxFormWidth,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Divider(height: 1, color: Color(0xFFE5E7EB)),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _onContinue,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _teal,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2.5,
                                  ),
                                )
                              : Text(
                                  'Continue',
                                  style: GoogleFonts.poppins(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            'You can register multiple properties later · ',
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              color: Colors.grey[400],
                            ),
                          ),
                          GestureDetector(
                            onTap: () => Navigator.of(context).pop(),
                            child: Text(
                              'Back to Previous',
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: _teal,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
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

  // ── Rental-specific expandable section ───────────────────────────────────
  Widget _buildRentalSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),

        // A. Permission notice card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _warningBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _warningIcon.withValues(alpha: 0.25),
              width: 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: _warningIcon.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.warning_amber_rounded,
                  color: _warningIcon,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Landlord / Owner Permission Required',
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: _warningText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Fixora requires property owner or landlord permission before technicians can initiate structural, electrical, or plumbing alterations.',
                      style: GoogleFonts.poppins(
                        fontSize: 11.5,
                        color: _warningText,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // B. Permission checkbox
        GestureDetector(
          onTap: () => setState(() => _permissionChecked = !_permissionChecked),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: _permissionChecked ? _teal : Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: _permissionChecked ? _teal : const Color(0xFFD1D5DB),
                    width: 1.8,
                  ),
                ),
                child: _permissionChecked
                    ? const Icon(Icons.check, size: 14, color: Colors.white)
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  "I confirm I have obtained the property owner / landlord's permission to carry out these repairs and diagnostics.",
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: const Color(0xFF374151),
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // C. Digital estimate sharing
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF9FAFB),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE5E7EB), width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Toggle row
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Share digital estimate with landlord',
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF1F2937),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: _shareEstimate,
                    activeThumbColor: Colors.white,
                    activeTrackColor: _teal,
                    onChanged: (v) => setState(() => _shareEstimate = v),
                  ),
                ],
              ),

              // Email field — shown only when toggle is on
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeInOut,
                child: _shareEstimate
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 12),
                          TextField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              color: const Color(0xFF1F2937),
                            ),
                            decoration: InputDecoration(
                              hintText: 'propertymanager@example.com',
                              hintStyle: GoogleFonts.poppins(
                                fontSize: 13,
                                color: Colors.grey[400],
                              ),
                              prefixIcon: const Icon(
                                Icons.email_outlined,
                                size: 18,
                                color: Color(0xFF9CA3AF),
                              ),
                              filled: true,
                              fillColor: Colors.white,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 12,
                                horizontal: 14,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: Color(0xFFD1D5DB),
                                  width: 1.2,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: _teal,
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'A read-only quote copy will be shared automatically upon estimate finalisation.',
                            style: GoogleFonts.poppins(
                              fontSize: 10.5,
                              color: Colors.grey[400],
                              height: 1.4,
                            ),
                          ),
                        ],
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Reusable Property Card ────────────────────────────────────────────────────

class _PropertyCard extends StatelessWidget {
  final String value;
  final String? selectedType;
  final IconData icon;
  final Color iconBg;
  final String title;
  final String badgeLabel;
  final String description;
  final List<String> badges;
  final void Function(String) onTap;

  const _PropertyCard({
    required this.value,
    required this.selectedType,
    required this.icon,
    required this.iconBg,
    required this.title,
    required this.badgeLabel,
    required this.description,
    required this.badges,
    required this.onTap,
  });

  static const Color _teal = AppColors.primary;

  @override
  Widget build(BuildContext context) {
    final bool isSelected = selectedType == value;

    return GestureDetector(
      onTap: () => onTap(value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? _teal : const Color(0xFFE5E7EB),
            width: isSelected ? 2 : 1.2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: _teal.withValues(alpha: 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : [
                  const BoxShadow(
                    color: Color(0x0A000000),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon + title + badge chip + checkmark
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: isSelected ? _teal.withValues(alpha: 0.12) : iconBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    icon,
                    size: 22,
                    color: isSelected ? _teal : const Color(0xFF065F46),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1F2937),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? _teal.withValues(alpha: 0.1)
                              : const Color(0xFFF3F4F6),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          badgeLabel,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                            color: isSelected ? _teal : Colors.grey[500],
                            height: 1.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: isSelected
                      ? Container(
                          key: const ValueKey('check'),
                          width: 26,
                          height: 26,
                          decoration: const BoxDecoration(
                            color: _teal,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check,
                            size: 15,
                            color: Colors.white,
                          ),
                        )
                      : Container(
                          key: const ValueKey('empty'),
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0xFFD1D5DB),
                              width: 1.5,
                            ),
                          ),
                        ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Description
            Text(
              description,
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: Colors.grey[500],
                height: 1.55,
              ),
            ),
            const SizedBox(height: 12),

            // Bottom badges
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: badges.map((badge) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? _teal.withValues(alpha: 0.08)
                        : const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.check_circle_outline,
                        size: 11,
                        color: isSelected ? _teal : Colors.grey[400],
                      ),
                      const SizedBox(width: 4),
                      Text(
                        badge,
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: isSelected ? _teal : Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
