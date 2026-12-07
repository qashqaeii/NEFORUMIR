
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../brand/neforum_logo.dart';
import '../../platform/env.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../accounts/guide_sheet.dart';
import 'setting_row.dart';

class AboutSettingsSection extends StatelessWidget {
  const AboutSettingsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final nf = context.nf;
    Future<void> open(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    return SettingsSection(title: 'About', icon: Icons.info_outline_rounded, children: [
      Padding(
        padding: const EdgeInsets.all(Space.xl),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const NeforumWordmark(size: 40, showTagline: true),
          const SizedBox(height: Space.lg),
          FutureBuilder<PackageInfo>(
            future: PackageInfo.fromPlatform(),
            builder: (context, snap) => Text(
              'نسخه ${snap.data?.version ?? kAppVersion} · ${Env.platformName}',
              style: monoStyle(context, size: 12.5),
            ),
          ),
          const SizedBox(height: Space.sm),
          Text('نرم‌افزار آزاد و متن‌باز تحت مجوز GNU GPL نسخه ۳.', style: context.text.bodyMedium?.copyWith(color: nf.textMuted)),
          const SizedBox(height: Space.lg),
          Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
            OutlinedButton.icon(onPressed: () => open('https://github.com/qashqaeii/NEFORUMIR'), icon: const Icon(Icons.code_rounded, size: 18), label: const Text('کد منبع')),
            OutlinedButton.icon(onPressed: () => showGuideSheet(context, 'platforms', asset: 'platforms.md'), icon: const Icon(Icons.table_chart_outlined, size: 18), label: const Text('راهنمای شبکه‌ها')),
            OutlinedButton.icon(onPressed: () => open('https://github.com/qashqaeii/NEFORUMIR/issues'), icon: const Icon(Icons.bug_report_outlined, size: 18), label: const Text('گزارش مشکل')),
            OutlinedButton.icon(onPressed: () => open(kTermsUrl), icon: const Icon(Icons.gavel_rounded, size: 18), label: const Text('شرایط استفاده')),
            OutlinedButton.icon(onPressed: () => open(kPrivacyUrl), icon: const Icon(Icons.privacy_tip_outlined, size: 18), label: const Text('سیاست حریم خصوصی')),
            // 1.4.3: symbols. The licences of the packages and data NEFORUM ships.
            OutlinedButton.icon(
              key: const Key('about-licenses'),
              onPressed: () => showLicensePage(context: context, applicationName: 'نشرینو', applicationVersion: kAppVersion),
              icon: const Icon(Icons.description_outlined, size: 18),
              label: const Text('مجوزها'),
            ),
          ]),
          const SizedBox(height: Space.xl),
          Text('قدردانی و مشارکت‌کنندگان', style: context.text.titleSmall),
          const SizedBox(height: Space.xs),
          Text(
            'فونت‌ها: وزیرمتن، Inter، Bricolage Grotesque، JetBrains Mono و TikTok Sans (مجوز SIL Open Font License). نشان شبکه‌ها: Font Awesome Brands (CC BY 4.0)؛ علائم تجاری متعلق به صاحبان آن‌ها هستند. آیکن‌ها: Material Symbols (Apache 2.0). نمادها، سبک‌های متن و واژه‌های جست‌وجو: پایگاه داده Unicode و Unicode CLDR (مجوز Unicode نسخه ۳). شکلک‌های متنی ژاپنی برای پروژه اصلی NEFORUM نوشته شده‌اند.',
            style: context.text.bodySmall,
          ),
        ]),
      ),
    ]);
  }
}
