import 'package:flutter/material.dart';
import '../../requester/screens/auth/login_success_screen.dart';
import '../../requester/screens/home/requester_home_screen.dart';
import 'shared_preferences_helper.dart';

class NavigationHelper {
  static void navigateToPostLogin(BuildContext context, [bool isProvider = false]) async {
    final isDomestic = await SharedPreferencesHelper.isDomesticUser();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            LoginSuccessScreen(isDomestic: isDomestic),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
      (route) => false,
    );
  }

  static void navigateToRequesterHome(BuildContext context, {bool? isDomestic}) async {
    final domestic =
        isDomestic ?? await SharedPreferencesHelper.isDomesticUser();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => domestic
            ? const DomesticHomeScreen()
            : const ServiceRequesterHomeScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
      (route) => false,
    );
  }
}