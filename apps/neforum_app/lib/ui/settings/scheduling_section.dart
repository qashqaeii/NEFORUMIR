
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../platform/env.dart';
import '../../state/providers.dart';
import 'setting_row.dart';

class SchedulingSettingsSection extends ConsumerWidget {
  const SchedulingSettingsSection({super.key});

  static String _deviceText() {
    if (Env.isIOS) {
      return 'در iOS انتشار زمان‌بندی‌شده در پس‌زمینه محدود است. در زمان مقرر اعلان دریافت می‌کنید؛ دکمه انتشار اکنون برای پست متنی تلاش می‌کند و برای پست دارای تصویر یا ویدیو، نشرینو را باز می‌کند.';
    }
    if (Env.isAndroid) return 'در اندروید انتشار در پس‌زمینه معمولاً با چند دقیقه اختلاف از زمان مقرر انجام می‌شود.';
    if (Env.isDesktop) return 'نشرینو هنگام اجرا پست‌ها را در زمان مقرر منتشر می‌کند. برنامه می‌تواند پس از بستن پنجره در پس‌زمینه فعال بماند و هنگام ورود به سیستم اجرا شود.';
    return 'نسخه نصب‌شده انتشار را انجام می‌دهد؛ پیش‌نمایش وب فقط زمان را ذخیره می‌کند.';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final n = ref.read(settingsProvider.notifier);
    return SettingsSection(title: 'Scheduling', icon: Icons.event_available_outlined, subtitle: 'بدون سرور مرکزی؛ انتشار توسط شبکه‌ها یا همین دستگاه انجام می‌شود.', children: [
      SettingSwitch(
        title: 'واگذاری زمان‌بندی به شبکه‌ها',
        description: 'ماستودون، صفحات فیسبوک، یوتیوب، تامبلر، وردپرس و گوست می‌توانند پست زمان‌بندی‌شده را حتی با دستگاه خاموش منتشر کنند. هنگام ویرایش، تغییر زمان یا حذف، نشرینو ابتدا نسخه شبکه مقصد را پس می‌گیرد.',
        value: s.delegateSchedules,
        onChanged: (v) => n.update((x) => x.copyWith(delegateSchedules: v)),
      ),
      SettingRow(title: 'سایر شبکه‌ها', description: _deviceText()),
    ]);
  }
}
