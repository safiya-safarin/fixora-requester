import 'package:flutter/material.dart';

class AuthHeaderBackground extends StatelessWidget {
  final Widget child;

  const AuthHeaderBackground({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    // Base design width from Figma is typically 390 (iPhone 12/13/14)
    final scale = screenWidth / 390.0;
    
    // Scale Figma properties proportionally
    final circleSize = 559.0 * scale;
    final topPos = -278.0 * scale;
    final leftPos = -85.0 * scale;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Oversized Ellipse Background (Replaces CustomClipper)
        Positioned(
          top: topPos,
          left: leftPos,
          child: Container(
            width: circleSize,
            height: circleSize,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.bottomRight, // 326.56 deg translates visually to BottomRight -> TopLeft
                end: Alignment.topLeft,
                colors: [
                  Color(0xFF0F766E),
                  Color(0xFF1CDCCD),
                ],
                stops: [0.0676, 0.9324],
              ),
            ),
          ),
        ),
        // Screen Content
        child,
      ],
    );
  }
}
