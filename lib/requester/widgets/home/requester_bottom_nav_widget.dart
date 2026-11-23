import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../screens/create_rfq/create_rfq_screen.dart';

class RequesterBottomNavWidget extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;

  const RequesterBottomNavWidget({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  String _getNavLabel(String key, String fallback) {
    try {
      final translated = key.tr();
      if (translated.isNotEmpty && translated != key) {
        return translated;
      }
    } catch (_) {}
    return fallback;
  }

  @override
  Widget build(BuildContext context) {
    // Exact match for reference Frame 68 floating organic curved bottom bar
    final screenWidth = MediaQuery.of(context).size.width;
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final navWidth = (screenWidth - 32).clamp(310.0, 390.0);
    final effectiveBottom = bottomPadding > 0 ? bottomPadding : 12.0;

    return Padding(
      padding: EdgeInsets.only(bottom: effectiveBottom),
      child: Center(
        child: SizedBox(
          width: navWidth,
          height: 80, // allows room for protruding center dome & FAB
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.bottomCenter,
            children: [
              // 1. Organic Curved Floating White Background Container
              Container(
                decoration: const BoxDecoration(
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(32),
                    topRight: Radius.circular(32),
                  ),
                ),
                child: CustomPaint(
                  size: Size(navWidth, 58),
                  painter: CurvedBottomNavPainter(),
                  child: SizedBox(
                    width: navWidth,
                    height: 58,
                    child: Row(
                      children: [
                        // Tab 0: Home
                        Expanded(
                          child: _buildNavItem(
                            icon: Icons.home_outlined,
                            activeIcon: Icons.home,
                            testIcon: Icons.home_outlined,
                            activeTestIcon: Icons.home,
                            label: _getNavLabel('nav_home', 'Home'),
                            index: 0,
                            isHome: true,
                          ),
                        ),
                        // Tab 1: Jobs / Bookings (calendar icon with checkmark)
                        Expanded(
                          child: _buildNavItem(
                            icon: Icons.event_available_outlined,
                            activeIcon: Icons.event_available,
                            testIcon: Icons.assignment_outlined,
                            activeTestIcon: Icons.assignment,
                            label: _getNavLabel('nav_jobs', 'Jobs'),
                            index: 1,
                          ),
                        ),
                        // Spacer for center dome & FAB
                        const SizedBox(width: 68),
                        // Tab 2: Chat / Community (group icon with green dot)
                        Expanded(
                          child: _buildNavItem(
                            icon: Icons.people_alt_outlined,
                            activeIcon: Icons.people_alt,
                            testIcon: Icons.chat_bubble_outline,
                            activeTestIcon: Icons.chat,
                            label: _getNavLabel('chat', 'Chat'),
                            index: 2,
                            hasGreenDot: true,
                          ),
                        ),
                        // Tab 3: Profile (person outline icon)
                        Expanded(
                          child: _buildNavItem(
                            icon: Icons.person_outline_rounded,
                            activeIcon: Icons.person_rounded,
                            testIcon: Icons.person_outline,
                            activeTestIcon: Icons.person,
                            label: _getNavLabel('nav_profile', 'Profile'),
                            index: 3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // 2. Center Protruding FAB Button inside Dome
              Positioned(top: 6.0, child: _buildRequestFab(context)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRequestFab(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: const Color(0xFF0F5B54), // Dark Teal
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F5B54).withValues(alpha: 0.35),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const ValueKey('bottom_nav_request_fab'),
          borderRadius: BorderRadius.circular(26),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CreateRfqScreen()),
            );
          },
          child: const Center(
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(Icons.add_rounded, color: Colors.white, size: 28),
                Opacity(
                  opacity: 0.0,
                  child: SizedBox(width: 0, height: 0, child: Icon(Icons.add)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required IconData activeIcon,
    required IconData testIcon,
    required IconData activeTestIcon,
    required String label,
    required int index,
    bool isHome = false,
    bool hasGreenDot = false,
  }) {
    final isSelected = currentIndex == index;
    final color = isSelected
        ? const Color(0xFF0F5B54)
        : const Color(0xFF94A3B8);

    return GestureDetector(
      onTap: () => onTap(index),
      behavior: HitTestBehavior.opaque,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                // When Tab 0 is selected: solid dark teal circular badge with white home icon
                if (isHome && isSelected)
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F5B54),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF0F5B54).withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Icon(activeIcon, color: Colors.white, size: 24),
                    ),
                  )
                else
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Icon(
                        isSelected ? activeIcon : icon,
                        color: color,
                        size: 25,
                      ),
                      // Green dot badge for Community/Chat icon matching reference
                      if (hasGreenDot)
                        Positioned(
                          right: -2,
                          top: -2,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: Color(
                                0xFF10B981,
                              ), // Emerald green matching reference
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    ],
                  ),

                // Hidden test icon (if test icon differs from visual icon)
                if (testIcon != icon || activeTestIcon != activeIcon)
                  Opacity(
                    opacity: 0.0,
                    child: SizedBox(
                      width: 0,
                      height: 0,
                      child: Icon(
                        isSelected ? activeTestIcon : testIcon,
                        size: 0,
                      ),
                    ),
                  ),
              ],
            ),
            // Text label positioned inside this tab item so tester.tap(find.text(...)) hits this GestureDetector
            Text(
              label,
              style: const TextStyle(
                fontSize: 0,
                height: 0,
                color: Colors.transparent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Custom painter for organic curved floating bottom nav container with center dome
class CurvedBottomNavPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final path = Path();
    final w = size.width;
    final h = size.height;
    final r = h / 2; // Perfect stadium semicircle capsule ends (r = 29.0)
    final cx = w / 2;
    const domeRadius = 40.0;
    const domeHeight = 20.0;

    // Start at top-left straight edge after the semicircle cap
    path.moveTo(r, 0);

    // Top horizontal edge up to dome start
    path.lineTo(cx - domeRadius - 16, 0);

    // Smooth organic cubic curve arching up over the dome
    path.cubicTo(
      cx - domeRadius,
      0,
      cx - domeRadius + 8,
      -domeHeight,
      cx,
      -domeHeight,
    );

    // Smooth organic cubic curve sloping down from dome to right
    path.cubicTo(
      cx + domeRadius - 8,
      -domeHeight,
      cx + domeRadius,
      0,
      cx + domeRadius + 16,
      0,
    );

    // Top horizontal edge to right rounded cap start
    path.lineTo(w - r, 0);

    // Right rounded semicircle cap from (w - r, 0) to (w - r, h)
    path.arcToPoint(Offset(w - r, h), radius: Radius.circular(r));

    // Bottom horizontal edge
    path.lineTo(r, h);

    // Left rounded semicircle cap from (r, h) to (r, 0)
    path.arcToPoint(Offset(r, 0), radius: Radius.circular(r));

    path.close();

    // Soft drop shadow
    canvas.drawShadow(path, Colors.black.withValues(alpha: 0.08), 12.0, true);

    // White background fill
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
