import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';

import 'persian_date.dart';

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime _clampDay(DateTime value, DateTime first, DateTime last) {
  final d = _day(value), lo = _day(first), hi = _day(last);
  if (lo.isAfter(hi)) throw ArgumentError('Invalid calendar bounds');
  return d.isBefore(lo) ? lo : d.isAfter(hi) ? hi : d;
}

/// A Jalali month grid. Dates returned to scheduling remain Gregorian DateTime.
class PersianCalendar extends StatefulWidget {
  const PersianCalendar({super.key, required this.initialDate, required this.firstDate, required this.lastDate, required this.onDateChanged});
  final DateTime initialDate, firstDate, lastDate;
  final ValueChanged<DateTime> onDateChanged;

  @override
  State<PersianCalendar> createState() => _PersianCalendarState();
}

class _PersianCalendarState extends State<PersianCalendar> {
  late DateTime selected = _clampDay(widget.initialDate, widget.firstDate, widget.lastDate);
  late Jalali month = _monthOf(selected);

  Jalali _monthOf(DateTime d) {
    final j = Jalali.fromDateTime(d);
    return Jalali(j.year, j.month, 1);
  }

  @override
  void didUpdateWidget(PersianCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialDate != oldWidget.initialDate || widget.firstDate != oldWidget.firstDate || widget.lastDate != oldWidget.lastDate) {
      selected = _clampDay(widget.initialDate, widget.firstDate, widget.lastDate);
      month = _monthOf(selected);
    }
  }

  bool _allowed(DateTime d) => !d.isBefore(_day(widget.firstDate)) && !d.isAfter(_day(widget.lastDate));

  int _index(Jalali j) => j.year * 12 + j.month - 1;
  Jalali _fromIndex(int index) => Jalali(index ~/ 12, index % 12 + 1, 1);

  @override
  Widget build(BuildContext context) {
    final first = _monthOf(widget.firstDate);
    final last = _monthOf(widget.lastDate);
    final min = _index(first), max = _index(last), current = _index(month);
    final offset = (month.toDateTime().weekday + 1) % 7;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final today = _day(DateTime.now());
    final monthNames = ['فروردین', 'اردیبهشت', 'خرداد', 'تیر', 'مرداد', 'شهریور', 'مهر', 'آبان', 'آذر', 'دی', 'بهمن', 'اسفند'];
    void jump(int value) => setState(() => month = _fromIndex(value.clamp(min, max).toInt()));
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          IconButton(tooltip: 'ماه قبل', onPressed: current > min ? () => jump(current - 1) : null, icon: const Icon(Icons.chevron_right)),
          Expanded(child: DropdownButton<int>(
            isExpanded: true,
            value: month.month,
            items: [for (var m = 1; m <= 12; m++)
              DropdownMenuItem(value: m, enabled: month.year * 12 + m - 1 >= min && month.year * 12 + m - 1 <= max, child: Text(monthNames[m - 1]))],
            onChanged: (m) { if (m != null) jump(month.year * 12 + m - 1); },
          )),
          const SizedBox(width: 8),
          DropdownButton<int>(
            value: month.year,
            items: [for (var y = first.year; y <= last.year; y++) DropdownMenuItem(value: y, child: Text(persianDigits(y)))],
            onChanged: (y) { if (y != null) jump(y * 12 + month.month - 1); },
          ),
          IconButton(tooltip: 'ماه بعد', onPressed: current < max ? () => jump(current + 1) : null, icon: const Icon(Icons.chevron_left)),
        ]),
        Row(children: [for (final label in ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج']) Expanded(child: Center(child: Text(label, style: theme.textTheme.labelMedium)))]),
        const SizedBox(height: 8),
        for (var row = 0; row < (offset + month.monthLength + 6) ~/ 7; row++)
          Row(children: [
            for (var col = 0; col < 7; col++)
              Expanded(child: _cell(row * 7 + col - offset + 1, today, colors)),
          ]),
      ]),
    );
  }

  Widget _cell(int number, DateTime today, ColorScheme colors) {
    if (number < 1 || number > month.monthLength) return const SizedBox(height: 40);
    final date = _day(Jalali(month.year, month.month, number).toDateTime());
    final active = date == selected;
    final allowed = _allowed(date);
    return Semantics(
      label: persianDate(date),
      selected: active,
      button: true,
      enabled: allowed,
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: !allowed ? null : () {
            setState(() => selected = date);
            widget.onDateChanged(date);
          },
          child: Container(
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: active ? colors.primary : null,
              border: date == today && !active ? Border.all(color: colors.primary) : null,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(persianDigits(number), style: TextStyle(color: active ? colors.onPrimary : allowed ? colors.onSurface : colors.onSurface.withValues(alpha: .35))),
          ),
        ),
      ),
    );
  }
}

Future<DateTime?> showPersianDatePicker({required BuildContext context, required DateTime initialDate, required DateTime firstDate, required DateTime lastDate, String title = 'انتخاب تاریخ'}) {
  var selected = _clampDay(initialDate, firstDate, lastDate);
  return showDialog<DateTime>(context: context, builder: (context) => AlertDialog(
    title: Text(title),
    content: SizedBox(width: 340, child: SingleChildScrollView(child: PersianCalendar(initialDate: selected, firstDate: firstDate, lastDate: lastDate, onDateChanged: (d) => selected = d))),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('انصراف')),
      FilledButton(onPressed: () => Navigator.pop(context, selected), child: const Text('تأیید')),
    ],
  ));
}

Future<DateTimeRange?> showPersianDateRangePicker({required BuildContext context, required DateTime firstDate, required DateTime lastDate, DateTimeRange? initialDateRange}) async {
  final from = await showPersianDatePicker(context: context, initialDate: initialDateRange?.start ?? firstDate, firstDate: firstDate, lastDate: lastDate, title: 'انتخاب تاریخ شروع');
  if (from == null || !context.mounted) return null;
  final previousEnd = initialDateRange?.end;
  final to = await showPersianDatePicker(context: context, initialDate: previousEnd != null && !previousEnd.isBefore(from) ? previousEnd : from, firstDate: from, lastDate: lastDate, title: 'انتخاب تاریخ پایان');
  if (to == null) return null;
  return DateTimeRange(start: from, end: to);
}
