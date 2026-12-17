import 'package:intl/intl.dart';

/// Working blocks for Amar Foods daily operations in Asia/Kolkata (IST, UTC+05:30).
enum WorkingBlock { internationalSales, lunchBreak, domesticSales, offHours }

/// Timezone and schedule utilities anchored to Asia/Kolkata (UTC+05:30).
class IstSchedule {
  static const Duration istOffset = Duration(hours: 5, minutes: 30);
  static const String timezoneName = 'Asia/Kolkata';

  static const int intlStartHour =
      10; // 10:00 AM (Morning Intl: 10:00–11:30 AM)
  static const int morningIntlEndMins = 11 * 60 + 30; // 11:30 AM
  static const int domStartHour = 11; // 11:30 AM – 1:00 PM Domestic
  static const int domStartMinute = 30;
  static const int domEndHour = 13; // 1:00 PM
  static const int lunchStartHour = 13; // 1:00 PM
  static const int lunchEndHour = 14; // 2:00 PM
  static const int afternoonIntlStartHour =
      14; // 2:00 PM – 7:00 PM Afternoon Intl
  static const int intlEndHour = 19; // 7:00 PM

  static int _toMinutes(int hour, [int minute = 0]) => hour * 60 + minute;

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
  ///
  /// Export-first schedule:
  /// - 10:00 AM – 11:30 AM IST: International Sales (SE Asia & GCC)
  /// - 11:30 AM – 1:00 PM IST: Domestic Sales (India)
  /// - 1:00 PM – 2:00 PM IST: Lunch Break (Blocked)
  /// - 2:00 PM – 7:00 PM IST: International Sales (Research, EU/UK & USA)
  static WorkingBlock blockForTime(DateTime istDateTime) {
    final mins = _toMinutes(istDateTime.hour, istDateTime.minute);
    if (mins >= _toMinutes(intlStartHour) && mins < morningIntlEndMins) {
      return WorkingBlock.internationalSales;
    }
    if (mins >= morningIntlEndMins && mins < _toMinutes(domEndHour)) {
      return WorkingBlock.domesticSales;
    }
    if (mins >= _toMinutes(lunchStartHour) && mins < _toMinutes(lunchEndHour)) {
      return WorkingBlock.lunchBreak;
    }
    if (mins >= _toMinutes(afternoonIntlStartHour) &&
        mins < _toMinutes(intlEndHour)) {
      return WorkingBlock.internationalSales;
    }
    return WorkingBlock.offHours;
  }

  /// Returns true when the given hour (24h) is within the 1:00 PM–2:00 PM Lunch Break.
  static bool isLunchHour(int hour) =>
      hour >= lunchStartHour && hour < lunchEndHour;

  /// Returns true if a scheduled task at [hour] counts toward productive work.
  static bool isProductiveHour(int hour) {
    return (hour >= intlStartHour && hour < lunchStartHour) ||
        (hour >= afternoonIntlStartHour && hour < intlEndHour);
  }

  /// Returns true if a scheduled task at [hour]:[minute] counts toward productive work.
  static bool isProductiveTime(int hour, [int minute = 0]) {
    final mins = _toMinutes(hour, minute);
    return (mins >= _toMinutes(intlStartHour) &&
            mins < _toMinutes(lunchStartHour)) ||
        (mins >= _toMinutes(afternoonIntlStartHour) &&
            mins < _toMinutes(intlEndHour));
  }

  /// Returns the allowed market type ('International' or 'Domestic') for an IST slot,
  /// or null if the slot is Lunch Break or outside core hours.
  static String? marketForHour(int hour, [int minute = 0]) {
    final mins = _toMinutes(hour, minute);
    if ((mins >= _toMinutes(intlStartHour) && mins < morningIntlEndMins) ||
        (mins >= _toMinutes(afternoonIntlStartHour) &&
            mins < _toMinutes(intlEndHour))) {
      return 'International';
    }
    if (mins >= morningIntlEndMins && mins < _toMinutes(domEndHour)) {
      return 'Domestic';
    }
    return null;
  }

  /// Validates whether a task for [marketType] can be scheduled at [hour]:[minute].
  /// Returns null when valid, or an explanatory error message when blocked.
  static String? validateTaskSlot({
    required String marketType,
    required int hour,
    required int minute,
  }) {
    if (minute < 0 || minute > 59) {
      return 'Invalid minute value.';
    }
    if (isLunchHour(hour)) {
      return '1:00 PM – 2:00 PM IST is Lunch Break and is blocked from task scheduling.';
    }
    final mins = _toMinutes(hour, minute);
    final isDom = marketType.toLowerCase().contains('dom');
    if (!isDom) {
      final inMorningIntl =
          mins >= _toMinutes(intlStartHour) && mins < morningIntlEndMins;
      final inAfternoonIntl =
          mins >= _toMinutes(afternoonIntlStartHour) &&
          mins < _toMinutes(intlEndHour);
      if (!inMorningIntl && !inAfternoonIntl) {
        return 'International Sales tasks belong to 10:00–11:30 AM IST (SE Asia/GCC) or 2:00–7:00 PM IST (Research, EU/UK & USA).';
      }
      return null;
    }
    if (mins < morningIntlEndMins || mins >= _toMinutes(domEndHour)) {
      return 'Domestic Sales tasks belong to the 11:30 AM – 1:00 PM IST block.';
    }
    return null;
  }

  /// Allowed start hours in the planner dropdown for a given [marketType].
  static List<int> allowedHoursForMarket(String marketType) {
    return marketType.toLowerCase().contains('dom')
        ? const [11, 12]
        : const [10, 11, 14, 15, 16, 17, 18];
  }

  /// Allowed start minutes for a given [marketType] and [hour].
  static List<int> allowedMinutesForSlot(String marketType, int hour) {
    final isDom = marketType.toLowerCase().contains('dom');
    if (isDom && hour == 11) return const [30, 45];
    if (!isDom && hour == 11) return const [0, 15];
    return const [0, 15, 30, 45];
  }

  /// Default starting hour for a given market type.
  static int defaultHourForMarket(String marketType) {
    return marketType.toLowerCase().contains('dom')
        ? domStartHour
        : intlStartHour;
  }

  /// Default starting minute for a given market type.
  static int defaultMinuteForMarket(String marketType) {
    return marketType.toLowerCase().contains('dom') ? domStartMinute : 0;
  }

  /// Specific timezone-aware label for the exact IST [istDateTime].
  static String blockLabelForTime(DateTime istDateTime) {
    final mins = _toMinutes(istDateTime.hour, istDateTime.minute);
    if (mins >= _toMinutes(intlStartHour) && mins < morningIntlEndMins) {
      return 'International — SE Asia & GCC (10:00 AM – 11:30 AM IST)';
    }
    if (mins >= morningIntlEndMins && mins < _toMinutes(domEndHour)) {
      return 'Domestic Sales — India (11:30 AM – 1:00 PM IST)';
    }
    if (mins >= _toMinutes(lunchStartHour) && mins < _toMinutes(lunchEndHour)) {
      return 'Lunch Break (1:00 PM – 2:00 PM IST)';
    }
    if (mins >= _toMinutes(afternoonIntlStartHour) && mins < _toMinutes(15)) {
      return 'International Prep — BigTradeData & LinkedIn (2:00 – 3:00 PM IST)';
    }
    if (mins >= _toMinutes(15) && mins < _toMinutes(17, 30)) {
      return 'International — Europe & UK (3:00 PM – 5:30 PM IST)';
    }
    if (mins >= _toMinutes(17, 30) && mins < _toMinutes(intlEndHour)) {
      return 'International — USA & Samples (5:30 PM – 7:00 PM IST)';
    }
    return 'Outside Core Sales Hours (10:00 AM – 7:00 PM IST)';
  }

  /// Exact sub-slot action guidance for the current IST minute.
  static String currentSubTaskHint(DateTime istDateTime) {
    final mins = _toMinutes(istDateTime.hour, istDateTime.minute);
    if (mins >= _toMinutes(10, 0) && mins < _toMinutes(10, 25)) {
      return 'Now (10:00–10:25): Reply to overnight WhatsApp/Email inquiries + Asia/GCC sample checks';
    }
    if (mins >= _toMinutes(10, 25) && mins < _toMinutes(10, 55)) {
      return 'Now (10:25–10:55): Clear 100% Due Follow-Ups for Indonesia, Malaysia, Vietnam, UAE & Saudi';
    }
    if (mins >= _toMinutes(10, 55) && mins < _toMinutes(11, 30)) {
      return 'Now (10:55–11:30): New outreach (5–7 emails + 5 LinkedIn) • AF-10/06/09 Garlic, AF-05/01 Onion, AF-44 Birista';
    }
    if (mins >= _toMinutes(11, 30) && mins < _toMinutes(12, 0)) {
      return 'Now (11:30–12:00): Domestic WhatsApp/Email inquiries + India sample follow-ups (5 Checks)';
    }
    if (mins >= _toMinutes(12, 0) && mins < _toMinutes(13, 0)) {
      return 'Now (12:00–1:00): 8–10 Domestic calls, pending quotes & Activity Log updates';
    }
    if (mins >= _toMinutes(13, 0) && mins < _toMinutes(14, 0)) {
      return 'Lunch Break (1:00–2:00): Blocked — recharge for afternoon Europe/UK & Americas blocks';
    }
    if (mins >= _toMinutes(14, 0) && mins < _toMinutes(14, 30)) {
      return 'Now (2:00–2:30): BigTradeData — pull 8–10 active India-importing buyers for this week';
    }
    if (mins >= _toMinutes(14, 30) && mins < _toMinutes(15, 0)) {
      return 'Now (2:30–3:00): LinkedIn Premium — add 10–15 decision-makers (+ Add Person) + 10 invites';
    }
    if (mins >= _toMinutes(15, 0) && mins < _toMinutes(15, 30)) {
      return 'Now (3:00–3:30): Germany/Netherlands/UK Email & WhatsApp inquiries + COAs + EU/UK sample follow-ups';
    }
    if (mins >= _toMinutes(15, 30) && mins < _toMinutes(16, 15)) {
      return 'Now (3:30–4:15): Clear 100% Due Follow-Ups for Germany, Netherlands & United Kingdom';
    }
    if (mins >= _toMinutes(16, 15) && mins < _toMinutes(17, 30)) {
      return 'Now (4:15–5:30): New EU/UK outreach (5–8 emails + 5–8 LinkedIn) • AF-01/03/05 Onion, AF-45 Toasted, AF-44 Birista';
    }
    if (mins >= _toMinutes(17, 30) && mins < _toMinutes(18, 15)) {
      return 'Now (5:30–6:15): United States & Brazil due follow-ups + 5–6 new emails (Kosher + ISO 22000)';
    }
    if (mins >= _toMinutes(18, 15) && mins < _toMinutes(18, 45)) {
      return 'Now (6:15–6:45): Final WhatsApp/Email inquiry sweep + qualified Sample dispatch & AWBs';
    }
    if (mins >= _toMinutes(18, 45) && mins < _toMinutes(19, 0)) {
      return 'Now (6:45–7:00): CRM hygiene — ensure 0 leads touched today lack a Next Follow-Up Date';
    }
    return '10:00–11:30 SE Asia/GCC • 11:30–1:00 Domestic • 2:00–3:00 Research • 3:00–5:30 EU/UK • 5:30–7:00 USA/Samples';
  }

  /// Human-readable label for a [WorkingBlock].
  static String blockLabel(WorkingBlock block) {
    switch (block) {
      case WorkingBlock.internationalSales:
        return 'International Sales (10:00–11:30 AM & 2:00–7:00 PM IST)';
      case WorkingBlock.lunchBreak:
        return 'Lunch Break (1:00 PM – 2:00 PM IST)';
      case WorkingBlock.domesticSales:
        return 'Domestic Sales (11:30 AM – 1:00 PM IST)';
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
