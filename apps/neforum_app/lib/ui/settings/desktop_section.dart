
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../platform/desktop.dart';
import '../../state/providers.dart';
import '../../widgets/layout.dart';
import 'setting_row.dart';

class DesktopSettingsSection extends ConsumerStatefulWidget {
  const DesktopSettingsSection({super.key});

  @override
  ConsumerState<DesktopSettingsSection> createState() => _DesktopSettingsSectionState();
}

class _DesktopSettingsSectionState extends ConsumerState<DesktopSettingsSection> {
  bool? _login;

  /// False on a Linux desktop that shows no tray icons.
  bool _trayAvailable = true;

  @override
  void initState() {
    super.initState();
    DesktopIntegration.instance.isLaunchAtLoginEnabled().then((v) {
      if (mounted) setState(() => _login = v);
    });
    DesktopIntegration.instance.trayAvailable().then((v) {
      if (mounted) setState(() => _trayAvailable = v);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider);
    final n = ref.read(settingsProvider.notifier);
    final supported = DesktopIntegration.instance.launchAtLoginSupported;
    return SettingsSection(title: 'Desktop', icon: Icons.desktop_windows_outlined, subtitle: 'پست‌های زمان‌بندی‌شده هنگام اجرای برنامه منتشر می‌شوند.', children: [
      SettingSwitch(
        title: 'اجرای برنامه هنگام ورود به سیستم',
        description: !supported
            ? 'در این سیستم در دسترس نیست.'
            : _trayAvailable
                ? 'به‌صورت کوچک‌شده در نوار سیستم اجرا می‌شود.'
                : 'با پنجره باز اجرا می‌شود؛ این محیط از آیکون نوار سیستم پشتیبانی نمی‌کند.',
        value: _login ?? s.startAtLogin,
        onChanged: !supported
            ? null
            : (v) async {
                final ok = await DesktopIntegration.instance.setLaunchAtLogin(v);
                if (!mounted) return;
                if (ok) {
                  setState(() => _login = v);
                  await n.update((x) => x.copyWith(startAtLogin: v));
                } else {
                  showToast(this.context, 'تغییر تنظیم اجرای خودکار ناموفق بود', icon: Icons.error_outline_rounded);
                }
              },
      ),
      SettingSwitch(
        title: 'ادامه اجرا در پس‌زمینه پس از بستن پنجره',
        description: _trayAvailable
            ? 'پیشنهادی؛ پست‌های زمان‌بندی‌شده هنگام اجرای نشرینو منتشر می‌شوند.'
            : 'این محیط از آیکون نوار سیستم پشتیبانی نمی‌کند و بستن پنجره برنامه را متوقف می‌کند. در GNOME افزونه AppIndicator قابل استفاده است.',
        value: s.minimizeToTray && _trayAvailable,
        onChanged: _trayAvailable ? (v) => n.update((x) => x.copyWith(minimizeToTray: v)) : null,
      ),
    ]);
  }
}
