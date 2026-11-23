import 'package:intl/intl.dart';

/// Centralized utility for handling date, time, timezone conversions,
/// notification scheduling triggers, and display formatting across Fixora.
class ScheduleTimeHelper {
  static const String defaultDateFormat = 'dd MMM yyyy';
  static const String detailedDateFormat = 'EEE, dd MMM yyyy';

  /// Parses any time representation (12-hour "09:00 AM", 24-hour "09:00",
  /// or ISO string) into standard 12-hour format "hh:mm a" (e.g. "09:00 AM", "11:30 AM").
  static String formatTime12h(dynamic timeOrDateTime) {
    if (timeOrDateTime == null) return '09:00 AM';

    if (timeOrDateTime is DateTime) {
      final hour12 = timeOrDateTime.hour % 12 == 0 ? 12 : timeOrDateTime.hour % 12;
      final hourStr = hour12.toString().padLeft(2, '0');
      final minStr = timeOrDateTime.minute.toString().padLeft(2, '0');
      final period = timeOrDateTime.hour >= 12 ? 'PM' : 'AM';
      return '$hourStr:$minStr $period';
    }

    final raw = timeOrDateTime.toString().trim();
    if (raw.isEmpty) return '09:00 AM';

    // Already 12-hour format (e.g. "9:00 AM", "09:00 AM", "11:30 am")
    final match12 = RegExp(r'^(\d{1,2}):(\d{2})(?::\d{2})?\s*([aApP][mM])$').firstMatch(raw);
    if (match12 != null) {
      final h = int.tryParse(match12.group(1)!) ?? 9;
      final m = match12.group(2) ?? '00';
      final period = match12.group(3)!.toUpperCase();
      return '${h.toString().padLeft(2, '0')}:$m $period';
    }

    // 24-hour format (e.g. "09:00", "11:30", "14:30", "21:00")
    final match24 = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(raw);
    if (match24 != null) {
      int h = int.tryParse(match24.group(1)!) ?? 9;
      final m = match24.group(2) ?? '00';
      final period = h >= 12 ? 'PM' : 'AM';
      if (h > 12) {
        h -= 12;
      } else if (h == 0) {
        h = 12;
      }
      return '${h.toString().padLeft(2, '0')}:$m $period';
    }

    // Named slot support
    final lower = raw.toLowerCase();
    if (lower.contains('morning')) return '09:00 AM';
    if (lower.contains('afternoon')) return '01:00 PM';
    if (lower.contains('evening') || lower.contains('night')) return '06:00 PM';

    return raw;
  }

  /// Formats time into strict 24-hour format "HH:mm" (e.g. "09:00", "11:30", "14:30")
  static String formatTime24h(dynamic timeOrDateTime) {
    if (timeOrDateTime == null) return '09:00';

    if (timeOrDateTime is DateTime) {
      final hourStr = timeOrDateTime.hour.toString().padLeft(2, '0');
      final minStr = timeOrDateTime.minute.toString().padLeft(2, '0');
      return '$hourStr:$minStr';
    }

    final raw = timeOrDateTime.toString().trim();
    if (raw.isEmpty) return '09:00';

    // 12-hour format e.g. "09:00 AM", "11:30 AM", "02:30 PM"
    final match12 = RegExp(r'^(\d{1,2}):(\d{2})(?::\d{2})?\s*([aApP][mM])').firstMatch(raw);
    if (match12 != null) {
      int h = int.tryParse(match12.group(1)!) ?? 9;
      final m = match12.group(2) ?? '00';
      final period = match12.group(3)!.toUpperCase();
      if (period == 'PM' && h != 12) {
        h += 12;
      } else if (period == 'AM' && h == 12) {
        h = 0;
      }
      return '${h.toString().padLeft(2, '0')}:$m';
    }

    // 24-hour format e.g. "9:00" -> "09:00"
    final match24 = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(raw);
    if (match24 != null) {
      final h = int.tryParse(match24.group(1)!) ?? 9;
      final m = match24.group(2) ?? '00';
      return '${h.toString().padLeft(2, '0')}:$m';
    }

    return raw;
  }

  /// Safely parses date inputs without unintentional midnight day shifts.
  /// If the string is a date-only (e.g. "2026-11-12" or "2026-11-12T00:00:00.000Z"),
  /// preserves the exact calendar date (2026-11-12) regardless of local device timezone offset.
  /// If the string is a full UTC ISO timestamp with non-zero time (e.g. "2026-11-12T09:00:00.000Z"),
  /// converts to the device's local timezone.
  static DateTime? parseDate(dynamic dateValue) {
    if (dateValue == null) return null;
    if (dateValue is DateTime) return dateValue;

    final raw = dateValue.toString().trim();
    if (raw.isEmpty) return null;

    // Check for date-only pattern YYYY-MM-DD
    final dateOnlyMatch = RegExp(r'^(\d{4})-(\d{2})-(\d{2})(?:[T\s]00:00(?::00(?:\.000)?)?(?:Z)?)?$').firstMatch(raw);
    if (dateOnlyMatch != null) {
      final y = int.tryParse(dateOnlyMatch.group(1)!) ?? 2026;
      final m = int.tryParse(dateOnlyMatch.group(2)!) ?? 1;
      final d = int.tryParse(dateOnlyMatch.group(3)!) ?? 1;
      return DateTime(y, m, d);
    }

    // Try standard DateTime parse
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return null;

    // If UTC with actual time, convert to local
    if (parsed.isUtc) {
      return parsed.toLocal();
    }
    return parsed;
  }

  /// Formats date into human-readable string (default: "dd MMM yyyy", e.g. "12 Nov 2026")
  static String formatDate(DateTime? date, {String? pattern}) {
    if (date == null) return '';
    try {
      final p = pattern ?? defaultDateFormat;
      return DateFormat(p).format(date);
    } catch (_) {
      final y = date.year.toString().padLeft(4, '0');
      final m = date.month.toString().padLeft(2, '0');
      final d = date.day.toString().padLeft(2, '0');
      return '$y-$m-$d';
    }
  }

  /// Parses date and time components into a single coherent local DateTime instant.
  /// Correctly handles:
  /// - Full ISO string in [dateValue] (extracts both date and time)
  /// - Separate date and time strings
  /// - Date boundary crossing (midnight rollover)
  static DateTime parseScheduledDateTime(dynamic dateValue, dynamic timeValue) {
    DateTime baseDate = DateTime.now();

    if (dateValue != null) {
      final parsed = parseDate(dateValue);
      if (parsed != null) {
        baseDate = parsed;
      }
    }

    int hour = 9;
    int minute = 0;

    // Extract time from timeValue if present
    if (timeValue != null && timeValue.toString().trim().isNotEmpty) {
      final time24 = formatTime24h(timeValue);
      final parts = time24.split(':');
      if (parts.length >= 2) {
        hour = int.tryParse(parts[0]) ?? 9;
        minute = int.tryParse(parts[1]) ?? 0;
      }
    } else if (dateValue != null && dateValue.toString().contains('T')) {
      // Extract time from dateValue ISO string if no separate timeValue
      final parsed = DateTime.tryParse(dateValue.toString());
      if (parsed != null) {
        final local = parsed.isUtc ? parsed.toLocal() : parsed;
        hour = local.hour;
        minute = local.minute;
      }
    }

    return DateTime(baseDate.year, baseDate.month, baseDate.day, hour, minute);
  }

  /// Calculates the exact trigger timestamp for a notification.
  /// Given scheduled date and time, and a lead time duration (e.g. 2 hours before job):
  /// - Accurately subtracts [leadTime]
  /// - Safely handles midnight crossing (e.g. 1:00 AM job with 2h lead time triggers at 11:00 PM previous day)
  static DateTime calculateTriggerTimestamp({
    required DateTime scheduledDate,
    required String scheduledTime,
    Duration leadTime = Duration.zero,
  }) {
    final scheduledInstant = parseScheduledDateTime(scheduledDate, scheduledTime);
    return scheduledInstant.subtract(leadTime);
  }

  /// Returns user-friendly schedule text (e.g. "Tomorrow at 9:00 AM", "Today at 11:30 AM", or "12 Nov at 9:00 AM")
  static String formatDisplaySchedule({
    DateTime? date,
    String? time,
    DateTime? referenceNow,
  }) {
    if (date == null && (time == null || time.isEmpty)) {
      return 'Schedule Pending';
    }

    final effectiveDate = date ?? DateTime.now();
    final effectiveTime = formatTime12h(time);
    final now = referenceNow ?? DateTime.now();

    final today = DateTime(now.year, now.month, now.day);
    final targetDay = DateTime(effectiveDate.year, effectiveDate.month, effectiveDate.day);
    final diffDays = targetDay.difference(today).inDays;

    if (diffDays == 0) {
      return 'Today at $effectiveTime';
    } else if (diffDays == 1) {
      return 'Tomorrow at $effectiveTime';
    } else if (diffDays == -1) {
      return 'Yesterday at $effectiveTime';
    } else {
      final dateStr = DateFormat('dd MMM').format(effectiveDate);
      return '$dateStr at $effectiveTime';
    }
  }

  /// Converts UTC DateTime to local DateTime
  static DateTime utcToLocal(DateTime utcDateTime) {
    if (utcDateTime.isUtc) {
      return utcDateTime.toLocal();
    }
    return DateTime.utc(
      utcDateTime.year,
      utcDateTime.month,
      utcDateTime.day,
      utcDateTime.hour,
      utcDateTime.minute,
      utcDateTime.second,
      utcDateTime.millisecond,
    ).toLocal();
  }

  /// Converts local DateTime to UTC DateTime
  static DateTime localToUtc(DateTime localDateTime) {
    return localDateTime.toUtc();
  }

  /// Formats a local DateTime into UTC ISO 8601 string for backend storage
  static String formatIsoUtc(DateTime localDateTime) {
    return localDateTime.toUtc().toIso8601String();
  }

  /// Parses an ISO 8601 UTC string into a local DateTime
  static DateTime parseUtcIsoToLocal(String isoString) {
    final parsed = DateTime.parse(isoString);
    return parsed.isUtc ? parsed.toLocal() : parsed;
  }
}
