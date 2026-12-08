import 'package:shamsi_date/shamsi_date.dart';

const _months = ['فروردین', 'اردیبهشت', 'خرداد', 'تیر', 'مرداد', 'شهریور', 'مهر', 'آبان', 'آذر', 'دی', 'بهمن', 'اسفند'];
const _weekdays = ['دوشنبه', 'سه‌شنبه', 'چهارشنبه', 'پنجشنبه', 'جمعه', 'شنبه', 'یکشنبه'];
const _shortWeekdays = ['د', 'س', 'چ', 'پ', 'ج', 'ش', 'ی'];

/// Display only: never transform identifiers, API values or persisted dates.
String persianDigits(Object value) => value.toString().replaceAllMapped(
  RegExp(r'[0-9٠-٩]'), (m) {
    final code = m[0]!.codeUnitAt(0);
    return '۰۱۲۳۴۵۶۷۸۹'[code >= 0x660 ? code - 0x660 : code - 0x30];
  });

Jalali localJalali(DateTime value) => Jalali.fromDateTime(value.toLocal());

String persianWeekday(DateTime value, {bool short = false}) =>
    (short ? _shortWeekdays : _weekdays)[value.toLocal().weekday - 1];

String persianDate(DateTime value, {bool weekday = true, bool year = true}) {
  final j = localJalali(value);
  final day = '${persianDigits(j.day)} ${_months[j.month - 1]}';
  return '${weekday ? '${persianWeekday(value)}، ' : ''}$day${year ? ' ${persianDigits(j.year)}' : ''}';
}
