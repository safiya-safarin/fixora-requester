import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants/app_colors.dart';

class BannerCard extends StatelessWidget {
  const BannerCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 170,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [Color(0xFF0F2027), Color(0xFF203A43), Color(0xFF2C5364)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -20,
            bottom: -20,
            child: Opacity(
              opacity: 0.1,
              child: Icon(Icons.handyman, size: 150, color: AppColors.white),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.verified_user,
                      color: Colors.blueAccent,
                      size: 14,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Trusted Service',
                      style: GoogleFonts.poppins(
                        color: Colors.blueAccent,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Need Help\nToday?',
                  style: GoogleFonts.poppins(
                    color: AppColors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Trusted Professionals Ready To Assist',
                  style: GoogleFonts.poppins(
                    color: AppColors.white.withValues(alpha: 0.8),
                    fontSize: 10,
                  ),
                ),
                const Spacer(),
                Row(
                  children: [
                    _buildMiniBtn(
                      'Book Service',
                      Icons.calendar_today,
                      Colors.blueAccent,
                    ),
                    const SizedBox(width: 8),
                    _buildMiniBtn(
                      'Emergency Call',
                      Icons.phone,
                      Colors.transparent,
                      border: true,
                    ),
                  ],
                ),
              ],
            ),
          ),
          Positioned(
            right: 10,
            bottom: 0,
            child: SizedBox(
              height: 150,
              width: 120,
              child: Align(
                alignment: Alignment.bottomRight,
                child: Icon(
                  Icons.person,
                  size: 100,
                  color: AppColors.white.withValues(alpha: 0.5),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniBtn(
    String text,
    IconData icon,
    Color bgColor, {
    bool border = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: border
            ? Border.all(color: AppColors.white.withValues(alpha: 0.5))
            : null,
      ),
      child: Row(
        children: [
          Icon(icon, size: 10, color: AppColors.white),
          const SizedBox(width: 4),
          Text(
            text,
            style: GoogleFonts.poppins(
              color: AppColors.white,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
