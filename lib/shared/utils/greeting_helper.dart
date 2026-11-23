import 'package:easy_localization/easy_localization.dart';

class GreetingHelper {
  /// Returns a greeting string based on the current local time.
  static String getGreeting() {
    final hour = DateTime.now().hour;

    if (hour >= 5 && hour < 12) {
      return '${'good_morning'.tr()} 👋';
    } else if (hour >= 12 && hour < 17) {
      return '${'good_afternoon'.tr()} 👋';
    } else if (hour >= 17 && hour < 21) {
      return '${'good_evening'.tr()} 👋';
    } else {
      return '${'good_night'.tr()} 👋';
    }
  }
}
