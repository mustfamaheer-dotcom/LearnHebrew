import 'package:engrew_mob_app/core/utils/israel_time.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(IsraelTime.ensureInitialized);

  group('IsraelTime', () {
    test('converts winter slot (IST UTC+2) accurately to UTC', () {
      final utc = IsraelTime.slotToUtc(
        year: 2026,
        month: 1,
        day: 15,
        startTime: '18:30',
      );
      expect(utc.toIso8601String(), '2026-01-15T16:30:00.000Z');
      expect(IsraelTime.abbreviation(utc), 'IST');
      expect(IsraelTime.format12h(utc), '06:30 PM');
    });

    test('converts summer slot (IDT UTC+3) accurately to UTC', () {
      final utc = IsraelTime.slotToUtc(
        year: 2026,
        month: 7,
        day: 15,
        startTime: '09:00',
      );
      expect(utc.toIso8601String(), '2026-07-15T06:00:00.000Z');
      expect(IsraelTime.abbreviation(utc), 'IDT');
      expect(IsraelTime.format12h(utc), '09:00 AM');
    });

    test('formats 24h slot string to 12h AM/PM', () {
      expect(IsraelTime.formatSlot12h('00:15'), '12:15 AM');
      expect(IsraelTime.formatSlot12h('12:00'), '12:00 PM');
      expect(IsraelTime.formatSlot12h('21:55'), '09:55 PM');
    });
  });
}
