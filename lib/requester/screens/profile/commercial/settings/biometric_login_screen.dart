import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:local_auth/local_auth.dart';
import '../../../../../shared/utils/shared_preferences_helper.dart';
import '../../../../widgets/home/requester_bottom_nav_widget.dart';

class BiometricLoginScreen extends StatefulWidget {
  const BiometricLoginScreen({super.key});

  @override
  State<BiometricLoginScreen> createState() => _BiometricLoginScreenState();
}

class _BiometricLoginScreenState extends State<BiometricLoginScreen> {
  final LocalAuthentication _localAuth = LocalAuthentication();

  bool _biometricEnabled = false;
  bool _fingerprintEnabled = true;
  bool _faceAuthEnabled = false;
  bool _isDeviceSupported = true;
  bool _canCheckBiometrics = true;
  bool _hasFingerprintHardware = true;
  bool _hasFaceHardware = true;
  bool _isAuthenticating = false;

  @override
  void initState() {
    super.initState();
    _checkDeviceBiometrics();
    _loadSavedPreferences();
  }

  Future<void> _checkDeviceBiometrics() async {
    try {
      final isSupported = await _localAuth.isDeviceSupported();
      final canCheck = await _localAuth.canCheckBiometrics;
      final available = await _localAuth.getAvailableBiometrics();

      if (mounted) {
        setState(() {
          _isDeviceSupported = isSupported;
          _canCheckBiometrics = canCheck;
          // In real hardware check whether face or fingerprint is available
          if (available.isNotEmpty) {
            _hasFingerprintHardware =
                available.contains(BiometricType.fingerprint) ||
                available.contains(BiometricType.strong) ||
                available.contains(BiometricType.weak);
            _hasFaceHardware = available.contains(BiometricType.face);
          } else {
            // Simulator or mock environment fallback
            _hasFingerprintHardware = isSupported || canCheck;
            _hasFaceHardware = isSupported || canCheck;
          }
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isDeviceSupported = false;
          _canCheckBiometrics = false;
        });
      }
    }
  }

  Future<void> _loadSavedPreferences() async {
    final bioEnabled = await SharedPreferencesHelper.isBiometricEnabled();
    final fpEnabled = await SharedPreferencesHelper.isFingerprintEnabled();
    final faceEnabled = await SharedPreferencesHelper.isFaceAuthEnabled();

    if (mounted) {
      setState(() {
        _biometricEnabled = bioEnabled;
        _fingerprintEnabled = fpEnabled;
        _faceAuthEnabled = faceEnabled;
      });
    }
  }

  Future<bool> _authenticateUser(String reason) async {
    setState(() => _isAuthenticating = true);
    try {
      final authenticated = await _localAuth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );
      if (mounted) {
        setState(() => _isAuthenticating = false);
      }
      return authenticated;
    } catch (_) {
      if (mounted) {
        setState(() => _isAuthenticating = false);
      }
      return false;
    }
  }

  Future<void> _handleMasterToggle(bool value) async {
    if (!value) {
      setState(() {
        _biometricEnabled = false;
      });
      return;
    }

    if (!_isDeviceSupported && !_canCheckBiometrics) {
      _showErrorSnackBar('biometric_not_supported'.tr());
      return;
    }

    final success = await _authenticateUser(
      'Please authenticate to enable Biometric Login for Fixora',
    );
    if (!mounted) return;

    if (success) {
      setState(() {
        _biometricEnabled = true;
      });
    } else {
      _showErrorSnackBar('biometric_failed_or_cancelled'.tr());
    }
  }

  Future<void> _handleFingerprintToggle(bool value) async {
    if (!value) {
      setState(() => _fingerprintEnabled = false);
      return;
    }

    if (!_isDeviceSupported && !_canCheckBiometrics) {
      _showErrorSnackBar('biometric_not_supported'.tr());
      return;
    }

    final success = await _authenticateUser(
      'Please scan your fingerprint to verify',
    );
    if (!mounted) return;

    if (success) {
      setState(() {
        _fingerprintEnabled = true;
        _biometricEnabled = true;
      });
    } else {
      _showErrorSnackBar('biometric_failed_or_cancelled'.tr());
    }
  }

  Future<void> _handleFaceToggle(bool value) async {
    if (!value) {
      setState(() => _faceAuthEnabled = false);
      return;
    }

    if (!_isDeviceSupported && !_canCheckBiometrics) {
      _showErrorSnackBar('biometric_not_supported'.tr());
      return;
    }

    final success = await _authenticateUser(
      'Please verify your face to enable Face Authentication',
    );
    if (!mounted) return;

    if (success) {
      setState(() {
        _faceAuthEnabled = true;
        _biometricEnabled = true;
      });
    } else {
      _showErrorSnackBar('biometric_failed_or_cancelled'.tr());
    }
  }

  Future<void> _savePreferences() async {
    await SharedPreferencesHelper.setBiometricEnabled(_biometricEnabled);
    await SharedPreferencesHelper.setFingerprintEnabled(_fingerprintEnabled);
    await SharedPreferencesHelper.setFaceAuthEnabled(_faceAuthEnabled);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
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
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.poppins(fontSize: 13)),
        backgroundColor: const Color(0xFFEF4444),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Column(
        children: [
          // 1. Curved Teal Header
          ClipPath(
            clipper: _BiometricArchClipper(),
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
                      'biometric_login'.tr(),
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

          // 2. Illustration & Form
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                children: [
                  // Central Illustration / Icon (matching reference)
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2F1F0),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.fingerprint,
                        color: Color(0xFF0F766E),
                        size: 42,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Heading & Description
                  Text(
                    'enable_faster_access'.tr(),
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      'biometric_desc'.tr(),
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: const Color(0xFF64748B),
                        height: 1.5,
                      ),
                    ),
                  ),

                  const SizedBox(height: 28),

                  // Switches Card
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
                        // Master Toggle: Enable Biometric Login
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  'enable_biometric_login'.tr(),
                                  style: GoogleFonts.poppins(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF1E293B),
                                  ),
                                ),
                              ),
                              Switch(
                                value: _biometricEnabled,
                                onChanged: _isAuthenticating
                                    ? null
                                    : _handleMasterToggle,
                                activeTrackColor: const Color(0xFF0F766E),
                                activeThumbColor: Colors.white,
                              ),
                            ],
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16),
                          child: Divider(color: Color(0xFFF1F5F9), height: 1),
                        ),

                        // Fingerprint Authentication
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFCCFBF1), // Mint
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.fingerprint,
                                  color: Color(0xFF0F766E),
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Text(
                                  'fingerprint_authentication'.tr(),
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF1E293B),
                                  ),
                                ),
                              ),
                              Switch(
                                value: _biometricEnabled && _fingerprintEnabled,
                                onChanged:
                                    !_biometricEnabled ||
                                        _isAuthenticating ||
                                        !_hasFingerprintHardware
                                    ? null
                                    : _handleFingerprintToggle,
                                activeTrackColor: const Color(0xFF0F766E),
                                activeThumbColor: Colors.white,
                              ),
                            ],
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16),
                          child: Divider(color: Color(0xFFF1F5F9), height: 1),
                        ),

                        // Face Authentication
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFDBEAFE), // Pastel Blue
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.face_retouching_natural,
                                  color: Color(0xFF3B82F6),
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Text(
                                  'face_authentication'.tr(),
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF1E293B),
                                  ),
                                ),
                              ),
                              Switch(
                                value: _biometricEnabled && _faceAuthEnabled,
                                onChanged:
                                    !_biometricEnabled ||
                                        _isAuthenticating ||
                                        !_hasFaceHardware
                                    ? null
                                    : _handleFaceToggle,
                                activeTrackColor: const Color(0xFF0F766E),
                                activeThumbColor: Colors.white,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  // Save Preferences Button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _savePreferences,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F766E),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        'save_preferences'.tr(),
                        style: GoogleFonts.poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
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
}

class _BiometricArchClipper extends CustomClipper<Path> {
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
