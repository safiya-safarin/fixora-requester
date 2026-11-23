import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../providers/profile_provider.dart';
import '../../../../providers/category_provider.dart';
import '../../../../../shared/widgets/profile_avatar_with_indicator.dart';
import '../../../../../shared/utils/image_url_helper.dart';
import '../../../../../shared/utils/phone_number_utils.dart';

class EditCompanyProfileScreen extends StatefulWidget {
  const EditCompanyProfileScreen({super.key});

  @override
  State<EditCompanyProfileScreen> createState() =>
      _EditCompanyProfileScreenState();
}

class _EditCompanyProfileScreenState extends State<EditCompanyProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _companyNameController;
  late final TextEditingController _regNumberController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _websiteController;
  late final TextEditingController _addressController;
  late final TextEditingController _cityController;
  late final TextEditingController _pincodeController;
  late final TextEditingController _countryController;
  late final TextEditingController _contactPersonController;
  late final TextEditingController _designationController;

  String? _selectedCompanyType;
  String? _selectedIndustryCategory;

  XFile? _newPickedLogo;
  bool _isSaving = false;

  final List<String> _companyTypeOptions = [
    'Limited Liability',
    'Limited Company',
    'Sole Proprietorship',
    'Partnership',
    'Corporation',
    'Commercial Requester',
  ];

  final List<String> _industryCategoryOptions = [
    'Facility Management',
    'Construction & Facilities',
    'Commercial Property',
    'Cleaning & Janitorial',
    'Building Maintenance',
    'Electrical & Lighting',
    'Plumbing & Drainage',
    'HVAC & Air Conditioning',
    'Security & Fire Safety',
    'Corporate Services',
  ];

  @override
  void initState() {
    super.initState();
    final profile = context.read<ProfileProvider>().profile;

    _companyNameController = TextEditingController(
      text: (profile?.companyName ?? '').trim().isNotEmpty
          ? profile!.companyName!
          : 'ABC Facilities Ltd.',
    );
    _regNumberController = TextEditingController(
      text: (profile?.registrationNumber ?? '').trim().isNotEmpty
          ? profile!.registrationNumber!
          : 'REG-987654321',
    );
    _emailController = TextEditingController(
      text: (profile?.email ?? '').trim().isNotEmpty
          ? profile!.email!
          : 'info@abcfacilities.com',
    );
    _phoneController = TextEditingController(
      text: (profile?.phoneNumber ?? '').trim().isNotEmpty
          ? profile!.phoneNumber!
          : '+1 800 555 0199',
    );
    _websiteController = TextEditingController(
      text: (profile?.website ?? '').trim().isNotEmpty
          ? profile!.website!
          : 'www.abcfacilities.com',
    );
    _addressController = TextEditingController(
      text: (profile?.address ?? '').trim().isNotEmpty
          ? profile!.address!
          : 'Business Park 4, Canary Wharf',
    );
    _cityController = TextEditingController(
      text: (profile?.city ?? '').trim().isNotEmpty ? profile!.city! : 'London',
    );
    _pincodeController = TextEditingController(
      text: (profile?.pincode ?? '').trim().isNotEmpty
          ? profile!.pincode!
          : 'EC1A 1BB',
    );
    _countryController = TextEditingController(
      text: (profile?.country ?? '').trim().isNotEmpty
          ? profile!.country!
          : 'United Kingdom',
    );
    _contactPersonController = TextEditingController(
      text: (profile?.fullName ?? '').trim().isNotEmpty
          ? profile!.fullName!
          : 'Jonathan Sterling',
    );
    _designationController = TextEditingController(
      text: (profile?.designation ?? '').trim().isNotEmpty
          ? profile!.designation!
          : 'Facility Director',
    );

    // Initial dropdown values
    _selectedCompanyType =
        (profile?.companyType != null &&
            _companyTypeOptions.contains(profile!.companyType))
        ? profile.companyType
        : 'Limited Liability';

    final existingIndustry = profile?.industry ?? profile?.businessCategory;
    _selectedIndustryCategory =
        (existingIndustry != null &&
            _industryCategoryOptions.contains(existingIndustry))
        ? existingIndustry
        : 'Facility Management';

    // Fetch categories if available
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CategoryProvider>().fetchCategories();
    });
  }

  @override
  void dispose() {
    _companyNameController.dispose();
    _regNumberController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _websiteController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _pincodeController.dispose();
    _countryController.dispose();
    _contactPersonController.dispose();
    _designationController.dispose();
    super.dispose();
  }

  Future<void> _pickLogo() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    if (image == null) return;

    final String extension = image.name.split('.').last.toLowerCase();
    const allowedExtensions = ['jpg', 'jpeg', 'png', 'webp', 'gif'];
    if (!allowedExtensions.contains(extension)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Please select a JPG, JPEG, PNG, or WEBP image file.',
            ),
          ),
        );
      }
      return;
    }

    final int fileSize = await image.length();
    if (fileSize > 5 * 1024 * 1024) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Image size must be less than 5 MB.')),
        );
      }
      return;
    }

    setState(() {
      _newPickedLogo = image;
    });

    // Upload logo immediately using profile API
    if (mounted) {
      final provider = context.read<ProfileProvider>();
      final success = await provider.uploadCompanyLogo(image);
      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Company logo updated successfully.',
                style: GoogleFonts.poppins(),
              ),
              backgroundColor: const Color(0xFF0F766E),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                provider.errorMessage ?? 'Failed to upload logo.',
                style: GoogleFonts.poppins(),
              ),
              backgroundColor: const Color(0xFFEF4444),
            ),
          );
        }
      }
    }
  }

  void _confirmRemoveLogo() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Remove Company Logo',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            color: const Color(0xFF1E293B),
          ),
        ),
        content: Text(
          'Are you sure you want to remove the current company logo?',
          style: GoogleFonts.poppins(color: const Color(0xFF475569)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w500,
                color: const Color(0xFF64748B),
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              setState(() {
                _newPickedLogo = null;
              });
              final provider = context.read<ProfileProvider>();
              await provider.removeCompanyLogo();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Company logo removed',
                      style: GoogleFonts.poppins(),
                    ),
                    backgroundColor: const Color(0xFF0F766E),
                  ),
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
              'Remove',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Please complete all required fields.',
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: const Color(0xFFEF4444),
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final provider = context.read<ProfileProvider>();

    // 1. If a new logo was picked but not yet uploaded, upload it
    if (_newPickedLogo != null) {
      await provider.uploadCompanyLogo(_newPickedLogo!);
    }

    // 2. Normalize phone number
    final countryInfo = PhoneNumberUtils.getCountryInfo(
      _countryController.text,
    );
    final normalizedPhone = PhoneNumberUtils.normalizeForApi(
      _phoneController.text,
      dialCode: countryInfo.dialCode,
    );

    // 3. Update company profile via PUT /api/profile
    final success = await provider.updateProfile(
      companyName: _companyNameController.text.trim(),
      fullName: _contactPersonController.text.trim(),
      designation: _designationController.text.trim(),
      phoneNumber: normalizedPhone,
      address: _addressController.text.trim(),
      city: _cityController.text.trim(),
      country: _countryController.text.trim(),
      pincode: _pincodeController.text.trim(),
      businessCategory: _selectedIndustryCategory,
      registrationNumber: _regNumberController.text.trim(),
      industry: _selectedIndustryCategory,
      website: _websiteController.text.trim(),
      companyType: _selectedCompanyType,
    );

    if (!mounted) return;

    setState(() {
      _isSaving = false;
    });

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Company profile updated successfully.',
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: const Color(0xFF0F766E),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            provider.errorMessage ??
                'Failed to update profile. Please try again.',
            style: GoogleFonts.poppins(),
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
    final profile = context.watch<ProfileProvider>().profile;
    final isUploadingLogo = context.watch<ProfileProvider>().isUploadingLogo;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // 1. Inverted Curved Teal Header with Overlapping Logo Card
              _buildHeaderWithLogoCard(profile, isUploadingLogo),
              const SizedBox(height: 16),

              // 2. Main Form Cards Container
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    // Card 1: Company Identity
                    _buildCompanyIdentityCard(),
                    const SizedBox(height: 16),

                    // Card 2: Contact Details
                    _buildContactDetailsCard(),
                    const SizedBox(height: 16),

                    // Card 3: Address
                    _buildAddressCard(),
                    const SizedBox(height: 16),

                    // Card 4: Contact Person
                    _buildContactPersonCard(),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      // 3. Fixed Bottom Action Buttons (Cancel + Save Changes)
      bottomNavigationBar: _buildBottomActions(),
    );
  }

  // -----------------------------------------------------------------
  // 1. INVERTED TEAL CURVED HEADER + OVERLAPPING LOGO CARD
  // -----------------------------------------------------------------
  Widget _buildHeaderWithLogoCard(dynamic profile, bool isUploadingLogo) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Inverted Teal Semicircular Curved Background
        ClipPath(
          clipper: _InvertedCurvedHeaderClipper(),
          child: Container(
            width: double.infinity,
            height: 220,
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: Circular Translucent Back Button + Title
                Row(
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
                      child: Text(
                        'Edit Company Profile',
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Text(
                    'Update your company information',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: Colors.white.withValues(alpha: 0.88),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Company Logo Card Overlapping the Teal Curved Header
        Padding(
          padding: const EdgeInsets.only(top: 130, left: 16, right: 16),
          child: _buildLogoCard(profile, isUploadingLogo),
        ),
      ],
    );
  }

  // -----------------------------------------------------------------
  // 2. COMPANY LOGO CARD (Circular Logo + Camera Badge + Actions)
  // -----------------------------------------------------------------
  Widget _buildLogoCard(dynamic profile, bool isUploadingLogo) {
    final String? networkUrl = ImageUrlHelper.getProfileImageUrl(
      profile?.companyLogo,
    );

    Widget avatarWidget;
    if (_newPickedLogo != null) {
      if (kIsWeb) {
        avatarWidget = ClipOval(
          child: Image.network(
            _newPickedLogo!.path,
            width: 88,
            height: 88,
            fit: BoxFit.cover,
          ),
        );
      } else {
        avatarWidget = ClipOval(
          child: Image.file(
            File(_newPickedLogo!.path),
            width: 88,
            height: 88,
            fit: BoxFit.cover,
          ),
        );
      }
    } else {
      avatarWidget = ProfileAvatarWithIndicator(
        radius: 44,
        imageUrl: networkUrl,
        name: profile?.companyName,
        fallbackText: profile?.companyName ?? 'ABC Facilities Ltd.',
        showIndicator: true,
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Circular Logo with Camera Indicator at Bottom-Right
          GestureDetector(
            onTap: _pickLogo,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                avatarWidget,
                if (isUploadingLogo)
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.4),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.5,
                      ),
                    ),
                  ),
                Positioned(
                  bottom: -2,
                  right: -2,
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
          const SizedBox(height: 16),

          // Actions: "Change Logo" & "Remove Logo"
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 16,
            runSpacing: 8,
            children: [
              GestureDetector(
                onTap: isUploadingLogo ? null : _pickLogo,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  child: Text(
                    'Change Logo',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF0F766E),
                    ),
                  ),
                ),
              ),
              GestureDetector(
                onTap: isUploadingLogo ? null : _confirmRemoveLogo,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  child: Text(
                    'Remove Logo',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFFEF4444),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // -----------------------------------------------------------------
  // 3. COMPANY IDENTITY CARD
  // -----------------------------------------------------------------
  Widget _buildCompanyIdentityCard() {
    return _buildSectionCard(
      title: 'Company Identity',
      children: [
        // 1. Company Name
        _buildInputField(
          label: 'COMPANY NAME',
          controller: _companyNameController,
          hint: 'ABC Facilities Ltd.',
          validator: (val) {
            if (val == null || val.trim().isEmpty) {
              return 'Company name is required';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),

        // 2. Company Registration Number
        _buildInputField(
          label: 'COMPANY REGISTRATION NUMBER',
          controller: _regNumberController,
          hint: 'REG-987654321',
        ),
        const SizedBox(height: 16),

        // 3. Company Type Dropdown
        _buildDropdownField(
          label: 'COMPANY TYPE',
          value: _selectedCompanyType,
          items: _companyTypeOptions,
          onChanged: (val) {
            setState(() {
              _selectedCompanyType = val;
            });
          },
        ),
        const SizedBox(height: 16),

        // 4. Industry / Business Category Dropdown
        _buildDropdownField(
          label: 'INDUSTRY / BUSINESS CATEGORY',
          value: _selectedIndustryCategory,
          items: _industryCategoryOptions,
          onChanged: (val) {
            setState(() {
              _selectedIndustryCategory = val;
            });
          },
        ),
      ],
    );
  }

  // -----------------------------------------------------------------
  // 4. CONTACT DETAILS CARD
  // -----------------------------------------------------------------
  Widget _buildContactDetailsCard() {
    return _buildSectionCard(
      title: 'Contact Details',
      children: [
        // 1. Company Email Address
        _buildInputField(
          label: 'COMPANY EMAIL ADDRESS',
          controller: _emailController,
          hint: 'info@abcfacilities.com',
          keyboardType: TextInputType.emailAddress,
          validator: (val) {
            if (val == null || val.trim().isEmpty) {
              return 'Email address is required';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),

        // 2. Business Phone Number
        _buildInputField(
          label: 'BUSINESS PHONE NUMBER',
          controller: _phoneController,
          hint: '+1 800 555 0199',
          keyboardType: TextInputType.phone,
          validator: (val) {
            if (val == null || val.trim().isEmpty) {
              return 'Phone number is required';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),

        // 3. Company Website (Teal colored text)
        _buildInputField(
          label: 'COMPANY WEBSITE',
          controller: _websiteController,
          hint: 'www.abcfacilities.com',
          textColor: const Color(0xFF0F766E), // Teal text matching Image 2
          keyboardType: TextInputType.url,
        ),
      ],
    );
  }

  // -----------------------------------------------------------------
  // 5. ADDRESS CARD
  // -----------------------------------------------------------------
  Widget _buildAddressCard() {
    return _buildSectionCard(
      title: 'Address',
      children: [
        // 1. Registered Business Address
        _buildInputField(
          label: 'REGISTERED BUSINESS ADDRESS',
          controller: _addressController,
          hint: 'Business Park 4, Canary Wharf',
        ),
        const SizedBox(height: 16),

        // 2. City & Postcode (Two columns matching Image 3)
        Row(
          children: [
            Expanded(
              child: _buildInputField(
                label: 'CITY',
                controller: _cityController,
                hint: 'London',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildInputField(
                label: 'POSTCODE',
                controller: _pincodeController,
                hint: 'EC1A 1BB',
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // 3. Country
        _buildInputField(
          label: 'COUNTRY',
          controller: _countryController,
          hint: 'United Kingdom',
        ),
      ],
    );
  }

  // -----------------------------------------------------------------
  // 6. CONTACT PERSON CARD
  // -----------------------------------------------------------------
  Widget _buildContactPersonCard() {
    return _buildSectionCard(
      title: 'Contact Person',
      children: [
        // 1. Company Contact Person
        _buildInputField(
          label: 'COMPANY CONTACT PERSON',
          controller: _contactPersonController,
          hint: 'Jonathan Sterling',
        ),
        const SizedBox(height: 16),

        // 2. Contact Person Job Title
        _buildInputField(
          label: 'CONTACT PERSON JOB TITLE',
          controller: _designationController,
          hint: 'Facility Director',
        ),
      ],
    );
  }

  // -----------------------------------------------------------------
  // REUSABLE SECTION CARD (with Vertical Teal Accent)
  // -----------------------------------------------------------------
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
          // Section Title with Vertical Teal Accent
          Row(
            children: [
              Container(
                width: 4,
                height: 16,
                decoration: BoxDecoration(
                  color: const Color(0xFF0F766E), // Fixora Teal Accent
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

  // -----------------------------------------------------------------
  // REUSABLE INPUT FIELD (Uppercase grey label + rounded light-grey box)
  // -----------------------------------------------------------------
  Widget _buildInputField({
    required String label,
    required TextEditingController controller,
    required String hint,
    Color? textColor,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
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
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          validator: validator,
          style: GoogleFonts.poppins(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: textColor ?? const Color(0xFF1E293B),
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF94A3B8),
            ),
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFF1F5F9)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFF1F5F9)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFF0F766E),
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // -----------------------------------------------------------------
  // REUSABLE DROPDOWN FIELD
  // -----------------------------------------------------------------
  Widget _buildDropdownField({
    required String label,
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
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
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: items.contains(value) ? value : null,
          hint: Text(
            'Select Option',
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF94A3B8),
            ),
          ),
          icon: const Icon(
            Icons.keyboard_arrow_down,
            color: Color(0xFF94A3B8),
            size: 20,
          ),
          style: GoogleFonts.poppins(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF1E293B),
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFF1F5F9)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFF1F5F9)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFF0F766E),
                width: 1.5,
              ),
            ),
          ),
          items: items.map((opt) {
            return DropdownMenuItem<String>(
              value: opt,
              child: Text(
                opt,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF1E293B),
                ),
                overflow: TextOverflow.ellipsis,
              ),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }

  // -----------------------------------------------------------------
  // 7. FIXED BOTTOM ACTION BUTTONS (Cancel + Save Changes)
  // -----------------------------------------------------------------
  Widget _buildBottomActions() {
    return Container(
      color: Colors.white,
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        MediaQuery.of(context).padding.bottom + 12,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 1. Cancel Button (White background, rounded corners, subtle border)
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton(
              onPressed: _isSaving ? null : () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                side: const BorderSide(color: Color(0xFFE2E8F0)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Cancel',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF475569),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // 2. Save Changes Button (Full-width Fixora teal, with edit icon)
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: _isSaving ? null : _handleSave,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F766E),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: _isSaving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.2,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.edit_outlined, size: 17),
                        const SizedBox(width: 8),
                        Text(
                          'Save Changes',
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

// -------------------------------------------------------------------
// INVERTED CURVED HEADER CLIPPER
// Semicircular inverted curve that dips downward behind the logo card
// -------------------------------------------------------------------
class _InvertedCurvedHeaderClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 40);
    // Smooth inverted curve extending downward in the center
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
