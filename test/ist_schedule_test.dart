import 'package:flutter_test/flutter_test.dart';
import 'package:buyer_crm_app/utils/ist_schedule.dart';

void main() {
  group('IstSchedule (Asia/Kolkata) Tests', () {
    test('Converts UTC time accurately to Asia/Kolkata (+05:30)', () {
      // 05:00 UTC == 10:30 AM IST -> International Sales (SE Asia & GCC)
      final utcMorning = DateTime.utc(2026, 12, 5, 5, 0);
      final istMorning = IstSchedule.nowIst(utcMorning);
      expect(istMorning.hour, 10);
      expect(istMorning.minute, 30);
      expect(
        IstSchedule.blockForTime(istMorning),
        WorkingBlock.internationalSales,
      );

      // 06:15 UTC == 11:45 AM IST -> Domestic Sales (India)
      final utcMiddayDom = DateTime.utc(2026, 12, 5, 6, 15);
      final istMiddayDom = IstSchedule.nowIst(utcMiddayDom);
      expect(istMiddayDom.hour, 11);
      expect(istMiddayDom.minute, 45);
      expect(
        IstSchedule.blockForTime(istMiddayDom),
        WorkingBlock.domesticSales,
      );

      // 08:00 UTC == 1:30 PM IST -> Lunch Break
      final utcLunch = DateTime.utc(2026, 12, 5, 8, 0);
      final istLunch = IstSchedule.nowIst(utcLunch);
      expect(istLunch.hour, 13);
      expect(istLunch.minute, 30);
      expect(IstSchedule.blockForTime(istLunch), WorkingBlock.lunchBreak);

      // 10:00 UTC == 3:30 PM IST -> International Sales (Europe & UK)
      final utcAfternoon = DateTime.utc(2026, 12, 5, 10, 0);
      final istAfternoon = IstSchedule.nowIst(utcAfternoon);
      expect(istAfternoon.hour, 15);
      expect(istAfternoon.minute, 30);
      expect(
        IstSchedule.blockForTime(istAfternoon),
        WorkingBlock.internationalSales,
      );
      expect(
        IstSchedule.blockLabelForTime(istAfternoon),
        contains('Europe & UK'),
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
      'International belongs to 10-11:30 AM & 2-7 PM; Domestic belongs to 11:30 AM-1 PM',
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
            hour: 11,
            minute: 15,
          ),
          isNull,
        );
        expect(
          IstSchedule.validateTaskSlot(
            marketType: 'International',
            hour: 11,
            minute: 30,
          ),
          isNotNull,
        );
        expect(
          IstSchedule.validateTaskSlot(
            marketType: 'International',
            hour: 14,
            minute: 30,
          ),
          isNull,
        );
        expect(
          IstSchedule.validateTaskSlot(
            marketType: 'International',
            hour: 18,
            minute: 30,
          ),
          isNull,
        );

        expect(
          IstSchedule.validateTaskSlot(
            marketType: 'Domestic',
            hour: 11,
            minute: 30,
          ),
          isNull,
        );
        expect(
          IstSchedule.validateTaskSlot(
            marketType: 'Domestic',
            hour: 12,
            minute: 45,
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
        expect(
          IstSchedule.validateTaskSlot(
            marketType: 'Domestic',
            hour: 14,
            minute: 0,
          ),
          isNotNull,
        );
      },
    );
  });
}
