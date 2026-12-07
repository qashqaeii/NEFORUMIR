import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:neforum_core/neforum_core.dart' hide Visibility;

import '../../media/audio_plan.dart';
import '../../media/card_design.dart' show CardKind;
import '../../state/audio_renditions.dart';
import '../../state/composer.dart';
import '../../theme/tokens.dart';
import '../accounts/guide_sheet.dart';
import 'card_designer_sheet.dart';

/// "Audio quality" for a post with a sound file: Standard (one MP3 for every
/// network) or Lossless (the original file where a network takes it).
/// Lossless is only offered for a lossless file.
class AudioQualityOption extends ConsumerWidget {
  const AudioQualityOption({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nf = context.nf;
    final c = ref.watch(composerProvider);
    final sound = c.audio;
    if (sound == null) return const SizedBox.shrink();
    final formats = ref.watch(audioOutputFormatsProvider).value;
    final quality = effectiveAudioQuality(c.audioQuality, sound);
    final canLossless = sound.isLosslessAudio;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(spacing: Space.sm, runSpacing: Space.xs, crossAxisAlignment: WrapCrossAlignment.center, children: [
        Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.graphic_eq_rounded, size: 18, color: nf.textMuted),
          const SizedBox(width: Space.xs),
          Text('کیفیت صدا', style: context.text.labelMedium?.copyWith(color: nf.textMuted)),
        ]),
        SegmentedButton<AudioQuality>(
          segments: [
            const ButtonSegment(
              value: AudioQuality.standard,
              label: Text('استاندارد (MP3)'),
              tooltip: 'یک فایل فشرده سازگار با شبکه‌ها',
            ),
            ButtonSegment(
              value: AudioQuality.lossless,
              label: const Text('بدون افت کیفیت (فایل اصلی)'),
              tooltip: canLossless ? 'فایل اصلی ${audioFormatLabel(sound)}' : 'به فایل WAV، FLAC، AIFF یا Apple Lossless نیاز دارد',
              enabled: canLossless,
            ),
          ],
          selected: {quality},
          showSelectedIcon: false,
          style: const ButtonStyle(visualDensity: VisualDensity.compact, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
          onSelectionChanged: (s) => ref.read(composerProvider.notifier).setAudioQuality(s.single),
        ),
        TextButton(onPressed: () => showGuideSheet(context, 'audio', asset: 'audio.md'), child: const Text('راهنما')),
        // 1.3.1: cards. The picture of the video for networks that take only video.
        TextButton.icon(
          key: const Key('audio-card-design'),
          onPressed: () => showCardDesignerSheet(context, kind: CardKind.audio),
          icon: const Icon(Icons.palette_outlined, size: 16),
          label: const Text('طراحی تصویر ویدیو…'),
        ),
      ]),
      const SizedBox(height: Space.xs),
      Text(audioQualityExplanation(sound, quality, formats), style: context.text.bodySmall?.copyWith(color: nf.textMuted)),
    ]);
  }
}

/// What the chosen [quality] does with [source] on this device ([formats]:
/// what it can write, null while unknown).
String audioQualityExplanation(MediaAttachment source, AudioQuality quality, List<String>? formats) {
  final label = audioFormatLabel(source);
  if (quality == AudioQuality.lossless) {
    return 'Networks that take $label files get your original. Telegram, Discord, Matrix, Misskey, WordPress, Ghost and '
        'Odysee keep it byte for byte; Mastodon makes its own copy to play. The others get the Standard copy.';
  }
  final lossy = source.isLosslessAudio ? '' : ' Lossless needs a WAV, FLAC, AIFF or Apple Lossless file; this $label file is already compressed.';
  if (!standardNeedsCopy(source)) return 'فایل MP3 بدون تغییر به شبکه‌های پذیرنده صدا ارسال می‌شود.$lossy';
  if (formats == null) return 'نشرینو هنگام ذخیره فایل $label را یک‌بار تبدیل می‌کند.$lossy';
  return switch (standardAudioFormat(formats)) {
    'mp3' => 'هنگام ذخیره، یک فایل MP3 با کیفیت ۲۵۶ کیلوبیت بر ثانیه از $label ساخته می‌شود.$lossy',
    'm4a' => 'NEFORUM makes one M4A (AAC, 256 kbit/s) from your $label file when you save. Phones and Macs have no MP3 '
        'encoder, so they make M4A, which the networks that take sound play just the same.$lossy',
    _ => 'این دستگاه امکان تبدیل صدا ندارد؛ شبکه‌های سازگار با $label فایل اصلی را دریافت می‌کنند.$lossy',
  };
}
