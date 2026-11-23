import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../../../providers/profile_provider.dart';
import '../../../../../shared/widgets/profile_avatar_with_indicator.dart';
import '../../../../../shared/utils/shared_preferences_helper.dart';

class EditDomesticProfileScreen extends StatefulWidget {
  const EditDomesticProfileScreen({super.key});

  @override
  State<EditDomesticProfileScreen> createState() =>
      _EditDomesticProfileScreenState();
}

class _EditDomesticProfileScreenState extends State<EditDomesticProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  String _countryCode = '+44';

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final profile = context.read<ProfileProvider>().profile;

    String initialPhone = profile?.phoneNumber ?? '';
    if (initialPhone.startsWith('+')) {
      final parts = initialPhone.split(' ');
      if (parts.length > 1) {
        _countryCode = parts.first;
        initialPhone = parts.sublist(1).join(' ');
      }
    }

    _nameController = TextEditingController(text: profile?.fullName ?? '');
    _emailController = TextEditingController(text: profile?.email ?? '');
    _phoneController = TextEditingController(text: initialPhone);
    _loadStoredUserData();
  }

  Future<void> _loadStoredUserData() async {
    final isDom = await SharedPreferencesHelper.isDomesticUser();
    if (!isDom) return;
    final storedName = await SharedPreferencesHelper.getUserName();
    final storedEmail = await SharedPreferencesHelper.getUserEmail();
    if (mounted) {
      if (storedName != null &&
          storedName.isNotEmpty &&
          _nameController.text.isEmpty) {
        _nameController.text = storedName;
      }
      if (storedEmail != null &&
          storedEmail.isNotEmpty &&
          _emailController.text.isEmpty) {
        _emailController.text = storedEmail;
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _handlePhotoUpload() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked == null) return;

    final ext = picked.name.split('.').last.toLowerCase();
    const validExtensions = ['jpg', 'jpeg', 'png', 'webp', 'gif'];
    if (!validExtensions.contains(ext)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Unsupported format. Please select a JPG, PNG, WEBP, or GIF image.',
            ),
            backgroundColor: Color(0xFFEF4444),
          ),
        );
      }
      return;
    }

    if (!mounted) return;
    final provider = context.read<ProfileProvider>();
    final success = await provider.uploadDomesticProfilePhoto(picked);

    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile photo updated successfully!'),
            backgroundColor: Color(0xFF0D7C66),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(provider.errorMessage ?? 'Photo upload failed.'),
            backgroundColor: const Color(0xFFEF4444),
          ),
        );
      }
    }
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    final provider = context.read<ProfileProvider>();

    String phoneText = _phoneController.text.trim();
    String cCode = _countryCode;
    String mNumber = phoneText;

    if (phoneText.startsWith('+')) {
      final spaceIdx = phoneText.indexOf(' ');
      if (spaceIdx != -1) {
        cCode = phoneText.substring(0, spaceIdx);
        mNumber = phoneText.substring(spaceIdx + 1).trim();
      } else if (phoneText.length > 3) {
        cCode = phoneText.substring(0, 3);
        mNumber = phoneText.substring(3).trim();
      }
    }

    final success = await provider.updateDomesticProfile(
      fullName: _nameController.text.trim(),
      email: _emailController.text.trim(),
      countryCode: cCode,
      mobileNumber: mNumber,
    );
    setState(() => _isSaving = false);

    if (!mounted) return;
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile updated successfully'),
          backgroundColor: Color(0xFF0D7C66),
        ),
      );
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage ?? 'Failed to update profile'),
          backgroundColor: const Color(0xFFEF4444),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    const tealColor = Color(0xFF0D7C66);
    final provider = context.watch<ProfileProvider>();
    final profile = provider.profile;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: Color(0xFF1E293B),
            size: 20,
          ),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: Text(
          'Personal Information',
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF1E293B),
          ),
        ),
        centerTitle: false,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: const Color(0xFFE2E8F0), height: 1),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Profile Photo with Camera badge & upload progress
              Stack(
                alignment: Alignment.center,
                children: [
                  ProfileAvatarWithIndicator(
                    imageUrl: profile?.companyLogo,
                    fallbackText: _nameController.text.isNotEmpty
                        ? _nameController.text
                        : 'Home User',
                    radius: 46,
                    indicatorSize: 15,
                    showCameraBadge: true,
                    onCameraTap: provider.isUploadingLogo
                        ? null
                        : _handlePhotoUpload,
                  ),
                  if (provider.isUploadingLogo)
                    Container(
                      width: 92,
                      height: 92,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.45),
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                provider.isUploadingLogo
                    ? 'UPLOADING PHOTO...'
                    : 'PROFILE PHOTO',
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  color: provider.isUploadingLogo
                      ? tealColor
                      : const Color(0xFF94A3B8),
                ),
              ),
              const SizedBox(height: 32),

              // FULL NAME
              _buildFieldLabel('FULL NAME'),
              const SizedBox(height: 6),
              _buildTextFormField(
                controller: _nameController,
                prefixIcon: Icons.person_outline,
                hintText: 'Enter your full name',
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter your full name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // EMAIL ADDRESS
              _buildFieldLabel('EMAIL ADDRESS'),
              const SizedBox(height: 6),
              _buildTextFormField(
                controller: _emailController,
                prefixIcon: Icons.mail_outline,
                hintText: 'name@example.com',
                keyboardType: TextInputType.emailAddress,
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter your email address';
                  }
                  final emailRegex = RegExp(r'^[^@]+@[^@]+\.[^@]+$');
                  if (!emailRegex.hasMatch(val.trim())) {
                    return 'Please enter a valid email address';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // MOBILE NUMBER
              _buildFieldLabel('MOBILE NUMBER'),
              const SizedBox(height: 6),
              _buildTextFormField(
                controller: _phoneController,
                prefixIcon: Icons.phone_outlined,
                hintText: '7700 900123',
                keyboardType: TextInputType.phone,
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter your mobile number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 36),

              // Save Changes Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _handleSave,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: tealColor,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          'Save Changes',
                          style: GoogleFonts.poppins(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 12),

              // Secondary Button (Cancel)
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton(
                  onPressed: () => Navigator.maybePop(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: tealColor,
                    side: const BorderSide(color: tealColor, width: 1.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                  ),
                  child: Text(
                    'Cancel',
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: tealColor,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFieldLabel(String label) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        label,
        style: GoogleFonts.poppins(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: const Color(0xFF64748B),
        ),
      ),
    );
  }

  Widget _buildTextFormField({
    required TextEditingController controller,
    required IconData prefixIcon,
    required String hintText,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      style: GoogleFonts.poppins(
        fontSize: 14,
        color: const Color(0xFF1E293B),
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: GoogleFonts.poppins(
          fontSize: 14,
          color: const Color(0xFF94A3B8),
        ),
        prefixIcon: Icon(prefixIcon, color: const Color(0xFF0D7C66), size: 20),
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF0D7C66), width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFEF4444)),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1.6),
        ),
      ),
    );
  }
}
