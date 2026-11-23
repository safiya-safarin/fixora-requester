import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:country_code_picker/country_code_picker.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/utils/phone_number_utils.dart';
import '../../../shared/utils/responsive_helper.dart';
import '../../../shared/utils/shared_preferences_helper.dart';
import '../../services/onboarding_service.dart';
import '../../models/onboarding_models.dart';
import '../../widgets/auth/requester_auth_background.dart';
import 'signup_success_screen.dart';

/// Single Requester Signup Screen ("Create your account")
/// Contains all fields on one screen in exact order:
/// 1. Full name
/// 2. Mobile number (with country code picker)
/// 3. Email
/// 4. Password (with visibility toggle)
/// 5. Occupation dropdown ('Home' or 'Commercial')
/// 6. Property Type section (when Occupation == 'Home': 'Own Property' vs 'Tenant')
/// 7. Conditional property details:
///    - Compact when 'Own Property' is selected
///    - Expanded in-place when 'Tenant' is selected (Rented Property card,
///      badges, landlord warning, permission checkbox, estimate sharing toggle, landlord email)
///    - When 'Commercial': displays Company Name input and hides residential fields
/// 8. Continue button (validates visible fields, submits to backend, navigates to SignupSuccessScreen)
class SignupScreen extends StatefulWidget {
  final bool isProvider;
  final String? onboardingId;
  final String? initialFullName;
  final String? initialPhone;
  final String? initialEmail;
  final String? initialPassword;
  final String? initialOccupation;
  final String? initialCountry;
  final String? initialPropertyType;

  const SignupScreen({
    super.key,
    this.isProvider = false,
    this.onboardingId,
    this.initialFullName,
    this.initialPhone,
    this.initialEmail,
    this.initialPassword,
    this.initialOccupation,
    this.initialCountry,
    this.initialPropertyType,
  });

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  // Form Controllers
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;
  late final TextEditingController _companyNameController;
  late final TextEditingController _landlordEmailController;

  // GlobalKeys for scroll-to-error & testing
  final GlobalKey _nameKey = GlobalKey();
  final GlobalKey _phoneKey = GlobalKey();
  final GlobalKey _emailKey = GlobalKey();
  final GlobalKey _roleKey = GlobalKey();
  final GlobalKey _passwordKey = GlobalKey();
  final GlobalKey _propertyTypeKey = GlobalKey();
  final GlobalKey _companyNameKey = GlobalKey();
  final GlobalKey _permissionKey = GlobalKey();
  final GlobalKey _landlordEmailKey = GlobalKey();

  // State
  late String _selectedCountry;
  String _selectedOccupation = 'Home';
  String _selectedPropertyType = 'Own Property'; // 'Own Property' or 'Tenant'
  bool _obscurePassword = true;
  bool _isSubmitting = false;

  // Tenant conditional state
  bool _permissionConfirmed = false;
  bool _shareEstimate = false;

  // Validation Errors
  String? _nameError;
  String? _phoneError;
  String? _emailError;
  String? _occupationError;
  String? _passwordError;
  String? _companyNameError;
  String? _permissionError;
  String? _landlordEmailError;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialFullName ?? '');
    _phoneController = TextEditingController(text: widget.initialPhone ?? '');
    _emailController = TextEditingController(text: widget.initialEmail ?? '');
    _passwordController = TextEditingController(
      text: widget.initialPassword ?? '',
    );
    _companyNameController = TextEditingController();
    _landlordEmailController = TextEditingController();

    _selectedCountry = widget.initialCountry ?? 'GB';
    _selectedOccupation = widget.initialOccupation ?? 'Home';
    _selectedPropertyType = widget.initialPropertyType ?? 'Own Property';

    _nameController.addListener(() {
      if (_nameError != null && _nameController.text.trim().isNotEmpty) {
        setState(() => _nameError = null);
      }
    });

    _phoneController.addListener(() {
      if (_phoneError != null) {
        final countryInfo = PhoneNumberUtils.getCountryInfo(_selectedCountry);
        final err = PhoneNumberUtils.validatePhoneNumber(
          _phoneController.text,
          dialCode: countryInfo.dialCode,
          countryCode: countryInfo.countryCode,
          countryName: countryInfo.name,
          isRequired: true,
        );
        if (err == null) {
          setState(() => _phoneError = null);
        }
      }
    });

    _emailController.addListener(() {
      if (_emailError != null && _emailController.text.trim().isNotEmpty) {
        setState(() => _emailError = null);
      }
    });

    _passwordController.addListener(() {
      if (_passwordError != null &&
          _passwordController.text.trim().isNotEmpty) {
        setState(() => _passwordError = null);
      }
    });

    _companyNameController.addListener(() {
      if (_companyNameError != null &&
          _companyNameController.text.trim().isNotEmpty) {
        setState(() => _companyNameError = null);
      }
    });

    _landlordEmailController.addListener(() {
      if (_landlordEmailError != null &&
          _landlordEmailController.text.trim().isNotEmpty) {
        setState(() => _landlordEmailError = null);
      }
    });

    _loadSavedLandlordEmail();
  }

  Future<void> _loadSavedLandlordEmail() async {
    final saved = await SharedPreferencesHelper.getLandlordEmail();
    if (saved != null && saved.isNotEmpty && mounted) {
      _landlordEmailController.text = saved;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _companyNameController.dispose();
    _landlordEmailController.dispose();
    super.dispose();
  }

  void _onOccupationChanged(String? newOccupation) {
    if (newOccupation == null || newOccupation == _selectedOccupation) return;
    setState(() {
      _selectedOccupation = newOccupation;
      _occupationError = null;

      // Preserve compatible basic inputs (Name, Phone, Email, Password),
      // clear only incompatible conditional data
      if (newOccupation == 'Commercial') {
        _permissionConfirmed = false;
        _shareEstimate = false;
        _landlordEmailController.clear();
        _permissionError = null;
        _landlordEmailError = null;
      } else {
        _companyNameController.clear();
        _companyNameError = null;
      }
    });
  }

  void _onPropertyTypeChanged(String newType) {
    if (newType == _selectedPropertyType) return;
    setState(() {
      _selectedPropertyType = newType;
      if (newType == 'Own Property') {
        _permissionConfirmed = false;
        _shareEstimate = false;
        _landlordEmailController.clear();
        _permissionError = null;
        _landlordEmailError = null;
      }
    });
  }

  bool _validateForm() {
    setState(() {
      _nameError = null;
      _phoneError = null;
      _emailError = null;
      _passwordError = null;
      _occupationError = null;
      _companyNameError = null;
      _permissionError = null;
      _landlordEmailError = null;
    });

    bool isValid = true;
    GlobalKey? firstErrorKey;

    // 1. Full name validation
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _nameError = 'Please enter your full name';
      isValid = false;
      firstErrorKey ??= _nameKey;
    } else if (name.length < 2) {
      _nameError = 'Name must be at least 2 characters';
      isValid = false;
      firstErrorKey ??= _nameKey;
    }

    // 2. Phone validation
    final phone = _phoneController.text.trim();
    final countryInfo = PhoneNumberUtils.getCountryInfo(_selectedCountry);
    final phoneErr = PhoneNumberUtils.validatePhoneNumber(
      phone,
      dialCode: countryInfo.dialCode,
      countryCode: countryInfo.countryCode,
      countryName: countryInfo.name,
      isRequired: true,
    );
    if (phoneErr != null) {
      _phoneError = phoneErr;
      isValid = false;
      firstErrorKey ??= _phoneKey;
    }

    // 3. Email validation
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      _emailError = 'Please enter your email address';
      isValid = false;
      firstErrorKey ??= _emailKey;
    } else if (!email.contains('@') || !email.contains('.')) {
      _emailError = 'Please enter a valid email address';
      isValid = false;
      firstErrorKey ??= _emailKey;
    }

    // 4. Password validation
    final password = _passwordController.text;
    if (password.isEmpty) {
      _passwordError = 'Please create a password';
      isValid = false;
      firstErrorKey ??= _passwordKey;
    } else if (password.length < 6) {
      _passwordError = 'Password must be at least 6 characters';
      isValid = false;
      firstErrorKey ??= _passwordKey;
    }

    // 5. Occupation validation
    if (_selectedOccupation.isEmpty) {
      _occupationError = 'Please select your occupation';
      isValid = false;
      firstErrorKey ??= _roleKey;
    }

    // 6. Conditional field validations
    if (_selectedOccupation == 'Commercial') {
      if (_companyNameController.text.trim().isEmpty) {
        _companyNameError = 'Company Name is required';
        isValid = false;
        firstErrorKey ??= _companyNameKey;
      }
    } else if (_selectedOccupation == 'Home') {
      if (_selectedPropertyType == 'Tenant') {
        if (!_permissionConfirmed) {
          _permissionError =
              "Please confirm you have obtained the landlord's permission.";
          isValid = false;
          firstErrorKey ??= _permissionKey;
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                "Please confirm you have obtained landlord's permission to continue.",
              ),
              backgroundColor: Color(0xFFEF4444),
            ),
          );
        }

        if (_shareEstimate) {
          final lEmail = _landlordEmailController.text.trim().toLowerCase();
          if (lEmail.isEmpty) {
            _landlordEmailError =
                'Landlord email is required when sharing estimate';
            isValid = false;
            firstErrorKey ??= _landlordEmailKey;
          } else if (!lEmail.contains('@') || !lEmail.contains('.')) {
            _landlordEmailError = 'Please enter a valid email address';
            isValid = false;
            firstErrorKey ??= _landlordEmailKey;
          }
        }
      }
    }

    setState(() {});

    if (!isValid && firstErrorKey?.currentContext != null) {
      Scrollable.ensureVisible(
        firstErrorKey!.currentContext!,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
        alignment: 0.1,
      );
    }

    return isValid;
  }

  Future<void> _handleContinue() async {
    if (_isSubmitting) return; // Prevent duplicate submissions

    if (!_validateForm()) return;

    setState(() => _isSubmitting = true);

    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    final fullName = _nameController.text.trim();
    final email = _emailController.text.trim().toLowerCase();
    final password = _passwordController.text;
    final countryInfo = PhoneNumberUtils.getCountryInfo(_selectedCountry);
    final formattedPhone = PhoneNumberUtils.normalizeForApi(
      _phoneController.text.trim(),
      dialCode: countryInfo.dialCode,
    );

    final isHome = _selectedOccupation == 'Home';
    final roleValue = isHome ? 'Domestic' : 'Commercial';
    final propTypeValue = isHome
        ? (_selectedPropertyType == 'Tenant' ? 'Rental' : 'Own')
        : null;

    final landlordEmail =
        (isHome && _selectedPropertyType == 'Tenant' && _shareEstimate)
        ? _landlordEmailController.text.trim().toLowerCase()
        : null;

    if (landlordEmail != null) {
      await SharedPreferencesHelper.saveLandlordEmail(landlordEmail);
    }

    if (widget.onboardingId != null &&
        widget.onboardingId!.isNotEmpty &&
        isHome) {
      try {
        final onboardingService = OnboardingService();
        final ownershipRequest = _selectedPropertyType == 'Tenant'
            ? PropertyOwnershipRequest.rental(
                permissionConfirmed: true,
                shareDigitalEstimateWithLandlord: _shareEstimate,
              )
            : PropertyOwnershipRequest.own();
        await onboardingService.updatePropertyOwnership(
          widget.onboardingId!,
          ownershipRequest,
        );
      } catch (e) {
        debugPrint('Onboarding property update non-fatal: $e');
      }
    }

    final success = await authProvider.signup(
      name: fullName,
      phone: formattedPhone,
      email: email,
      password: password,
      role: roleValue,
      propertyType: propTypeValue,
      companyName: !isHome ? _companyNameController.text.trim() : null,
      onboardingId: widget.onboardingId,
      isProvider: false,
      landlordPermissionConfirmed: isHome && _selectedPropertyType == 'Tenant'
          ? _permissionConfirmed
          : null,
      shareDigitalEstimateWithLandlord:
          isHome && _selectedPropertyType == 'Tenant' ? _shareEstimate : null,
      landlordEmail: landlordEmail,
    );

    if (!mounted) return;

    setState(() => _isSubmitting = false);

    if (success) {
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) =>
              SignupSuccessScreen(
                registeredEmail: email,
                userName: fullName,
                isDomestic: isHome,
                hasToken:
                    authProvider.lastSignupResponse?.token != null &&
                    authProvider.lastSignupResponse!.token!.isNotEmpty,
              ),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: const Duration(milliseconds: 400),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(authProvider.errorMessage ?? 'Registration failed'),
          backgroundColor: const Color(0xFFEF4444),
        ),
      );
    }
  }

  Widget _buildFieldLabel(String label, {IconData? icon}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: const Color(0xFF334155)),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF334155),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOccupationDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFieldLabel('Occupation'),
        Container(
          key: _roleKey,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _occupationError != null
                  ? const Color(0xFFEF4444)
                  : const Color(0xFFE2E8F0),
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedOccupation,
              isExpanded: true,
              icon: const Icon(
                Icons.keyboard_arrow_down,
                color: Color(0xFF64748B),
              ),
              items: [
                DropdownMenuItem(
                  value: 'Home',
                  child: Row(
                    children: [
                      const Icon(
                        Icons.home_outlined,
                        color: Color(0xFF0F766E),
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Home',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF1E293B),
                        ),
                      ),
                    ],
                  ),
                ),
                DropdownMenuItem(
                  value: 'Commercial',
                  child: Row(
                    children: [
                      const Icon(
                        Icons.business_outlined,
                        color: Color(0xFF0F766E),
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Commercial',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF1E293B),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              onChanged: _onOccupationChanged,
            ),
          ),
        ),
        if (_occupationError != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Text(
              _occupationError!,
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: const Color(0xFFEF4444),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPropertyTypeSection() {
    return Column(
      key: _propertyTypeKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        _buildFieldLabel('Property Type', icon: Icons.home_outlined),
        Row(
          children: [
            _buildPropertyTypePill(
              key: const Key('requester_signup_own_property_button'),
              title: 'Own Property',
              icon: Icons.home_outlined,
              isSelected: _selectedPropertyType == 'Own Property',
              onTap: () => _onPropertyTypeChanged('Own Property'),
            ),
            const SizedBox(width: 12),
            _buildPropertyTypePill(
              key: const Key('requester_signup_tenant_button'),
              title: 'Tenant',
              icon: Icons.apartment,
              isSelected: _selectedPropertyType == 'Tenant',
              onTap: () => _onPropertyTypeChanged('Tenant'),
            ),
          ],
        ),

        // Dynamic expansion in-place when Tenant is selected
        if (_selectedPropertyType == 'Tenant') ...[
          _buildTenantSection().animate().fadeIn(duration: 250.ms),
        ],
      ],
    );
  }

  Widget _buildPropertyTypePill({
    Key? key,
    required String title,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        key: key,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 48,
          decoration: BoxDecoration(
            color: isSelected
                ? const Color(0xFFF0FDF4)
                : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFF0F766E)
                  : const Color(0xFFE2E8F0),
              width: isSelected ? 1.8 : 1.0,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: isSelected
                    ? const Color(0xFF0F766E)
                    : const Color(0xFF64748B),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: isSelected
                        ? const Color(0xFF0F766E)
                        : const Color(0xFF334155),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTenantSection() {
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FDFB),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD1FAE5), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: Rented Property + Selected badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(
                      Icons.apartment,
                      color: Color(0xFF0F766E),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Rented Property',
                        style: GoogleFonts.poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF1E293B),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFD1FAE5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Selected ✓',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF065F46),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          Text(
            'I am a tenant or leaseholder renting this residential or commercial space.',
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: const Color(0xFF64748B),
              height: 1.4,
            ),
          ),

          const SizedBox(height: 12),

          // Badges: Tenant Safe & Landlord Verification
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildFeatureBadge('Tenant Safe'),
              _buildFeatureBadge('Landlord Verification'),
            ],
          ),

          const SizedBox(height: 14),

          // Landlord Permission Warning Card
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7ED),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFFEDD5), width: 1.0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: Color(0xFFF97316),
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Landlord / Owner Permission Required',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF9A3412),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Fixora requires property owner or landlord consent before technicians can initiate structural, electrical, or plumbing alterations.',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: const Color(0xFF9A3412),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Confirmation Checkbox
          InkWell(
            onTap: () {
              setState(() {
                _permissionConfirmed = !_permissionConfirmed;
                if (_permissionConfirmed) _permissionError = null;
              });
            },
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    key: _permissionKey,
                    width: 24,
                    height: 24,
                    child: Checkbox(
                      key: const Key('requester_signup_permission_checkbox'),
                      value: _permissionConfirmed,
                      activeColor: const Color(0xFF0F766E),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                      onChanged: (val) {
                        setState(() {
                          _permissionConfirmed = val ?? false;
                          if (_permissionConfirmed) _permissionError = null;
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      "I confirm I have obtained the property owner's / landlord's permission.",
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF1E293B),
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_permissionError != null)
            Padding(
              padding: const EdgeInsets.only(top: 4, left: 32),
              child: Text(
                _permissionError!,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: const Color(0xFFEF4444),
                ),
              ),
            ),

          const SizedBox(height: 12),

          // Share digital estimate toggle
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(
                      Icons.share_outlined,
                      color: Color(0xFF0F766E),
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Share digital estimate with landlord',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF1E293B),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Switch(
                key: const Key('requester_signup_share_estimate_switch'),
                value: _shareEstimate,
                activeColor: const Color(0xFF0F766E),
                onChanged: (val) {
                  setState(() {
                    _shareEstimate = val;
                    if (!val) {
                      _landlordEmailError = null;
                    }
                  });
                },
              ),
            ],
          ),

          // Landlord Email Input (when toggle ON)
          if (_shareEstimate) ...[
            const SizedBox(height: 10),
            TextField(
              key: _landlordEmailKey,
              controller: _landlordEmailController,
              keyboardType: TextInputType.emailAddress,
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: const Color(0xFF1E293B),
              ),
              decoration: InputDecoration(
                hintText: 'property.manager@example.com',
                hintStyle: GoogleFonts.poppins(
                  fontSize: 13,
                  color: const Color(0xFF94A3B8),
                ),
                prefixIcon: const Icon(
                  Icons.mail_outline,
                  color: Color(0xFF94A3B8),
                  size: 18,
                ),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: _landlordEmailError != null
                        ? const Color(0xFFEF4444)
                        : const Color(0xFFE2E8F0),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: Color(0xFF0F766E),
                    width: 1.5,
                  ),
                ),
                errorText: _landlordEmailError,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'A view-only quote copy will be shared automatically upon estimate finalization.',
              style: GoogleFonts.poppins(
                fontSize: 11,
                color: const Color(0xFF94A3B8),
                height: 1.3,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFeatureBadge(String title) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFD1FAE5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.verified_user_outlined,
            color: Color(0xFF065F46),
            size: 13,
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF065F46),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCommercialSection() {
    return Column(
      key: _companyNameKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        _buildFieldLabel('Company Name'),
        TextField(
          controller: _companyNameController,
          style: GoogleFonts.poppins(
            fontSize: 14,
            color: const Color(0xFF1E293B),
          ),
          decoration: InputDecoration(
            hintText: 'Enter your company name',
            hintStyle: GoogleFonts.poppins(
              fontSize: 14,
              color: const Color(0xFF94A3B8),
            ),
            prefixIcon: const Icon(
              Icons.business_outlined,
              color: Color(0xFF94A3B8),
              size: 20,
            ),
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: _companyNameError != null
                    ? const Color(0xFFEF4444)
                    : const Color(0xFFE2E8F0),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: Color(0xFF0F766E),
                width: 1.5,
              ),
            ),
            errorText: _companyNameError,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isHome = _selectedOccupation == 'Home';

    return GestureDetector(
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      behavior: HitTestBehavior.translucent,
      child: Scaffold(
        backgroundColor: const Color(0xFFF6FAF8),
        body: RequesterAuthBackground(
          child: SafeArea(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Padding(
                padding: ResponsiveHelper.responsiveHorizontalPadding(
                  context,
                  mobile: 20.0,
                  tablet: 32.0,
                ),
                child: ResponsiveHelper.constrainedCentered(
                  maxWidth: ResponsiveHelper.kMaxFormWidth,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 12),

                      // Top Row with Circular Back Button
                      Row(
                        children: [
                          InkWell(
                            onTap: () => Navigator.pop(context),
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xFFE2E8F0),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.04),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.chevron_left,
                                color: Color(0xFF1E293B),
                                size: 22,
                              ),
                            ),
                          ),
                        ],
                      ).animate().fadeIn(duration: 350.ms),

                      const SizedBox(height: 18),

                      // Heading & Subtitle
                      Text(
                        'Create your account',
                        style: GoogleFonts.poppins(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF1E293B),
                          letterSpacing: -0.5,
                        ),
                      ).animate().fadeIn(duration: 400.ms),
                      const SizedBox(height: 6),
                      Text(
                        'It only takes a minute to get started.',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: const Color(0xFF64748B),
                        ),
                      ).animate().fadeIn(duration: 450.ms),

                      const SizedBox(height: 20),

                      // White Form Container
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 24,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: const Color(0xFFE2E8F0),
                            width: 1.0,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(
                                0xFF0F766E,
                              ).withValues(alpha: 0.04),
                              blurRadius: 18,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 1. Full Name
                            _buildFieldLabel('Full name'),
                            TextField(
                              key: _nameKey,
                              controller: _nameController,
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                color: const Color(0xFF1E293B),
                              ),
                              decoration: InputDecoration(
                                hintText: 'Enter your full name',
                                hintStyle: GoogleFonts.poppins(
                                  fontSize: 14,
                                  color: const Color(0xFF94A3B8),
                                ),
                                prefixIcon: const Icon(
                                  Icons.person_outline,
                                  color: Color(0xFF94A3B8),
                                  size: 20,
                                ),
                                filled: true,
                                fillColor: const Color(0xFFF8FAFC),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: const BorderSide(
                                    color: Color(0xFFE2E8F0),
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide(
                                    color: _nameError != null
                                        ? const Color(0xFFEF4444)
                                        : const Color(0xFFE2E8F0),
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: const BorderSide(
                                    color: Color(0xFF0F766E),
                                    width: 1.5,
                                  ),
                                ),
                                errorText: _nameError,
                              ),
                            ),

                            const SizedBox(height: 16),

                            // 2. Mobile Number
                            _buildFieldLabel('Mobile number'),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  height: 50,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF8FAFC),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: _phoneError != null
                                          ? const Color(0xFFEF4444)
                                          : const Color(0xFFE2E8F0),
                                    ),
                                  ),
                                  child: CountryCodePicker(
                                    onChanged: (country) {
                                      setState(() {
                                        _selectedCountry = country.code ?? 'GB';
                                      });
                                    },
                                    initialSelection: _selectedCountry,
                                    favorite: const ['+44', 'GB'],
                                    showCountryOnly: false,
                                    showOnlyCountryWhenClosed: false,
                                    alignLeft: false,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                    ),
                                    textStyle: GoogleFonts.poppins(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF1E293B),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextField(
                                    key: _phoneKey,
                                    controller: _phoneController,
                                    keyboardType: TextInputType.phone,
                                    style: GoogleFonts.poppins(
                                      fontSize: 14,
                                      color: const Color(0xFF1E293B),
                                    ),
                                    decoration: InputDecoration(
                                      hintText: 'Enter mobile number',
                                      hintStyle: GoogleFonts.poppins(
                                        fontSize: 14,
                                        color: const Color(0xFF94A3B8),
                                      ),
                                      prefixIcon: const Icon(
                                        Icons.phone_iphone_outlined,
                                        color: Color(0xFF94A3B8),
                                        size: 20,
                                      ),
                                      filled: true,
                                      fillColor: const Color(0xFFF8FAFC),
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 14,
                                          ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(14),
                                        borderSide: const BorderSide(
                                          color: Color(0xFFE2E8F0),
                                        ),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(14),
                                        borderSide: BorderSide(
                                          color: _phoneError != null
                                              ? const Color(0xFFEF4444)
                                              : const Color(0xFFE2E8F0),
                                        ),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(14),
                                        borderSide: const BorderSide(
                                          color: Color(0xFF0F766E),
                                          width: 1.5,
                                        ),
                                      ),
                                      errorText: _phoneError,
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 16),

                            // 3. Email
                            _buildFieldLabel('Email'),
                            TextField(
                              key: _emailKey,
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                color: const Color(0xFF1E293B),
                              ),
                              decoration: InputDecoration(
                                hintText: 'you@example.com',
                                hintStyle: GoogleFonts.poppins(
                                  fontSize: 14,
                                  color: const Color(0xFF94A3B8),
                                ),
                                prefixIcon: const Icon(
                                  Icons.mail_outline,
                                  color: Color(0xFF94A3B8),
                                  size: 20,
                                ),
                                filled: true,
                                fillColor: const Color(0xFFF8FAFC),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: const BorderSide(
                                    color: Color(0xFFE2E8F0),
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide(
                                    color: _emailError != null
                                        ? const Color(0xFFEF4444)
                                        : const Color(0xFFE2E8F0),
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: const BorderSide(
                                    color: Color(0xFF0F766E),
                                    width: 1.5,
                                  ),
                                ),
                                errorText: _emailError,
                              ),
                            ),

                            const SizedBox(height: 16),

                            // 4. Password
                            _buildFieldLabel('Password'),
                            TextField(
                              key: _passwordKey,
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                color: const Color(0xFF1E293B),
                              ),
                              decoration: InputDecoration(
                                hintText: 'Create a password',
                                hintStyle: GoogleFonts.poppins(
                                  fontSize: 14,
                                  color: const Color(0xFF94A3B8),
                                ),
                                prefixIcon: const Icon(
                                  Icons.lock_outline,
                                  color: Color(0xFF94A3B8),
                                  size: 20,
                                ),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    color: const Color(0xFF94A3B8),
                                    size: 20,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      _obscurePassword = !_obscurePassword;
                                    });
                                  },
                                ),
                                filled: true,
                                fillColor: const Color(0xFFF8FAFC),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: const BorderSide(
                                    color: Color(0xFFE2E8F0),
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide(
                                    color: _passwordError != null
                                        ? const Color(0xFFEF4444)
                                        : const Color(0xFFE2E8F0),
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: const BorderSide(
                                    color: Color(0xFF0F766E),
                                    width: 1.5,
                                  ),
                                ),
                                errorText: _passwordError,
                              ),
                            ),

                            const SizedBox(height: 16),

                            // 5. Occupation Dropdown
                            _buildOccupationDropdown(),

                            // 6. Property Type (when Home) or Commercial fields
                            if (isHome) ...[
                              _buildPropertyTypeSection(),
                            ] else ...[
                              _buildCommercialSection(),
                            ],

                            const SizedBox(height: 24),

                            // 8. Continue Button
                            SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: ElevatedButton(
                                key: const Key(
                                  'requester_signup_submit_button',
                                ),
                                onPressed: _isSubmitting
                                    ? null
                                    : _handleContinue,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  disabledBackgroundColor: AppColors.primary
                                      .withValues(alpha: 0.6),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(26),
                                  ),
                                ),
                                child: _isSubmitting
                                    ? const SizedBox(
                                        height: 22,
                                        width: 22,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            'Continue',
                                            style: GoogleFonts.poppins(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.white,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          const Icon(
                                            Icons.arrow_forward,
                                            color: Colors.white,
                                            size: 18,
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.05),

                      const SizedBox(height: 24),

                      // Bottom text: Already have an account? Log in
                      Center(
                        child: GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Already have an account? ',
                                style: GoogleFonts.poppins(
                                  color: const Color(0xFF64748B),
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                'Log in',
                                style: GoogleFonts.poppins(
                                  color: const Color(0xFF0F766E),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ).animate().fadeIn(duration: 400.ms, delay: 200.ms),

                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
