import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../../models/property_model.dart';
import '../../../../providers/domestic_property_provider.dart';

class AddEditPropertyScreen extends StatefulWidget {
  final PropertyModel? property;

  const AddEditPropertyScreen({super.key, this.property});

  @override
  State<AddEditPropertyScreen> createState() => _AddEditPropertyScreenState();
}

class _AddEditPropertyScreenState extends State<AddEditPropertyScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _addressController;
  late final TextEditingController _cityController;
  late final TextEditingController _postcodeController;
  late final TextEditingController _countryController;

  String _selectedType = 'House';
  final List<String> _propertyTypes = [
    'House',
    'Apartment',
    'Flat',
    'Villa',
    'Studio',
    'Commercial',
    'Other',
  ];

  bool get _isEdit => widget.property != null;

  @override
  void initState() {
    super.initState();
    final p = widget.property;
    _nameController = TextEditingController(text: p?.name ?? '');
    _addressController = TextEditingController(text: p?.addressLine ?? '');
    _cityController = TextEditingController(text: p?.city ?? '');
    _postcodeController = TextEditingController(text: p?.postcode ?? '');
    _countryController = TextEditingController(text: p?.country ?? 'UK');
    if (p != null && _propertyTypes.contains(p.type)) {
      _selectedType = p.type;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _postcodeController.dispose();
    _countryController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    final name = _nameController.text.trim();
    final address = _addressController.text.trim();
    final city = _cityController.text.trim();
    final postcode = _postcodeController.text.trim();
    final country = _countryController.text.trim().isEmpty
        ? 'UK'
        : _countryController.text.trim();

    final provider = context.read<DomesticPropertyProvider>();

    if (_isEdit) {
      final updated = widget.property!.copyWith(
        name: name,
        type: _selectedType,
        addressLine: address,
        city: city,
        postcode: postcode,
        country: country,
      );
      final success = await provider.updateProperty(updated);
      if (!mounted) return;
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Property updated successfully')),
        );
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(provider.errorMessage ?? 'Failed to update property'),
          ),
        );
      }
    } else {
      final newProperty = PropertyModel(
        id: 'prop_${DateTime.now().millisecondsSinceEpoch}',
        name: name,
        type: _selectedType,
        addressLine: address,
        city: city,
        postcode: postcode,
        country: country,
        isDefault: provider.properties.isEmpty,
        ownershipStatus: 'Primary Residence',
      );
      final success = await provider.addProperty(newProperty);
      if (!mounted) return;
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Property added successfully')),
        );
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(provider.errorMessage ?? 'Failed to add property'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1E293B)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          children: [
            Text(
              _isEdit ? 'Edit Property' : 'Add Property',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF1E293B),
              ),
            ),
            Text(
              'Enter your property details below',
              style: GoogleFonts.poppins(
                fontSize: 11,
                color: const Color(0xFF94A3B8),
              ),
            ),
          ],
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // PROPERTY NAME
                      _buildFieldLabel('PROPERTY NAME'),
                      TextFormField(
                        controller: _nameController,
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: const Color(0xFF1E293B),
                        ),
                        decoration: _inputDecoration(
                          hintText: 'e.g. Vacation House',
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Property name is required';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),

                      // PROPERTY TYPE
                      _buildFieldLabel('PROPERTY TYPE'),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFFE2E8F0),
                            width: 1.5,
                          ),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedType,
                            isExpanded: true,
                            icon: const Icon(
                              Icons.keyboard_arrow_down,
                              color: Color(0xFF64748B),
                            ),
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              color: const Color(0xFF1E293B),
                              fontWeight: FontWeight.w500,
                            ),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() => _selectedType = val);
                              }
                            },
                            items: _propertyTypes.map((type) {
                              return DropdownMenuItem<String>(
                                value: type,
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.home_outlined,
                                      size: 18,
                                      color: Color(0xFF0F766E),
                                    ),
                                    const SizedBox(width: 10),
                                    Text(type),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // ADDRESS LINE
                      _buildFieldLabel('ADDRESS LINE'),
                      TextFormField(
                        controller: _addressController,
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: const Color(0xFF1E293B),
                        ),
                        decoration: _inputDecoration(
                          hintText: 'Street address',
                          prefixIcon: const Icon(
                            Icons.location_on_outlined,
                            size: 18,
                            color: Color(0xFF0F766E),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Address is required';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),

                      // CITY
                      _buildFieldLabel('CITY'),
                      TextFormField(
                        controller: _cityController,
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: const Color(0xFF1E293B),
                        ),
                        decoration: _inputDecoration(
                          hintText: 'City name',
                          prefixIcon: const Icon(
                            Icons.location_city_outlined,
                            size: 18,
                            color: Color(0xFF0F766E),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'City is required';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),

                      // POSTCODE & COUNTRY
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildFieldLabel('POSTCODE'),
                                TextFormField(
                                  controller: _postcodeController,
                                  style: GoogleFonts.poppins(
                                    fontSize: 14,
                                    color: const Color(0xFF1E293B),
                                  ),
                                  decoration: _inputDecoration(hintText: 'ZIP'),
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return 'Postcode is required';
                                    }
                                    return null;
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildFieldLabel('COUNTRY'),
                                TextFormField(
                                  controller: _countryController,
                                  style: GoogleFonts.poppins(
                                    fontSize: 14,
                                    color: const Color(0xFF1E293B),
                                  ),
                                  decoration: _inputDecoration(hintText: 'UK'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),

              // Bottom Save Property Button
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _handleSave,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F766E),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      'Save Property',
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0),
      child: Text(
        label,
        style: GoogleFonts.poppins(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: const Color(0xFF64748B),
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hintText,
    Widget? prefixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: GoogleFonts.poppins(
        color: const Color(0xFF94A3B8),
        fontSize: 14,
      ),
      prefixIcon: prefixIcon,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0), width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF0F766E), width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1.5),
      ),
    );
  }
}
