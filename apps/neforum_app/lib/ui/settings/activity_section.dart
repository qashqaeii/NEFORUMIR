import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/providers.dart';
import '../../state/scheduler.dart';
import '../../state/settings.dart';
import 'setting_row.dart';

/// What NEFORUM keeps after posting, and how times are shown.
class ActivitySettingsSection extends ConsumerWidget {
  const ActivitySettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final n = ref.read(settingsProvider.notifier);
    return SettingsSection(title: 'Activity and history', icon: Icons.history_rounded, children: [
      SettingChoice<PublishedPostRetention>(
        title: 'پس از انتشار پست در همه شبکه‌ها',
        value: s.publishedPostRetention,
        onChanged: (v) async {
          await n.update((x) => x.copyWith(publishedPostRetention: v));
          // Posts the new choice no longer keeps go now, not at the next hourly check.
          await ref.read(schedulerProvider).applyRetention();
        },
        options: const [
          (PublishedPostRetention.discardOnCompletion, 'حذف فوری', 'پیشنهادی؛ پس از انتشار در همه شبکه‌ها، نسخه محلی پست و رسانه‌های آن حذف می‌شود.'),
          (PublishedPostRetention.retainSevenDays, 'نگهداری ۷ روز', 'سپس همراه تصاویر حذف می‌شود.'),
          (PublishedPostRetention.retainThirtyDays, 'نگهداری ۳۰ روز', 'سپس همراه تصاویر حذف می‌شود.'),
          (PublishedPostRetention.retainIndefinitely, 'نگهداری دائمی', 'پست‌ها تا زمان حذف دستی در فعالیت‌ها باقی می‌مانند.'),
        ],
      ),
      SettingRow(
        title: 'نمایش زمان',
        description: 'In Activity, the Queue and post details. Exact shows the weekday, date and time, for example "Saturday, 24 October 2026, 14:05".',
        stackOnCompact: true,
        trailing: SegmentedButton<TimestampDisplay>(
          segments: const [
            ButtonSegment(value: TimestampDisplay.relative, label: Text('نسبی')),
            ButtonSegment(value: TimestampDisplay.exact, label: Text('دقیق')),
          ],
          selected: {s.timestampDisplay},
          onSelectionChanged: (v) => n.update((x) => x.copyWith(timestampDisplay: v.first)),
          showSelectedIcon: false,
        ),
      ),
      SettingRow(
        title: 'ساعت',
        description: 'مطابق تنظیمات دستگاه.',
        stackOnCompact: true,
        trailing: SegmentedButton<ClockFormat>(
          segments: const [
            ButtonSegment(value: ClockFormat.system, label: Text('سیستم')),
            ButtonSegment(value: ClockFormat.twelveHour, label: Text('۱۲ ساعته')),
            ButtonSegment(value: ClockFormat.twentyFourHour, label: Text('۲۴ ساعته')),
          ],
          selected: {s.clockFormat},
          onSelectionChanged: (v) => n.update((x) => x.copyWith(clockFormat: v.first)),
          showSelectedIcon: false,
        ),
      ),
    ]);
  }
}
