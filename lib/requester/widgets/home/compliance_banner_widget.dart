import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ComplianceBannerWidget extends StatelessWidget {
  const ComplianceBannerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFFBBE599), // Light green tint
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Save on Compliance',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF2E4B15),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Bundle your annual safety checks and save up to 15%.',
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: const Color(0xFF4A6B2F),
              ),
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: () {},
              child: Text(
                'Learn more',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF2E4B15),
                  decoration: TextDecoration.underline,
                  decorationThickness: 3,
                  decorationColor: const Color(0xFF2E4B15),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
