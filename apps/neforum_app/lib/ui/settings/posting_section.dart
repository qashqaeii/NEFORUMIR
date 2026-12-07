
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:neforum_core/neforum_core.dart' hide Visibility;

import '../../brand/platform_brand.dart';
import '../../state/providers.dart';
import '../../state/publishing_order.dart';
import '../../state/settings.dart';
import '../../state/shrunk_videos.dart';
import '../../theme/tokens.dart';
import '../compose/publishing_order_sheet.dart';
import 'setting_row.dart';

/// 1.4.3: the Publishing order row of Settings > Posting, for tests.
const kPublishingOrderRowKey = ValueKey('settings-publishing-order');

class PostingSettingsSection extends ConsumerWidget {
  const PostingSettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final n = ref.read(settingsProvider.notifier);
    final canShrink = ref.watch(videoShrinkingSupportedProvider).value ?? false;
    final registry = ref.watch(registryProvider);
    final ordered = ref.watch(publishingSequenceProvider).accounts;
    String nameOf(ConnectedAccount a) => registry.descriptor(a.platformId)?.name ?? a.platformId;
    final shown = ordered.take(4).toList();
    final now = ordered.isEmpty
        ? null
        : 'Now: ${[for (var i = 0; i < shown.length; i++) '${i + 1}. ${nameOf(shown[i])}'].join(', ')}'
            '${ordered.length > shown.length ? ', and ${ordered.length - shown.length} more' : ''}.';
    return SettingsSection(title: 'Posting', icon: Icons.send_outlined, subtitle: 'روش تطبیق محتوا برای شبکه‌های مختلف.', children: [
      // 1.4.3: publishing order
      SettingRow(
        key: kPublishingOrderRowKey,
        title: 'ترتیب انتشار',
        description: now == null ? kPublishingOrderDescription : '$kPublishingOrderDescription $now',
        stackOnCompact: true,
        trailing: OutlinedButton(
          onPressed: ordered.isEmpty ? null : () => showPublishingOrder(context),
          child: const Text('تغییر ترتیب'),
        ),
      ),
      SettingChoice<OverflowStrategy>(
        title: 'زمانی که متن پست بیش از حد مجاز است',
        value: s.overflow,
        onChanged: (v) => n.update((x) => x.copyWith(overflow: v)),
        options: const [
          (OverflowStrategy.threadOrError, 'تقسیم به رشته پست یا درخواست کوتاه‌کردن متن', 'پیشنهادی؛ برای شبکه‌های بدون پشتیبانی از رشته پست، متن را شخصی‌سازی کنید.'),
          (OverflowStrategy.threadOrTruncate, 'تقسیم به رشته پست یا کوتاه‌کردن با سه‌نقطه', 'مانع انتشار نمی‌شود.'),
          (OverflowStrategy.truncate, 'همیشه متن را با سه‌نقطه کوتاه کن', 'رشته پست ایجاد نمی‌کند.'),
          (OverflowStrategy.error, 'متن من تغییر نکند', 'متن را برای شبکه‌هایی که محدودیت دارند، خودتان تنظیم کنید.'),
        ],
      ),
      SettingChoice<PhotoFitMode>(
        title: 'زمانی که تصویر متناسب با شبکه نیست',
        description: 'اینستاگرام تصاویر با نسبت ۴:۵ تا ۱٫۹۱:۱ را می‌پذیرد. بعضی شبکه‌ها فقط JPEG یا اندازه مشخصی را قبول می‌کنند. نسخه سازگار فقط برای همان شبکه ساخته می‌شود و تصویر اصلی بدون تغییر می‌ماند.',
        value: s.photoFit,
        onChanged: (v) => n.update((x) => x.copyWith(photoFit: v)),
        options: const [
          (PhotoFitMode.pad, 'افزودن حاشیه', 'پیشنهادی؛ تمام تصویر با پس‌زمینه محوشده از رنگ‌های خودش حفظ می‌شود.'),
          (PhotoFitMode.color, 'پر کردن با رنگ‌های تصویر', 'تمام تصویر حفظ می‌شود و فضای اطراف با رنگ‌های غالب تصویر پر می‌شود؛ بدون نوار سیاه.'),
          (PhotoFitMode.crop, 'برش متناسب با قاب', 'لبه‌ها برش می‌خورند و مرکز تصویر حفظ می‌شود.'),
          (PhotoFitMode.off, 'تصاویر من تغییر نکنند', 'در صورت ناسازگاری، تصویر را خودتان جایگزین کنید.'),
        ],
      ),
      SettingRow(
        title: 'پر کردن کل قاب',
        description: 'تصویر مطابق روش انتخاب‌شده با قاب شبکه هماهنگ می‌شود؛ تیک‌تاک ۹:۱۶، اینستاگرام ۴:۵ و استوری ۹:۱۶. این گزینه برای هر پست نیز قابل تغییر است.',
        enabled: s.photoFit != PhotoFitMode.off,
        below: Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
          for (final id in const ['tiktok', 'instagram'])
            FilterChip(
              label: Text(ref.watch(registryProvider).descriptor(id)?.name ?? id),
              avatar: PlatformTile(id, size: 18),
              selected: s.fillsFrame(id),
              onSelected: s.photoFit == PhotoFitMode.off
                  ? null
                  : (on) => n.update((x) => x.copyWith(
                        fillFramePlatforms: on ? {...x.fillFramePlatforms, id}.toList() : x.fillFramePlatforms.where((p) => p != id).toList(),
                      )),
            ),
        ]),
      ),
      SettingRow(
        title: 'درج کپشن روی اولین تصویر یا ویدیو',
        description: 'کپشن با فونت شبکه روی تصویر یا در کادری بالای آن درج می‌شود. برای ویدیو نسخه‌ای در قاب ۹:۱۶ روی دستگاه ساخته می‌شود. کپشن متنی نیز ارسال خواهد شد. استایل از تنظیمات کارت‌های متنی قابل تغییر است.',
        below: Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
          for (final id in const ['tiktok', 'instagram'])
            FilterChip(
              label: Text(ref.watch(registryProvider).descriptor(id)?.name ?? id),
              avatar: PlatformTile(id, size: 18),
              selected: s.captionOnPhoto(id),
              onSelected: (on) => n.update((x) => x.copyWith(
                    captionPhotoPlatforms: on ? {...x.captionPhotoPlatforms, id}.toList() : x.captionPhotoPlatforms.where((p) => p != id).toList(),
                  )),
            ),
        ]),
      ),
      // 1.4.1: Instagram stories
      SettingSwitch(
        title: 'درج کپشن روی استوری اینستاگرام',
        description: 'در حالت پست و استوری اینستاگرام، چون استوری فیلد کپشن ندارد، متن با همان استایل روی تصویر استوری در قاب ۹:۱۶ درج می‌شود.',
        value: s.captionOnStory,
        onChanged: (v) => n.update((x) => x.copyWith(captionOnStory: v)),
      ),
      // 1.3: video
      SettingSwitch(
        title: 'کاهش حجم ویدیوهای بزرگ‌تر از حد مجاز',
        description: canShrink
            ? 'اگر حجم ویدیو از محدودیت شبکه بیشتر باشد، نشرینو نسخه کم‌حجم متناسب با همان شبکه را روی دستگاه می‌سازد. شبکه‌های دیگر فایل اصلی را دریافت می‌کنند. تبدیل ویدیوهای طولانی زمان‌بر است.'
            : 'این دستگاه امکان تبدیل ویدیو ندارد؛ پیش از افزودن فایل، حجم آن را کاهش دهید.',
        value: s.shrinkOversizedVideos,
        onChanged: canShrink ? (v) => n.update((x) => x.copyWith(shrinkOversizedVideos: v)) : null,
      ),
      SettingSwitch(title: 'شماره‌گذاری بخش‌های رشته پست', description: 'شماره هر بخش مانند (۱/۳)، (۲/۳) به متن اضافه می‌شود.', value: s.threadNumbering, onChanged: (v) => n.update((x) => x.copyWith(threadNumbering: v))),
      // 1.4.3: thread media
      SettingChoice<ThreadMediaLayout>(
        key: const Key('thread-media-layout'),
        title: 'رسانه در رشته پست',
        description: 'ایکس، بلواسکای، ماستودون و میس‌کی رسانه هر بخش را جداگانه منتشر می‌کنند. سایر شبکه‌ها همه رسانه‌ها را در پست اول دریافت می‌کنند. تغییر این گزینه ارتباط رسانه‌ها را حفظ می‌کند.',
        value: s.threadMediaLayout,
        onChanged: (v) => n.update((x) => x.copyWith(threadMediaLayout: v)),
        options: const [
          (ThreadMediaLayout.perPart, 'رسانه اختصاصی هر بخش', 'هر بخش رشته پست رسانه‌های مستقل خود را دارد.'),
          (ThreadMediaLayout.singleTray, 'یک بخش رسانه برای کل پست', 'رسانه‌ها زیر بخش اول اضافه می‌شوند و می‌توانید هر مورد را به بخش دیگری منتقل کنید.'),
        ],
      ),
      SettingSwitch(title: 'افزودن هشتگ‌ها به متن', description: 'برای شبکه‌هایی که فیلد جداگانه برچسب ندارند.', value: s.appendHashtags, onChanged: (v) => n.update((x) => x.copyWith(appendHashtags: v))),
      SettingSwitch(title: 'افزودن لینک به متن', description: 'برای شبکه‌های بدون فیلد لینک، در صورتی که لینک در متن نباشد.', value: s.appendLink, onChanged: (v) => n.update((x) => x.copyWith(appendLink: v))),
      SettingSwitch(
        title: 'منشن همه اعضا در دیسکورد',
        description: 'با افزودن @everyone همه اعضای کانال دیسکورد مطلع می‌شوند. این گزینه برای هر پست در شخصی‌سازی قابل تغییر است.',
        value: s.discordMentionEveryone,
        onChanged: (v) => n.update((x) => x.copyWith(discordMentionEveryone: v)),
      ),
      SettingSwitch(
        title: 'انتشار دستی هنگام پایان سهمیه API',
        description: 'اگر سهمیه حساب تمام شود، نشرینو برنامه مقصد را برای انتشار دستی باز می‌کند.',
        value: s.fallbackToHandoff,
        onChanged: (v) => n.update((x) => x.copyWith(fallbackToHandoff: v)),
      ),
      SettingSwitch(title: 'تأیید پیش از انتشار', value: s.confirmBeforePosting, onChanged: (v) => n.update((x) => x.copyWith(confirmBeforePosting: v))),
      SettingRow(
        title: 'محدوده نمایش پیش‌فرض',
        description: 'برای شبکه‌هایی که از این قابلیت پشتیبانی می‌کنند.',
        trailing: DropdownButton<PostVisibility>(
          value: s.defaultVisibility,
          underline: const SizedBox.shrink(),
          borderRadius: Radii.rMd,
          items: const [
            DropdownMenuItem(value: PostVisibility.public, child: Text('عمومی')),
            DropdownMenuItem(value: PostVisibility.unlisted, child: Text('فهرست‌نشده')),
            DropdownMenuItem(value: PostVisibility.followers, child: Text('فقط دنبال‌کنندگان')),
            DropdownMenuItem(value: PostVisibility.private, child: Text('خصوصی')),
          ],
          onChanged: (v) {
            if (v != null) n.update((x) => x.copyWith(defaultVisibility: v));
          },
        ),
      ),
    ]);
  }
}
