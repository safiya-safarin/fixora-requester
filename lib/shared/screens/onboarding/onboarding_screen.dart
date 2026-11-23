import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../constants/app_colors.dart';
import '../../utils/responsive_helper.dart';
import '../../utils/shared_preferences_helper.dart';
import '../../../requester/screens/auth/login_screen.dart';

class OnboardingScreen extends StatefulWidget {
  /// Duration between automatic page advances.
  /// Defaults to 10 seconds in production; injectable for fast tests.
  final Duration autoAdvanceDuration;

  /// Duration of the PageController animation.
  /// Defaults to approximately 500ms as requested.
  final Duration animationDuration;

  const OnboardingScreen({
    super.key,
    this.autoAdvanceDuration = const Duration(seconds: 10),
    this.animationDuration = const Duration(milliseconds: 500),
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with WidgetsBindingObserver {
  final PageController _pageController = PageController();

  /// Tracks the currently displayed page index for indicator sync.
  int _currentPage = 0;

  /// Single periodic timer — never more than one active at once.
  Timer? _autoTimer;

  // Visual Theme Constants using official AppColors.primary
  static const Color kDarkTealBg = Color(0xFF031413);
  static const Color kButtonBg = Color(0xFF04211E);
  static const Color kInactiveIndicator = Color(0xFF1E3A37);

  final List<_OnboardingItem> _pages = const [
    _OnboardingItem(
      imagePath: 'assets/images/onboarding/onboarding_network.jpg',
      whiteTitle: 'Every Service.\n',
      highlightedTitle: 'One Connected\nNetwork.',
      description: 'Empowering service providers to manage, connect and grow.',
    ),
    _OnboardingItem(
      imagePath: 'assets/images/onboarding/onboarding_projects.jpg',
      whiteTitle: 'Get More Quality\n',
      highlightedTitle: 'Projects.',
      description:
          'Discover new opportunities, receive RFQs and connect with trusted businesses.',
    ),
    _OnboardingItem(
      imagePath: 'assets/images/onboarding/onboarding_team.jpg',
      whiteTitle: 'Manage.\nDeliver.\n',
      highlightedTitle: 'Grow.',
      description:
          'Organise your team, track projects and manage payments in one place.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startAutoTimer();
  }

  // ── Lifecycle ─────────────────────────────────────────────────────────────

  /// Pause auto-advance when the app goes to the background;
  /// resume it when the app returns to the foreground.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.hidden) {
      _cancelAutoTimer();
    } else if (state == AppLifecycleState.resumed) {
      _startAutoTimer();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cancelAutoTimer();
    _pageController.dispose();
    super.dispose();
  }

  // ── Auto-advance timer ─────────────────────────────────────────────────────

  /// Cancels any running timer then starts a fresh periodic one.
  void _startAutoTimer() {
    _cancelAutoTimer();
    _autoTimer = Timer.periodic(widget.autoAdvanceDuration, (_) {
      if (!mounted) return;
      _advanceToNextPage();
    });
  }

  void _cancelAutoTimer() {
    _autoTimer?.cancel();
    _autoTimer = null;
  }

  /// Advances to the next page, looping Page 3 → Page 1.
  void _advanceToNextPage() {
    if (!mounted || !_pageController.hasClients) return;
    final next = (_currentPage + 1) % _pages.length;
    _pageController.animateToPage(
      next,
      duration: widget.animationDuration,
      curve: Curves.easeInOut,
    );
  }

  /// Called whenever the user manually swipes — resets the timer so the
  /// next automatic advance is a full interval from the new page.
  void _onPageChanged(int page) {
    if (!mounted) return;
    setState(() => _currentPage = page);
    _startAutoTimer(); // reset the 10-second countdown
  }

  Future<void> _finishOnboarding() async {
    await SharedPreferencesHelper.setOnboardingCompleted(true);
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen(isProvider: false)),
      (route) => false,
    );
  }

  Future<void> _navigateToLogin() async {
    await SharedPreferencesHelper.setOnboardingCompleted(true);
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen(isProvider: false)),
      (route) => false,
    );
  }

  /// Navigates to [page] when a user taps a dot indicator, and resets the
  /// auto-advance timer so the new page gets a full interval.
  void _goToPage(int page) {
    _startAutoTimer(); // reset before animating so there is no overlap
    _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kDarkTealBg,
      body: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification is ScrollStartNotification) {
            if (notification.dragDetails != null) {
              // User started a manual drag — cancel timer so it doesn't auto-advance mid-swipe
              _cancelAutoTimer();
            }
          } else if (notification is ScrollEndNotification) {
            // Drag ended; ensure timer is running for the settled page
            if (_autoTimer == null && mounted) {
              _startAutoTimer();
            }
          }
          return false;
        },
        child: PageView.builder(
          controller: _pageController,
          physics: const BouncingScrollPhysics(),
          itemCount: _pages.length,
          onPageChanged: _onPageChanged,
          itemBuilder: (context, index) {
            return _buildOnboardingPage(context, index, _pages[index]);
          },
        ),
      ),
    );
  }

  Widget _buildOnboardingPage(
    BuildContext context,
    int index,
    _OnboardingItem item,
  ) {
    final size = MediaQuery.of(context).size;
    final isShort =
        ResponsiveHelper.isShortScreen(context) || size.height < 660;
    final isNarrow = size.width < 360;

    final double titleFontSize = isShort ? 25.0 : (isNarrow ? 28.0 : 33.0);
    final double descFontSize = isShort ? 12.0 : 13.5;
    final bool isLastPage = index == _pages.length - 1;

    return Stack(
      fit: StackFit.expand,
      children: [
        // 1. Full-screen cinematic photograph with fallback
        Image.asset(
          item.imagePath,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          errorBuilder: (context, error, stackTrace) {
            return Container(
              color: kDarkTealBg,
              child: const Center(
                child: Icon(
                  Icons.engineering,
                  size: 64,
                  color: Color(0xFF14B8A6),
                ),
              ),
            );
          },
        ),

        // 2. Cinematic dark gradient overlay for deep teal/black atmosphere and text readability
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withValues(alpha: 0.35),
                Colors.transparent,
                const Color(0xFF021715).withValues(alpha: 0.45),
                const Color(0xFF021413).withValues(alpha: 0.88),
                const Color(0xFF02100F),
              ],
              stops: const [0.0, 0.22, 0.50, 0.76, 1.0],
            ),
          ),
        ),

        // 3. Top-Right "skip" capsule action
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  GestureDetector(
                    key: const Key('onboarding_skip_button'),
                    onTap: _finishOnboarding,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.35),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        'skip',
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // 4. Bottom Typography, Indicators, and Actions
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(24, 0, 24, isShort ? 12 : 20),
              child: ResponsiveHelper.constrainedCentered(
                maxWidth: 480,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: isLastPage
                      ? CrossAxisAlignment.center
                      : CrossAxisAlignment.start,
                  children: [
                    // Dynamic Title with lime-green highlight
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: item.whiteTitle,
                              style: GoogleFonts.poppins(
                                fontSize: titleFontSize,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                height: 1.15,
                              ),
                            ),
                            TextSpan(
                              text: item.highlightedTitle,
                              style: GoogleFonts.poppins(
                                fontSize: titleFontSize,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                                height: 1.15,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Subtitle / Description
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        item.description,
                        style: GoogleFonts.poppins(
                          fontSize: descFontSize,
                          fontWeight: FontWeight.w400,
                          color: Colors.white.withValues(alpha: 0.85),
                          height: 1.45,
                        ),
                      ),
                    ),
                    SizedBox(height: isShort ? 16 : 24),

                    // Three horizontal rounded bar indicators — driven by
                    // _currentPage so they stay in sync during auto-advance.
                    _buildPageIndicators(_currentPage),

                    // Page 3 Action Controls
                    if (isLastPage) ...[
                      SizedBox(height: isShort ? 18 : 26),
                      // Outlined Teal Get Started Button
                      GestureDetector(
                        key: const Key('onboarding_get_started_button'),
                        onTap: _finishOnboarding,
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          width: double.infinity,
                          height: isShort ? 48 : 54,
                          decoration: BoxDecoration(
                            color: kButtonBg,
                            borderRadius: BorderRadius.circular(27),
                            border: Border.all(
                              color: AppColors.primary,
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.35),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              'get_started'.tr().isNotEmpty
                                  ? 'get_started'.tr()
                                  : 'Get Started',
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Sign In navigation link
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            'already_have_an_account'.tr().isNotEmpty
                                ? 'already_have_an_account'.tr()
                                : 'Already have an account? ',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              color: Colors.white.withValues(alpha: 0.82),
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                          GestureDetector(
                            key: const Key('onboarding_sign_in_link'),
                            onTap: _navigateToLogin,
                            behavior: HitTestBehavior.opaque,
                            child: Text(
                              'sign_in'.tr().isNotEmpty
                                  ? 'sign_in'.tr()
                                  : 'Sign In',
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600,
                                decoration: TextDecoration.underline,
                                decorationColor: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                    ] else ...[
                      SizedBox(height: isShort ? 14 : 30),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPageIndicators(int pageIndex) {
    const double indicatorHeight = 6.0;
    const double activePillWidth = 26.0;
    const double inactiveDotWidth = 6.0;

    return SizedBox(
      width: double.infinity,
      child: Center(
        child: Row(
          key: const Key('onboarding_page_indicators'),
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(3, (i) {
            final bool isActive = i == pageIndex;
            return GestureDetector(
              onTap: () => _goToPage(i),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOut,
                margin: const EdgeInsets.symmetric(horizontal: 4.0),
                width: isActive ? activePillWidth : inactiveDotWidth,
                height: indicatorHeight,
                decoration: BoxDecoration(
                  color: isActive ? AppColors.primary : kInactiveIndicator,
                  borderRadius: BorderRadius.circular(indicatorHeight / 2),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _OnboardingItem {
  final String imagePath;
  final String whiteTitle;
  final String highlightedTitle;
  final String description;

  const _OnboardingItem({
    required this.imagePath,
    required this.whiteTitle,
    required this.highlightedTitle,
    required this.description,
  });
}

/// Backward compatibility widget if referenced by existing modules
class OnboardingPage extends StatelessWidget {
  final String imagePath;
  final String title;
  final String subtitle;

  const OnboardingPage({
    super.key,
    required this.imagePath,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          imagePath,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
        ),
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.transparent,
                Colors.black.withValues(alpha: 0.85),
              ],
            ),
          ),
        ),
        Positioned(
          left: 24,
          right: 24,
          bottom: 40,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                subtitle,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: Colors.white.withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
