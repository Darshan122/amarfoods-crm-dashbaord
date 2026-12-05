import 'package:flutter_test/flutter_test.dart';
import 'package:buyer_crm_app/utils/ist_schedule.dart';

void main() {
  group('IstSchedule (Asia/Kolkata) Tests', () {
    test('Converts UTC time accurately to Asia/Kolkata (+05:30)', () {
      // 05:00 UTC == 10:30 AM IST -> International Sales
      final utcMorning = DateTime.utc(2026, 12, 5, 5, 0);
      final istMorning = IstSchedule.nowIst(utcMorning);
      expect(istMorning.hour, 10);
      expect(istMorning.minute, 30);
      expect(
        IstSchedule.blockForTime(istMorning),
        WorkingBlock.internationalSales,
      );

      // 08:00 UTC == 1:30 PM IST -> Lunch Break
      final utcLunch = DateTime.utc(2026, 12, 5, 8, 0);
      final istLunch = IstSchedule.nowIst(utcLunch);
      expect(istLunch.hour, 13);
      expect(istLunch.minute, 30);
      expect(IstSchedule.blockForTime(istLunch), WorkingBlock.lunchBreak);

      // 10:00 UTC == 3:30 PM IST -> Domestic Sales
      final utcAfternoon = DateTime.utc(2026, 12, 5, 10, 0);
      final istAfternoon = IstSchedule.nowIst(utcAfternoon);
      expect(istAfternoon.hour, 15);
      expect(istAfternoon.minute, 30);
      expect(
        IstSchedule.blockForTime(istAfternoon),
        WorkingBlock.domesticSales,
      );
    });

    test(
      'Lunch break 1:00 PM - 2:00 PM is blocked from tasks and excluded from productive work',
      () {
        expect(IstSchedule.isLunchHour(13), isTrue);
        expect(IstSchedule.isProductiveHour(13), isFalse);

        expect(
          IstSchedule.validateTaskSlot(
            marketType: 'International',
            hour: 13,
            minute: 0,
          ),
          isNotNull,
        );
        expect(
          IstSchedule.validateTaskSlot(
            marketType: 'Domestic',
            hour: 13,
            minute: 30,
          ),
          isNotNull,
        );

        final productiveMins = IstSchedule.calculateProductiveMinutes([
          (hour: 10, durationMinutes: 60),
          (hour: 13, durationMinutes: 60), // lunch must be excluded
          (hour: 15, durationMinutes: 45),
        ]);
        expect(productiveMins, 105);
      },
    );

    test(
      'International belongs to 10 AM - 1 PM and Domestic belongs to 2 PM - 7 PM',
      () {
        expect(
          IstSchedule.validateTaskSlot(
            marketType: 'International',
            hour: 10,
            minute: 0,
          ),
          isNull,
        );
        expect(
          IstSchedule.validateTaskSlot(
            marketType: 'International',
            hour: 12,
            minute: 45,
          ),
          isNull,
        );
        expect(
          IstSchedule.validateTaskSlot(
            marketType: 'International',
            hour: 14,
            minute: 0,
          ),
          isNotNull,
        );

        expect(
          IstSchedule.validateTaskSlot(
            marketType: 'Domestic',
            hour: 14,
            minute: 0,
          ),
          isNull,
        );
        expect(
          IstSchedule.validateTaskSlot(
            marketType: 'Domestic',
            hour: 18,
            minute: 30,
          ),
          isNull,
        );
        expect(
          IstSchedule.validateTaskSlot(
            marketType: 'Domestic',
            hour: 11,
            minute: 0,
          ),
          isNotNull,
        );
      },
    );
  });
}
