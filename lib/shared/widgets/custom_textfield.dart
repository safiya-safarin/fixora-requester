import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants/app_colors.dart';

class CustomTextField extends StatefulWidget {
  final String hint;
  final IconData? icon;
  final TextEditingController? controller;
  final TextInputType keyboardType;
  final bool isPassword;
  final Widget? prefix; 
  final Widget? suffixIcon;
  final int? maxLines;
  final int? minLines;
  final Color? fillColor;
  final bool showBorder;
  final bool hasError;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final FocusNode? focusNode;

  const CustomTextField({
    super.key,
    required this.hint,
    this.icon,
    this.controller,
    this.keyboardType = TextInputType.text,
    this.isPassword = false,
    this.prefix,
    this.suffixIcon,
    this.maxLines = 1,
    this.minLines,
    this.fillColor,
    this.showBorder = false,
    this.hasError = false,
    this.errorText,
    this.onChanged,
    this.focusNode,
  });

  @override
  State<CustomTextField> createState() => _CustomTextFieldState();
}

class _CustomTextFieldState extends State<CustomTextField> {
  bool _obscureText = true;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          decoration: BoxDecoration(
            color: widget.fillColor ?? AppColors.textFieldBackground,
            borderRadius: BorderRadius.circular(15),
            border: widget.hasError
                ? Border.all(color: Colors.red, width: 1.5)
                : (widget.showBorder ? Border.all(color: Colors.grey[300]!) : null),
          ),
          child: TextField(
            controller: widget.controller,
            focusNode: widget.focusNode,
            onChanged: widget.onChanged,
            keyboardType: widget.keyboardType,
            obscureText: widget.isPassword ? _obscureText : false,
            maxLines: widget.isPassword ? 1 : widget.maxLines,
            minLines: widget.minLines,
            style: GoogleFonts.poppins(
              color: AppColors.text,
              fontSize: 14,
            ),
            decoration: InputDecoration(
              hintText: widget.hint,
              hintStyle: GoogleFonts.poppins(
                color: AppColors.hint.withOpacity(0.7),
                fontSize: 14,
              ),
              prefixIcon: widget.prefix ?? (widget.icon != null
                      ? Icon(widget.icon, color: Color(0xFF0F766E), size: 20)
                      : null),
              suffixIcon: widget.isPassword
                  ? IconButton(
                      icon: Icon(
                        _obscureText ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                        color: AppColors.hint,
                        size: 20,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscureText = !_obscureText;
                        });
                      },
                    )
                  : widget.suffixIcon,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            ),
          ),
        ),
        if (widget.errorText != null && widget.errorText!.isNotEmpty) ...[
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 12.0),
            child: Text(
              widget.errorText!,
              style: GoogleFonts.poppins(color: Colors.red, fontSize: 11),
            ),
          ),
        ],
      ],
    );
  }
}
