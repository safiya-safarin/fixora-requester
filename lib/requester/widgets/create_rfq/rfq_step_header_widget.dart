import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../shared/constants/app_colors.dart';

class RfqStepHeaderWidget extends StatelessWidget
    implements PreferredSizeWidget {
  final String title;
  final String stepText;
  final int currentStep;
  final int totalSteps;
  final bool showNotificationIcon;
  final Color? titleColor;

  const RfqStepHeaderWidget({
    super.key,
    required this.title,
    required this.stepText,
    required this.currentStep,
    this.totalSteps = 6,
    this.showNotificationIcon = false,
    this.titleColor,
  });

  @override
  Size get preferredSize => const Size.fromHeight(80.0);

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: Padding(
            padding: const EdgeInsets.only(left: 8.0),
            child: IconButton(
              icon: const Icon(
                Icons.arrow_back,
                color: Colors.black87,
                size: 22,
              ),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          centerTitle: true,
          title: Column(
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: titleColor ?? const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                stepText.toUpperCase(),
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey[500],
                  letterSpacing: 1.5,
                ),
              ),
            ],
          ),
          actions: [
            if (showNotificationIcon)
              Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: IconButton(
                  icon: const Icon(
                    Icons.notifications_none,
                    color: Colors.black87,
                    size: 22,
                  ),
                  onPressed: () {},
                ),
              ),
            if (!showNotificationIcon)
              const SizedBox(width: 48), // Balance centering
          ],
        ),
        // Progress Bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
          child: SizedBox(
            height: 4,
            child: Row(
              children: List.generate(totalSteps, (index) {
                final isActive = index < currentStep;
                return Expanded(
                  child: Center(
                    child: Container(
                      height: isActive ? 4 : 3,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: isActive
                            ? AppColors.primary
                            : const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ],
    );
  }
}
