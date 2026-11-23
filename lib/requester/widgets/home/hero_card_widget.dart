import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class HeroCardWidget extends StatelessWidget {
  const HeroCardWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF005C55), Color(0xFF1DD8CD)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Request quotations from verified service providers.',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Our network of pre-vetted contractors ensures your facility maintenance is handled by professionals you can trust.',
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: Colors.white.withValues(alpha: 0.9),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                _buildAvatarGroup(),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Joined by 500+ Top\nProviders',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatarGroup() {
    return SizedBox(
      width: 70,
      height: 30,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            child: _buildAvatar(
              'https://ui-avatars.com/api/?name=J&background=random',
            ),
          ),
          Positioned(
            left: 20,
            child: _buildAvatar(
              'https://ui-avatars.com/api/?name=A&background=random',
            ),
          ),
          Positioned(
            left: 40,
            child: _buildAvatar(
              'https://ui-avatars.com/api/?name=K&background=random',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar(String url) {
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 1.5),
        image: DecorationImage(image: NetworkImage(url), fit: BoxFit.cover),
      ),
    );
  }
}
