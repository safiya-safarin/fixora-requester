import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/image_url_helper.dart';

class ProfileAvatarWithIndicator extends StatelessWidget {
  final double radius;
  final String? imageUrl;
  final String? name;
  final String? fallbackText;
  final bool showIndicator;
  final double indicatorSize;
  final Color indicatorColor;
  final Widget? badge;
  final VoidCallback? onTap;
  final bool showCameraBadge;
  final VoidCallback? onCameraTap;

  const ProfileAvatarWithIndicator({
    super.key,
    this.radius = 45,
    this.imageUrl,
    this.name,
    this.fallbackText,
    this.showIndicator = true,
    this.indicatorSize = 14,
    this.indicatorColor = const Color(0xFF22C55E),
    this.badge,
    this.onTap,
    this.showCameraBadge = false,
    this.onCameraTap,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveText =
        (fallbackText != null && fallbackText!.trim().isNotEmpty)
        ? fallbackText!
        : (name != null && name!.trim().isNotEmpty ? name! : '');

    final initials = effectiveText.trim().isNotEmpty
        ? effectiveText.trim().substring(0, 1).toUpperCase()
        : 'A';

    final resolvedUrl = ImageUrlHelper.getProfileImageUrl(imageUrl);

    Widget avatar = Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF0F766E),
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipOval(
        child: (resolvedUrl != null && resolvedUrl.trim().isNotEmpty)
            ? Image.network(
                resolvedUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    _buildFallback(initials),
              )
            : _buildFallback(initials),
      ),
    );

    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          avatar,
          if (badge != null)
            Positioned(right: 0, bottom: 0, child: badge!)
          else if (showCameraBadge)
            Positioned(
              right: 0,
              bottom: 0,
              child: GestureDetector(
                onTap: onCameraTap,
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF0D7C66),
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.18),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.camera_alt,
                    size: 15,
                    color: Colors.white,
                  ),
                ),
              ),
            )
          else if (showIndicator)
            Positioned(
              right: 2,
              bottom: 2,
              child: Container(
                width: indicatorSize,
                height: indicatorSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: indicatorColor,
                  border: Border.all(color: Colors.white, width: 2.2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 3,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFallback(String initials) {
    return Center(
      child: Text(
        initials,
        style: GoogleFonts.poppins(
          color: Colors.white,
          fontSize: radius * 0.75,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
