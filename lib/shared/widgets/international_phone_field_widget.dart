import 'package:country_picker/country_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants/app_colors.dart';
import '../utils/phone_number_utils.dart';

class InternationalPhoneFieldWidget extends StatefulWidget {
  final TextEditingController controller;
  final String selectedCountry;
  final ValueChanged<PhoneCountryInfo>? onCountryChanged;
  final ValueChanged<String>? onChanged;
  final bool hasError;
  final String? errorText;
  final FocusNode? focusNode;
  final bool isRequired;
  final bool enabled;
  final double height;

  const InternationalPhoneFieldWidget({
    super.key,
    required this.controller,
    required this.selectedCountry,
    this.onCountryChanged,
    this.onChanged,
    this.hasError = false,
    this.errorText,
    this.focusNode,
    this.isRequired = true,
    this.enabled = true,
    this.height = 56,
  });

  @override
  State<InternationalPhoneFieldWidget> createState() => _InternationalPhoneFieldWidgetState();
}

class _InternationalPhoneFieldWidgetState extends State<InternationalPhoneFieldWidget> {
  late PhoneCountryInfo _currentCountry;
  bool _isFormatting = false;

  late final FocusNode _focusNode;
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _currentCountry = PhoneNumberUtils.getCountryInfo(widget.selectedCountry);
    _focusNode = widget.focusNode ?? FocusNode();
    _focusNode.addListener(_onFocusChanged);
    _formatInitialText();
    widget.controller.addListener(_onControllerChanged);
  }

  void _onFocusChanged() {
    if (mounted) {
      setState(() {
        _isFocused = _focusNode.hasFocus;
      });
    }
  }

  @override
  void didUpdateWidget(covariant InternationalPhoneFieldWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedCountry != widget.selectedCountry) {
      final newCountry = PhoneNumberUtils.getCountryInfo(widget.selectedCountry);
      if (newCountry.countryCode != _currentCountry.countryCode || newCountry.dialCode != _currentCountry.dialCode) {
        _onCountrySelected(newCountry, notifyParent: false);
      }
    }
  }

  @override
  void dispose() {
    if (widget.focusNode == null) {
      _focusNode.dispose();
    } else {
      _focusNode.removeListener(_onFocusChanged);
    }
    widget.controller.removeListener(_onControllerChanged);
    super.dispose();
  }

  void _formatInitialText() {
    final rawText = widget.controller.text.trim();
    if (rawText.isNotEmpty) {
      // Check if phone has its own country prefix
      final detected = PhoneNumberUtils.detectCountryFromPhone(rawText);
      if (detected != null && detected.countryCode != _currentCountry.countryCode) {
        _currentCountry = detected;
        widget.onCountryChanged?.call(detected);
      }

      final digits = PhoneNumberUtils.extractNationalDigits(rawText, dialCode: _currentCountry.dialCode);
      if (digits.isNotEmpty) {
        final formatted = PhoneNumberUtils.formatNationalNumber(
          digits,
          countryCode: _currentCountry.countryCode,
          dialCode: _currentCountry.dialCode,
        );
        _isFormatting = true;
        widget.controller.text = formatted;
        _isFormatting = false;
      }
    }
  }

  void _onControllerChanged() {
    if (_isFormatting) return;

    final currentText = widget.controller.text;
    final digits = PhoneNumberUtils.extractNationalDigits(currentText, dialCode: _currentCountry.dialCode);
    final formatted = PhoneNumberUtils.formatNationalNumber(
      digits,
      countryCode: _currentCountry.countryCode,
      dialCode: _currentCountry.dialCode,
    );

    if (currentText != formatted) {
      _isFormatting = true;
      final oldSelectionIndex = widget.controller.selection.baseOffset;
      widget.controller.text = formatted;
      final newOffset = formatted.length.clamp(0, formatted.length);
      widget.controller.selection = TextSelection.collapsed(
        offset: oldSelectionIndex >= 0 && oldSelectionIndex <= formatted.length ? oldSelectionIndex : newOffset,
      );
      _isFormatting = false;
    }

    widget.onChanged?.call(formatted);
  }

  void _onCountrySelected(PhoneCountryInfo newCountry, {bool notifyParent = true}) {
    setState(() {
      _currentCountry = newCountry;
    });

    // Re-format existing digits with new country rules
    final digits = PhoneNumberUtils.extractNationalDigits(widget.controller.text, dialCode: newCountry.dialCode);
    final formatted = PhoneNumberUtils.formatNationalNumber(
      digits,
      countryCode: newCountry.countryCode,
      dialCode: newCountry.dialCode,
    );

    _isFormatting = true;
    widget.controller.text = formatted;
    widget.controller.selection = TextSelection.collapsed(offset: formatted.length);
    _isFormatting = false;

    if (notifyParent) {
      widget.onCountryChanged?.call(newCountry);
    }
    widget.onChanged?.call(formatted);
  }

  void _openCountryPicker() {
    showCountryPicker(
      context: context,
      showPhoneCode: true,
      onSelect: (Country country) {
        final info = PhoneNumberUtils.getCountryInfo(country.countryCode);
        _onCountrySelected(info);
      },
      countryListTheme: CountryListThemeData(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(24.0),
          topRight: Radius.circular(24.0),
        ),
        inputDecoration: InputDecoration(
          hintText: 'Search country or dial code',
          prefixIcon: const Icon(Icons.search),
          border: OutlineInputBorder(
            borderSide: BorderSide(
              color: Colors.grey.withValues(alpha: 0.2),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isError = widget.hasError || (widget.errorText != null && widget.errorText!.isNotEmpty);
    final borderColor = isError
        ? Colors.red
        : (_isFocused ? AppColors.primary : const Color(0xFFD9E4F5));
    final borderWidth = (isError || _isFocused) ? 1.5 : 1.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: widget.height,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: borderColor,
              width: borderWidth,
            ),
          ),
          child: Row(
            children: [
              // Country Dial Code Selector
              InkWell(
                onTap: widget.enabled ? _openCountryPicker : null,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  bottomLeft: Radius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12.0),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _currentCountry.flagEmoji,
                        style: const TextStyle(fontSize: 18),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _currentCountry.dialCode,
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF1F2937),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.arrow_drop_down,
                        size: 18,
                        color: Color(0xFF6B7280),
                      ),
                    ],
                  ),
                ),
              ),

              // Vertical Divider
              Container(
                height: 28,
                width: 1,
                color: const Color(0xFFE5E7EB),
              ),

              const SizedBox(width: 12),

              // National Number Input Field
              Expanded(
                child: TextFormField(
                  controller: widget.controller,
                  focusNode: _focusNode,
                  enabled: widget.enabled,
                  keyboardType: TextInputType.phone,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Colors.black87,
                  ),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                    hintText: _currentCountry.example.replaceFirst('${_currentCountry.dialCode} ', ''),
                    hintStyle: GoogleFonts.poppins(
                      color: const Color(0xFF9CA3AF),
                      fontSize: 14,
                    ),
                    contentPadding: const EdgeInsets.only(right: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (widget.errorText != null && widget.errorText!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4.0, left: 4.0),
            child: Text(
              widget.errorText!,
              style: GoogleFonts.poppins(color: Colors.red, fontSize: 11),
            ),
          ),
      ],
    );
  }
}
