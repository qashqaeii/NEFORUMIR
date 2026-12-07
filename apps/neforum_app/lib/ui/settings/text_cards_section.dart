
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../brand/platform_brand.dart';
import '../../l10n/fa.dart';
import '../../media/aligned_text.dart';
import '../../media/caption_fonts.dart';
import '../../media/caption_style.dart';
import '../../media/card_design.dart';
import '../../media/card_templates.dart' show cardTemplateLabel;
import '../../media/text_card.dart';
import '../../state/providers.dart';
import '../../state/settings.dart' show TextCardAlignment;
import '../../theme/tokens.dart';
import '../../widgets/selection_marks.dart';
import '../compose/caption_editor_sheet.dart';
import '../compose/card_designer_sheet.dart';
import '../compose/font_picker_sheet.dart';
import 'setting_row.dart';

class TextCardSettingsSection extends ConsumerWidget {
  const TextCardSettingsSection({super.key});

  static String _designLabel(Map<String, dynamic> json) {
    final d = CardDesign.tryParse(json);
    return d == null ? 'کارت کلاسیک' : cardTemplateLabel(d);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nf = context.nf;
    final s = ref.watch(settingsProvider);
    final n = ref.read(settingsProvider.notifier);
    // 1.3.1: cards. The default font may be one installed or imported:
    // watching it loads it for the swatches.
    final customFont = s.textCardCustomFontChoice;
    ref.watch(captionFontReadyProvider(customFont));
    Widget swatch(
            {Key? key,
            required String label,
            required bool selected,
            required VoidCallback onTap,
            required TextCardTheme theme,
            required TextCardFont font,
            CaptionFont? custom}) =>
        Semantics(
          key: key,
          button: true,
          selected: selected,
          label: label,
          child: InkWell(
            borderRadius: Radii.rMd,
            onTap: s.textCards ? onTap : null,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              AnimatedContainer(
                duration: Motion.fast,
                width: 132,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  borderRadius: Radii.rMd,
                  border: Border.all(color: selected ? nf.accent : nf.hairline, width: selected ? 2 : 1),
                ),
                // 1.4.3: clear selected state, a check on the chosen one.
                child: SelectionBadged(
                  selected: selected,
                  child: ClipRRect(
                    borderRadius: Radii.rSm,
                    child: TextCardView(
                        text: 'یک محتوا، بی‌نهایت مقصد.',
                        theme: theme,
                        font: font,
                        customFont: custom,
                        aspect: 4 / 5,
                        byline: '@you',
                        alignment: s.textCardAlignment),
                  ),
                ),
              ),
              const SizedBox(height: Space.xs + 2),
              Text(label, style: context.text.labelMedium?.copyWith(color: selected ? nf.text : nf.textMuted)),
            ]),
          ),
        );
    Widget option(TextCardTheme t) => swatch(
        label: faLabel(t.label),
        selected: s.textCardTheme == t,
        onTap: () => n.update((x) => x.copyWith(textCardTheme: t)),
        theme: t,
        font: s.textCardFont,
        custom: customFont);
    Widget fontOption(TextCardFont f) => swatch(
        label: faLabel(f.label),
        selected: customFont == null && s.textCardFont == f,
        onTap: () => n.update((x) => x.copyWith(textCardFont: f, textCardCustomFont: const {})),
        theme: s.textCardTheme,
        font: f);
    // Any installed or imported font, from the same picker as the caption's.
    final moreFonts = swatch(
      key: const Key('text-card-font-more-setting'),
      label: customFont?.family ?? 'فونت‌های بیشتر…',
      selected: customFont != null,
      onTap: () async {
        final choice = await showFontChoiceSheet(context,
            current: FontChoice(s.textCardFont, customFont), platformId: 'instagram', title: 'فونت کارت متنی');
        if (choice == null) return;
        final custom = choice.customFont;
        n.update((x) => custom == null
            ? x.copyWith(textCardFont: choice.font, textCardCustomFont: const {})
            : x.copyWith(textCardCustomFont: custom.toJson()));
      },
      theme: s.textCardTheme,
      font: s.textCardFont,
      custom: customFont,
    );

    return SettingsSection(
      title: 'Text cards',
      icon: Icons.text_fields_rounded,
      subtitle: 'برای شبکه‌هایی که به تصویر نیاز دارند؛ مانند اینستاگرام، پینترست، تیک‌تاک و اسنپ‌چت.',
      children: [
        SettingSwitch(
          title: 'تبدیل پست متنی به تصویر',
          description: 'متن شما با اندازه بزرگ روی یک کارت همراه امضای نشرینو نمایش داده می‌شود. کپشن همچنان شامل متن کامل، هشتگ و لینک است.',
          value: s.textCards,
          onChanged: (v) => n.update((x) => x.copyWith(textCards: v)),
        ),
        SettingSwitch(
          key: const Key('text-card-every-network-setting'),
          title: 'استفاده از کارت متنی در همه شبکه‌ها',
          description: 'پست‌های صرفاً متنی در شبکه‌های پذیرنده تصویر به کارت متناسب با اندازه همان شبکه تبدیل می‌شوند. سایر شبکه‌ها متن ساده دریافت می‌کنند. در ویرایشگر می‌توانید کارت و ارسال متن همراه آن را برای هر پست تنظیم کنید.',
          value: s.textCardEveryNetwork,
          onChanged: !s.textCards ? null : (v) => n.update((x) => x.copyWith(textCardEveryNetwork: v)),
        ),
        SettingRow(
          title: 'امضای نشرینو',
          description: 'خط رنگی، نشان و نام نشرینو روی کارت درج می‌شود. با غیرفعال کردن آن، فقط متن و شناسه حساب نمایش داده می‌شود. این گزینه در پیش‌نمایش هر پست نیز قابل تغییر است.',
          enabled: s.textCards,
          below: Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
            for (final id in const ['instagram', 'tiktok', 'pinterest', 'snapchat'])
              FilterChip(
                label: Text(ref.watch(registryProvider).descriptor(id)?.name ?? id),
                avatar: PlatformTile(id, size: 18),
                selected: s.textCardBranded(id),
                onSelected: !s.textCards
                    ? null
                    : (on) => n.update((x) => x.copyWith(
                          textCardPlainPlatforms: on ? x.textCardPlainPlatforms.where((p) => p != id).toList() : {...x.textCardPlainPlatforms, id}.toList(),
                        )),
              ),
          ]),
        ),
        SettingRow(
          title: 'نمایش شناسه حساب',
          description: 'شناسه حساب در گوشه کارت نمایش داده می‌شود. برای هر شبکه یا پست می‌توانید آن را پنهان کنید.',
          enabled: s.textCards,
          below: Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
            for (final id in const ['instagram', 'tiktok', 'pinterest', 'snapchat'])
              FilterChip(
                key: Key('text-card-handle-$id'),
                label: Text(ref.watch(registryProvider).descriptor(id)?.name ?? id),
                avatar: PlatformTile(id, size: 18),
                selected: s.textCardShowsHandle(id),
                onSelected: !s.textCards
                    ? null
                    : (on) => n.update((x) => x.copyWith(
                          textCardHandleHiddenPlatforms:
                              on ? x.textCardHandleHiddenPlatforms.where((p) => p != id).toList() : {...x.textCardHandleHiddenPlatforms, id}.toList(),
                        )),
              ),
          ]),
        ),
        // 1.3.1: cards. The card designer's defaults, for text cards and for the
        // picture of a sound file's video.
        SettingRow(
          title: 'طراح کارت',
          description: 'الگوها، گرادیان، بافت، تصویر قاب‌شده، کاور صوت و بلوک‌های متن با فونت دلخواه را طراحی کنید. کارت متنی: ${_designLabel(s.textCardDesign)}. ویدیوی صوتی: ${_designLabel(s.audioCardDesign)}. هر پست نیز قابل شخصی‌سازی است.',
          enabled: s.textCards,
          stackOnCompact: true,
          below: Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
            OutlinedButton.icon(
              key: const Key('text-card-design-setting'),
              onPressed: !s.textCards ? null : () => showCardDesignerSheet(context, kind: CardKind.text, scope: CardDesignerScope.defaults),
              icon: const Icon(Icons.palette_outlined, size: 18),
              label: const Text('طراحی کارت‌های متنی…'),
            ),
            OutlinedButton.icon(
              key: const Key('audio-card-design-setting'),
              onPressed: () => showCardDesignerSheet(context, kind: CardKind.audio, scope: CardDesignerScope.defaults),
              icon: const Icon(Icons.album_outlined, size: 18),
              label: const Text('طراحی تصویر ویدیوی صوتی…'),
            ),
          ]),
        ),
        SettingRow(
          title: 'استایل کارت',
          description: 'استایل هر پست را از پیش‌نمایش تغییر دهید یا متن را روی تصویر قرار دهید.',
          enabled: s.textCards,
          below: Opacity(
            opacity: s.textCards ? 1 : 0.45,
            child: Wrap(spacing: Space.lg, runSpacing: Space.md, children: [for (final t in TextCardTheme.values) option(t)]),
          ),
        ),
        SettingRow(
          title: 'فونت',
          description: 'فونت متن کارت را از فونت‌های داخلی، فونت‌های نصب‌شده یا فایل واردشده انتخاب کنید. امضای نشرینو فونت مستقل خود را دارد. فونت هر پست نیز قابل تغییر است.',
          enabled: s.textCards,
          below: Opacity(
            opacity: s.textCards ? 1 : 0.45,
            child: Wrap(spacing: Space.lg, runSpacing: Space.md, children: [for (final f in TextCardFont.values) fontOption(f), moreFonts]),
          ),
        ),
        SettingRow(
          title: 'تراز متن',
          description: 'نحوه تراز خطوط متن را انتخاب کنید. حالت توزیع‌شده همه خطوط، حتی خط آخر را در عرض کارت پخش می‌کند. این گزینه برای هر پست نیز قابل تغییر است.',
          enabled: s.textCards,
          below: Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
            for (final a in TextCardAlignment.values)
              Tooltip(
                message: faLabel(a.description),
                child: ChoiceChip(
                  key: Key('text-card-alignment-${a.name}'),
                  // The check takes the icon's place while it is chosen.
                  avatar: s.textCardAlignment == a ? null : Icon(a.icon, size: 16),
                  label: Text(faLabel(a.label)),
                  selected: s.textCardAlignment == a,
                  onSelected: !s.textCards ? null : (_) => n.update((x) => x.copyWith(textCardAlignment: a)),
                ),
              ),
          ]),
        ),
        // 1.4.3: cards. The shape and layout new posts' cards start with.
        SettingRow(
          title: 'شکل و چیدمان',
          description: 'قالب اختصاصی شبکه، مربع یا افقی (۱۶:۹ یا ۱٫۹۱:۱) را انتخاب کنید. شبکه‌های تمام‌صفحه مانند تیک‌تاک و استوری، کارت را در قاب مناسب نمایش می‌دهند. کارت نقل‌قول متن را در کادری با گوشه‌های گرد قرار می‌دهد.',
          enabled: s.textCards,
          below: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
              for (final shape in TextCardShape.values)
                ChoiceChip(
                  key: Key('text-card-shape-${shape.name}'),
                  label: Text(faLabel(shape.label)),
                  selected: s.textCardShape == shape,
                  onSelected: !s.textCards ? null : (_) => n.update((x) => x.copyWith(textCardShape: shape)),
                ),
            ]),
            const SizedBox(height: Space.sm),
            Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
              for (final layout in TextCardLayout.values)
                ChoiceChip(
                  key: Key('text-card-layout-${layout.name}'),
                  label: Text(faLabel(layout.label)),
                  selected: s.textCardLayout == layout,
                  onSelected: !s.textCards ? null : (_) => n.update((x) => x.copyWith(textCardLayout: layout)),
                ),
            ]),
          ]),
        ),
        SettingRow(
          title: 'کپشن روی تصاویر',
          description: 'محل کپشن روی تصویر یا بالای آن، اندازه، رنگ، پس‌زمینه، تراز و فونت را تنظیم کنید. فعال‌سازی برای هر شبکه در تنظیمات انتشار و برای هر پست در پیش‌نمایش انجام می‌شود.',
          trailing: OutlinedButton(
            key: const Key('caption-style-edit'),
            onPressed: () => showCaptionEditorSheet(context, defaults: true),
            child: const Text('ویرایش استایل'),
          ),
          stackOnCompact: true,
          below: Align(
            alignment: AlignmentDirectional.centerStart,
            child: SizedBox(
              width: 132,
              child: CaptionPhotoPreview(
                platformId: 'tiktok',
                photo: null,
                text: 'کپشن شما، روی تصویر شما.',
                style: CaptionStyle.fromJson(s.captionStyle),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
