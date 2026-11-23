import 'package:flutter/material.dart';

/// Centralized responsive design utilities and breakpoints for Fixora.
///
/// Supports:
/// - Small phones (<= 320px width)
/// - Standard phones (360px - 430px width)
/// - Large phones & phablets (430px - 600px width)
/// - Tablets & large screens (>= 600px width)
/// - Landscape orientation & small heights
class ResponsiveHelper {
  ResponsiveHelper._();

  // Breakpoints
  static const double kSmallMobileWidth = 360.0;
  static const double kTabletBreakpoint = 600.0;
  static const double kDesktopBreakpoint = 1024.0;

  // Maximum content widths for readability & tablet layout elegance
  static const double kMaxContentWidth = 680.0;
  static const double kMaxFormWidth = 560.0;
  static const double kMaxDialogWidth = 460.0;
  static const double kMaxCardWidth = 720.0;

  /// Check if the current screen width is small (<= 340px)
  static bool isSmallMobile(BuildContext context) {
    return MediaQuery.sizeOf(context).width <= 340.0;
  }

  /// Check if the device is tablet or larger (width >= 600px)
  static bool isTablet(BuildContext context) {
    return MediaQuery.sizeOf(context).width >= kTabletBreakpoint;
  }

  /// Check if device is in landscape orientation
  static bool isLandscape(BuildContext context) {
    return MediaQuery.orientationOf(context) == Orientation.landscape;
  }

  /// Check if screen height is constrained (e.g., landscape or small phone)
  static bool isShortScreen(BuildContext context) {
    return MediaQuery.sizeOf(context).height < 600.0;
  }

  /// Returns responsive horizontal padding based on screen width
  static EdgeInsets responsiveHorizontalPadding(
    BuildContext context, {
    double mobile = 16.0,
    double tablet = 32.0,
  }) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= kTabletBreakpoint) {
      return EdgeInsets.symmetric(horizontal: tablet);
    }
    if (width <= 340) {
      return EdgeInsets.symmetric(horizontal: mobile > 12 ? 12.0 : mobile);
    }
    return EdgeInsets.symmetric(horizontal: mobile);
  }

  /// Wraps content with a max-width constraint and centers it on wide screens.
  static Widget constrainedCentered({
    required Widget child,
    double maxWidth = kMaxContentWidth,
    AlignmentGeometry alignment = Alignment.topCenter,
  }) {
    return Align(
      alignment: alignment,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }

  /// Bottom inset clearance for floating / fixed bottom navigation bars.
  /// Ensures scrollable content is not obscured by bottom navigation bars.
  static const double kBottomNavClearance = 100.0;
}
