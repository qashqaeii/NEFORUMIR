import 'package:flutter_test/flutter_test.dart';
import 'package:neforum_app/ui/activity/persian_date.dart';
import 'package:neforum_app/ui/activity/time_format.dart';

void main() {
  test('Nowruz and Persian display digits', () {
    final date = DateTime(2025, 3, 21, 12);
    expect(persianDate(date, weekday: false), '۱ فروردین ۱۴۰۴');
    expect(persianDigits('1234567890'), '۱۲۳۴۵۶۷۸۹۰');
  });
  test('relative time and local midnight labels are Persian', () {
    final now = DateTime(2025, 3, 21, 12);
    expect(relativeTime(now.subtract(const Duration(minutes: 5)), now: now), '۵ دقیقه پیش');
    expect(dayLabel(DateTime(2025, 3, 22, 9, 30), now: now, withTime: true, use24Hour: true), 'فردا، ۰۹:۳۰');
  });
}
