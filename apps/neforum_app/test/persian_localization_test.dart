import 'package:flutter/material.dart';
import 'package:neforum_app/ui/activity/time_format.dart';
import 'package:neforum_app/l10n/fa.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neforum_app/ui/activity/persian_date.dart';
import 'package:neforum_app/ui/activity/persian_calendar.dart';

void main() {
  test('Relative time distinguishes today and yesterday across midnight', () {
    final now = DateTime(2026, 12, 7, 14);
    expect(relativeTime(DateTime(2026, 12, 7, 8), now: now), '۶ ساعت پیش');
    expect(relativeTime(DateTime(2026, 12, 6, 23), now: now, use24Hour: true), 'دیروز، ۲۳:۰۰');
  });
  test('Persian clocks work without locale initialization', () {
    final at = DateTime(2026, 12, 7, 14, 5);
    expect(const TimeFormatting(use24Hour: true).clock(at), '۱۴:۰۵');
    expect(const TimeFormatting().clock(at), '۲:۰۵ ب.ظ');
    expect(dayLabel(DateTime(2026, 12, 8), now: at), 'فردا');
  });
  test('Dynamic translations preserve unknown labels and technical values', () {
    expect(faLabel('Client ID'), 'شناسه کلاینت');
    expect(faLabel('  BOT TOKEN  '), 'توکن ربات');
    expect(faLabel('https://example.com'), 'https://example.com');
    expect(faLabel('نام کاربری'), 'نام کاربری');
  });
  test('Persian digits preserve non-numeric characters', () {
    expect(persianDigits('12:05 / API'), '۱۲:۰۵ / API');
  });
  test('Nowruz 1404 and leap day conversion', () {
    expect(persianDate(DateTime(2025, 3, 21), weekday: false), '۱ فروردین ۱۴۰۴');
    expect(persianDate(DateTime(2025, 3, 20), weekday: false), '۳۰ اسفند ۱۴۰۳');
  });
  testWidgets('Calendar returns Gregorian day and rejects disabled days', (tester) async {
    DateTime? chosen;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: PersianCalendar(
      initialDate: DateTime(2025, 3, 21),
      firstDate: DateTime(2025, 3, 21),
      lastDate: DateTime(2025, 3, 23),
      onDateChanged: (day) => chosen = day,
    ))));
    await tester.tap(find.text('۴'));
    expect(chosen, isNull);
    await tester.tap(find.text('۲'));
    expect(chosen, DateTime(2025, 3, 22));
    expect(tester.takeException(), isNull);
  });
}
