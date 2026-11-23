import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../shared/constants/app_colors.dart';

class RfqCustomTextFieldWidget extends StatelessWidget {
  final String hint;
  final TextEditingController? controller;
  final int maxLines;
  final double height;
  final TextInputType keyboardType;
  final Widget? prefix;
  final Widget? suffix;
  final bool hasError;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final FocusNode? focusNode;
  final FormFieldValidator<String>? validator;
  final TextInputAction? textInputAction;
  final VoidCallback? onEditingComplete;
  final TextCapitalization textCapitalization;

  const RfqCustomTextFieldWidget({
    super.key,
    required this.hint,
    this.controller,
    this.maxLines = 1,
    this.height = 56,
    this.keyboardType = TextInputType.text,
    this.prefix,
    this.suffix,
    this.hasError = false,
    this.errorText,
    this.onChanged,
    this.focusNode,
    this.validator,
    this.textInputAction,
    this.onEditingComplete,
    this.textCapitalization = TextCapitalization.none,
  });

  @override
  Widget build(BuildContext context) {
    final isError = hasError || (errorText != null && errorText!.isNotEmpty);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(
        color: isError ? Colors.red : const Color(0xFFD9E4F5),
        width: isError ? 1.5 : 1.0,
      ),
    );

    final focusedBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(
        color: isError ? Colors.red : AppColors.primary,
        width: 1.5,
      ),
    );

    return SizedBox(
      height: (errorText != null && errorText!.isNotEmpty)
          ? (height + 22)
          : height,
      child: TextFormField(
        controller: controller,
        focusNode: focusNode,
        onChanged: onChanged,
        validator: validator,
        textInputAction: textInputAction,
        onEditingComplete: onEditingComplete,
        textCapitalization: textCapitalization,
        maxLines: maxLines == 1 ? 1 : null,
        expands: maxLines == 1 ? false : true,
        keyboardType: keyboardType,
        textAlignVertical: maxLines == 1
            ? TextAlignVertical.center
            : TextAlignVertical.top,
        style: GoogleFonts.poppins(fontSize: 14, color: Colors.black87),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: GoogleFonts.poppins(
            color: const Color(0xFF6B7280),
            fontSize: 14,
          ),
          errorText: errorText,
          errorStyle: GoogleFonts.poppins(color: Colors.red, fontSize: 11),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
          filled: true,
          fillColor: Colors.white,
          prefixIcon: prefix,
          suffixIcon: suffix,
          enabledBorder: border,
          focusedBorder: focusedBorder,
          errorBorder: border,
          focusedErrorBorder: focusedBorder,
        ),
      ),
    );
  }
}
