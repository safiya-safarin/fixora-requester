import 'package:flutter/material.dart';

class AppShimmer extends StatelessWidget {
  final double width;
  final double height;
  final double radius;
  final Color baseColor;
  final Color highlightColor;

  const AppShimmer({
    super.key,
    this.width = double.infinity,
    this.height = 16,
    this.radius = 8,
    this.baseColor = const Color(0xFFE2E8F0),
    this.highlightColor = const Color(0xFFF8FAFC),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: baseColor,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class AppShimmerCard extends StatelessWidget {
  final double width;
  final double height;
  final BorderRadius? radius;

  const AppShimmerCard({
    super.key,
    this.width = double.infinity,
    this.height = 120,
    this.radius,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFFE2E8F0),
        borderRadius: radius ?? BorderRadius.circular(18),
      ),
    );
  }
}

class AppContentShimmer extends StatelessWidget {
  final bool showHeader;
  final int lineCount;

  const AppContentShimmer({
    super.key,
    this.showHeader = false,
    this.lineCount = 4,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showHeader) ...[
            const SizedBox(height: 16),
            AppShimmer(width: 160, height: 14, radius: 4),
            const SizedBox(height: 10),
            AppShimmer(width: 100, height: 12, radius: 4),
            const SizedBox(height: 24),
          ],
          for (var i = 0; i < lineCount; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: AppShimmer(
                width: i % 2 == 0 ? 260 : 180,
                height: 14,
                radius: 4,
              ),
            ),
          const SizedBox(height: 8),
          AppShimmerCard(height: 130),
        ],
      ),
    );
  }
}
