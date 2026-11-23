import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../shared/constants/app_colors.dart';

class CategoryCardWidget extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? svgAsset;
  final String? imageUrl;
  final IconData? iconData;
  final bool isSelected;
  final VoidCallback onTap;

  const CategoryCardWidget({
    super.key,
    required this.title,
    this.subtitle,
    this.svgAsset,
    this.imageUrl,
    this.iconData,
    this.isSelected = false,
    required this.onTap,
  });

  Widget _buildIcon() {
    final cleanUrl = imageUrl?.trim();
    if (cleanUrl != null && cleanUrl.isNotEmpty) {
      if (cleanUrl.startsWith('http://') || cleanUrl.startsWith('https://')) {
        if (cleanUrl.endsWith('.svg')) {
          return SvgPicture.network(
            cleanUrl,
            width: 24,
            height: 24,
            colorFilter: ColorFilter.mode(Colors.grey[600]!, BlendMode.srcIn),
            placeholderBuilder: (_) => Icon(
              iconData ?? Icons.category_outlined,
              color: Colors.grey[600],
              size: 24,
            ),
          );
        }
        return Image.network(
          cleanUrl,
          width: 24,
          height: 24,
          errorBuilder: (_, _, _) => Icon(
            iconData ?? Icons.category_outlined,
            color: Colors.grey[600],
            size: 24,
          ),
        );
      }
    }

    if (svgAsset != null && svgAsset!.isNotEmpty) {
      return SvgPicture.asset(
        svgAsset!,
        width: 24,
        height: 24,
        colorFilter: ColorFilter.mode(Colors.grey[600]!, BlendMode.srcIn),
      );
    }

    return Icon(
      iconData ?? Icons.category_outlined,
      color: Colors.grey[600],
      size: 24,
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.05)
              : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isSelected ? AppColors.primary : Colors.grey[200]!,
            width: isSelected ? 1.5 : 1.0,
          ),
          boxShadow: [
            if (!isSelected)
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
          ],
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.grey[100],
                shape: BoxShape.circle,
              ),
              child: Center(child: _buildIcon()),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF1F2937),
              ),
            ),
            if (subtitle != null && subtitle!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                subtitle!,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: Colors.grey[500],
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
