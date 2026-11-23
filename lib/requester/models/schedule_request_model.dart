class ScheduleRequestModel {
  static const String slotMorning = 'Morning';
  static const String slotAfternoon = 'Afternoon';
  static const String slotEvening = 'Evening';
  static const List<String> validSlots = [
    slotMorning,
    slotAfternoon,
    slotEvening,
  ];

  final String preferredDate;
  final String serviceTime;
  final bool flexibleSchedule;
  final String estimatedDuration;

  ScheduleRequestModel({
    required this.preferredDate,
    required String serviceTime,
    required this.flexibleSchedule,
    required this.estimatedDuration,
  }) : serviceTime = mapTimeToBackendSlot(serviceTime);

  /// Converts any 12-hour or 24-hour time string (e.g. '03:15 PM', '11:36 AM')
  /// or slot name to the backend enum value: 'Morning', 'Afternoon', or 'Evening'.
  static String mapTimeToBackendSlot(String timeStr) {
    final trimmed = timeStr.trim();
    if (trimmed.isEmpty) return slotMorning;

    if (validSlots.contains(trimmed)) {
      return trimmed;
    }

    // 12-hour format e.g. "03:15 PM", "3:15 pm", "11:36 AM"
    final regex12 = RegExp(r'^(\d{1,2}):(\d{2})(?::\d{2})?\s*([aApP][mM])');
    final match12 = regex12.firstMatch(trimmed);
    if (match12 != null) {
      int hour = int.tryParse(match12.group(1)!) ?? 8;
      final period = match12.group(3)!.toUpperCase();
      if (period == 'AM') {
        if (hour == 12) hour = 0;
      } else if (period == 'PM') {
        if (hour != 12) hour += 12;
      }

      if (hour < 12) {
        return slotMorning;
      } else if (hour < 17) {
        return slotAfternoon;
      } else {
        return slotEvening;
      }
    }

    // 24-hour format e.g. "15:15"
    final regex24 = RegExp(r'^(\d{1,2}):(\d{2})');
    final match24 = regex24.firstMatch(trimmed);
    if (match24 != null) {
      final hour = int.tryParse(match24.group(1)!) ?? 8;
      if (hour < 12) {
        return slotMorning;
      } else if (hour < 17) {
        return slotAfternoon;
      } else {
        return slotEvening;
      }
    }

    // Case-insensitive match on slot names
    final lower = trimmed.toLowerCase();
    if (lower.contains('morning')) return slotMorning;
    if (lower.contains('afternoon')) return slotAfternoon;
    if (lower.contains('evening') || lower.contains('night')) {
      return slotEvening;
    }

    return slotMorning;
  }

  Map<String, dynamic> toJson() {
    return {
      'preferredDate': preferredDate,
      'serviceTime': serviceTime,
      'flexibleSchedule': flexibleSchedule,
      'estimatedDuration': estimatedDuration,
    };
  }
}
