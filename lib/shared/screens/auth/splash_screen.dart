import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_strings.dart';
import '../../../requester/screens/auth/login_screen.dart';
import '../../../requester/screens/home/requester_home_screen.dart';
import '../onboarding/onboarding_screen.dart';
import '../../utils/shared_preferences_helper.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkAuthStatus();
  }

  Future<void> _checkAuthStatus() async {
    await Future.delayed(const Duration(seconds: 3));
    final token = await SharedPreferencesHelper.getToken();
    final isLoggedIn = await SharedPreferencesHelper.isLoggedIn();
    final hasCompletedOnboarding = await SharedPreferencesHelper.getOnboardingCompleted();
    
    if (!mounted) return;

    if ((token != null && token.isNotEmpty) || isLoggedIn) {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) => 
            const ServiceRequesterHomeScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: const Duration(milliseconds: 800),
        ),
      );
    } else if (hasCompletedOnboarding) {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) => const LoginScreen(isProvider: false),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: const Duration(milliseconds: 800),
        ),
      );
    } else {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) => const OnboardingScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: const Duration(milliseconds: 800),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Center(
        child: Text(
          AppStrings.appName,
          style: GoogleFonts.poppins(
            color: AppColors.accent,
            fontSize: 48,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.5,
          ),
        ).animate().fadeIn(duration: 800.ms).scale(
              duration: 800.ms,
              begin: const Offset(0.8, 0.8),
              curve: Curves.easeOutBack,
            ),
      ),
    );
  }
}
