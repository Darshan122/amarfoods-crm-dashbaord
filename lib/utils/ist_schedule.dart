import 'package:intl/intl.dart';

/// Working blocks for Amar Foods daily operations in Asia/Kolkata (IST, UTC+05:30).
enum WorkingBlock { internationalSales, lunchBreak, domesticSales, offHours }

/// Timezone and schedule utilities anchored to Asia/Kolkata (UTC+05:30).
class IstSchedule {
  static const Duration istOffset = Duration(hours: 5, minutes: 30);
  static const String timezoneName = 'Asia/Kolkata';

  static const int intlStartHour = 10; // 10:00 AM
  static const int intlEndHour = 13; // 1:00 PM
  static const int lunchStartHour = 13; // 1:00 PM
  static const int lunchEndHour = 14; // 2:00 PM
  static const int domStartHour = 14; // 2:00 PM
  static const int domEndHour = 19; // 7:00 PM

  /// Returns current wall-clock time in Asia/Kolkata regardless of device timezone.
  static DateTime nowIst([DateTime? referenceUtc]) {
    final utc = (referenceUtc ?? DateTime.now()).toUtc();
    return utc.add(istOffset);
  }

  /// Returns midnight date-only DateTime in Asia/Kolkata.
  static DateTime todayIst([DateTime? referenceUtc]) {
    final ist = nowIst(referenceUtc);
    return DateTime(ist.year, ist.month, ist.day);
  }

  /// Formats an IST date as `yyyy-MM-dd`.
  static String todayKey([DateTime? referenceUtc]) {
    return DateFormat('yyyy-MM-dd').format(todayIst(referenceUtc));
  }

  /// Determines which schedule block a given IST [dateTime] falls into.
  static WorkingBlock blockForTime(DateTime istDateTime) {
    final hour = istDateTime.hour;
    if (hour >= intlStartHour && hour < intlEndHour) {
      return WorkingBlock.internationalSales;
    }
    if (hour >= lunchStartHour && hour < lunchEndHour) {
      return WorkingBlock.lunchBreak;
    }
    if (hour >= domStartHour && hour < domEndHour) {
      return WorkingBlock.domesticSales;
    }
    return WorkingBlock.offHours;
  }

  /// Returns true when the given hour (24h) is within the 1:00 PM–2:00 PM Lunch Break.
  static bool isLunchHour(int hour) =>
      hour >= lunchStartHour && hour < lunchEndHour;

  /// Returns true if a scheduled task at [hour] counts toward productive work.
  static bool isProductiveHour(int hour) {
    return (hour >= intlStartHour && hour < intlEndHour) ||
        (hour >= domStartHour && hour < domEndHour);
  }

  /// Returns the allowed market type ('International' or 'Domestic') for a productive hour,
  /// or null if the hour is Lunch Break or outside core blocks.
  static String? marketForHour(int hour) {
    if (hour >= intlStartHour && hour < intlEndHour) return 'International';
    if (hour >= domStartHour && hour < domEndHour) return 'Domestic';
    return null;
  }

  /// Validates whether a task for [marketType] can be scheduled at [hour]:[minute].
  /// Returns null when valid, or an explanatory error message when blocked.
  static String? validateTaskSlot({
    required String marketType,
    required int hour,
    required int minute,
  }) {
    if (isLunchHour(hour)) {
      return '1:00 PM – 2:00 PM IST is Lunch Break and is blocked from task scheduling.';
    }
    final isDom = marketType.toLowerCase().contains('dom');
    if (!isDom && (hour < intlStartHour || hour >= intlEndHour)) {
      return 'International Sales tasks belong to the 10:00 AM – 1:00 PM IST block.';
    }
    if (isDom && (hour < domStartHour || hour >= domEndHour)) {
      return 'Domestic Sales tasks belong to the 2:00 PM – 7:00 PM IST block.';
    }
    if (minute < 0 || minute > 59) {
      return 'Invalid minute value.';
    }
    return null;
  }

  /// Default starting hour for a given market type.
  static int defaultHourForMarket(String marketType) {
    return marketType.toLowerCase().contains('dom')
        ? domStartHour
        : intlStartHour;
  }

  /// Human-readable label for a [WorkingBlock].
  static String blockLabel(WorkingBlock block) {
    switch (block) {
      case WorkingBlock.internationalSales:
        return 'International Sales (10:00 AM – 1:00 PM IST)';
      case WorkingBlock.lunchBreak:
        return 'Lunch Break (1:00 PM – 2:00 PM IST)';
      case WorkingBlock.domesticSales:
        return 'Domestic Sales (2:00 PM – 7:00 PM IST)';
      case WorkingBlock.offHours:
        return 'Outside Core Sales Hours (10:00 AM – 7:00 PM IST)';
    }
  }

  /// Formats 24h [hour] and [minute] as `hh:mm a`.
  static String formatSlotTime(int hour, int minute) {
    final dt = DateTime(2026, 1, 1, hour, minute);
    return DateFormat('hh:mm a').format(dt);
  }

  /// Total productive minutes for a list of hours (lunch hours always contribute 0).
  static int calculateProductiveMinutes(
    Iterable<({int hour, int durationMinutes})> entries,
  ) {
    int total = 0;
    for (final entry in entries) {
      if (isProductiveHour(entry.hour)) {
        total += entry.durationMinutes;
      }
    }
    return total;
  }
}
