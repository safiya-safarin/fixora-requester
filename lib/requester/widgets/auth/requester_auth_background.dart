import 'package:flutter/material.dart';

/// Reusable background widget providing the soft pale mint fluid organic shapes
/// at the top of the Requester authentication screens, matching the reference UI.
class RequesterAuthBackground extends StatelessWidget {
  final Widget child;

  const RequesterAuthBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Stack(
      children: [
        // Base pale mint tinted canvas
        Positioned.fill(child: Container(color: const Color(0xFFF6FAF8))),

        // Fluid organic shape - Top Right
        Positioned(
          top: -100,
          right: -80,
          child: Container(
            width: screenWidth * 0.85,
            height: screenWidth * 0.85,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                center: const Alignment(0.2, 0.2),
                radius: 0.85,
                colors: [
                  const Color(0xFFD1FAE5).withValues(alpha: 0.85),
                  const Color(0xFFA7F3D0).withValues(alpha: 0.45),
                  const Color(0xFFF6FAF8).withValues(alpha: 0.0),
                ],
                stops: const [0.0, 0.6, 1.0],
              ),
            ),
          ),
        ),

        // Fluid organic shape - Top Left / Center
        Positioned(
          top: -120,
          left: -60,
          child: Container(
            width: screenWidth * 0.75,
            height: screenWidth * 0.75,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                center: const Alignment(-0.2, -0.2),
                radius: 0.85,
                colors: [
                  const Color(0xFFE6F4EA).withValues(alpha: 0.95),
                  const Color(0xFFD1FAE5).withValues(alpha: 0.40),
                  const Color(0xFFF6FAF8).withValues(alpha: 0.0),
                ],
                stops: const [0.0, 0.55, 1.0],
              ),
            ),
          ),
        ),

        // Content
        child,
      ],
    );
  }
}
