import 'package:flutter/material.dart';
import 'package:neforum_core/neforum_core.dart';

import '../theme/tokens.dart';

enum Tone { neutral, accent, success, warning, danger, info }

extension ToneColors on Tone {
  Color fg(NfColors nf) => switch (this) {
        Tone.neutral => nf.textMuted,
        Tone.accent => nf.accent,
        Tone.success => nf.success,
        Tone.warning => nf.warning,
        Tone.danger => nf.danger,
        Tone.info => nf.info,
      };

  Color bg(NfColors nf) => switch (this) {
        Tone.neutral => nf.surfaceSunken,
        Tone.accent => nf.accentSoft,
        Tone.success => nf.successSoft,
        Tone.warning => nf.warningSoft,
        Tone.danger => nf.dangerSoft,
        Tone.info => nf.infoSoft,
      };
}

/// Small rounded status label: `● Published`, `Scheduled`, `Needs you`.
class StatusPill extends StatelessWidget {
  const StatusPill(this.label, {super.key, this.tone = Tone.neutral, this.icon, this.dot = false, this.dense = false});

  final String label;
  final Tone tone;
  final IconData? icon;
  final bool dot;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final nf = context.nf;
    final fg = tone.fg(nf);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: dense ? 7 : 9, vertical: dense ? 2.5 : 4),
      decoration: BoxDecoration(color: tone.bg(nf), borderRadius: Radii.rPill),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (dot) ...[
          Container(width: 6, height: 6, decoration: BoxDecoration(color: fg, shape: BoxShape.circle)),
          SizedBox(width: dense ? 5 : 6),
        ] else if (icon != null) ...[
          Icon(icon, size: dense ? 12 : 13, color: fg),
          SizedBox(width: dense ? 4 : 5),
        ],
        Text(label, style: context.text.labelSmall?.copyWith(color: fg, fontSize: dense ? 10.5 : 11.5, letterSpacing: 0.2)),
      ]),
    );
  }
}

/// How an account publishes, as a pill.
class TierBadge extends StatelessWidget {
  const TierBadge(this.tier, {super.key, this.dense = true});
  final PlatformTier tier;
  final bool dense;

  @override
  Widget build(BuildContext context) => StatusPill(
        tierShortLabel(tier),
        tone: tierTone(tier),
        icon: tierIcon(tier),
        dense: dense,
      );
}

String tierShortLabel(PlatformTier t) => switch (t) {
      PlatformTier.openApi => 'خودکار',
      PlatformTier.byokApi => 'کلیدهای شما',
      PlatformTier.handoff => 'انتشار دستی',
      PlatformTier.webSession => 'نشست وب',
    };

String tierDescription(PlatformTier t) => switch (t) {
      PlatformTier.openApi => 'انتشار خودکار از طریق API عمومی شبکه؛ بدون هزینه یا بررسی طبق قابلیت فعلی شبکه.',
      PlatformTier.byokApi => 'انتشار خودکار با API رسمی و برنامه توسعه‌دهنده شما؛ تابع سهمیه شبکه.',
      PlatformTier.handoff => 'برنامه پست را آماده و متن را کپی می‌کند و مقصد را باز می‌کند؛ انتشار با تأیید شما انجام می‌شود.',
      PlatformTier.webSession => 'آزمایشی: از نشست ورود وب استفاده می‌کند؛ ممکن است از کار بیفتد یا با شرایط استفاده شبکه ناسازگار باشد.',
    };

Tone tierTone(PlatformTier t) => switch (t) {
      PlatformTier.openApi => Tone.success,
      PlatformTier.byokApi => Tone.info,
      PlatformTier.handoff => Tone.warning,
      PlatformTier.webSession => Tone.danger,
    };

IconData tierIcon(PlatformTier t) => switch (t) {
      PlatformTier.openApi => Icons.bolt_rounded,
      PlatformTier.byokApi => Icons.key_rounded,
      PlatformTier.handoff => Icons.ios_share_rounded,
      PlatformTier.webSession => Icons.science_outlined,
    };

/// Labels and tones for post and target status.
(String, Tone, IconData) postStatusStyle(PostStatus s) => switch (s) {
      PostStatus.draft => ('پیش‌نویس', Tone.neutral, Icons.edit_note_rounded),
      PostStatus.scheduled => ('زمان‌بندی‌شده', Tone.accent, Icons.schedule_rounded),
      PostStatus.publishing => ('در حال انتشار', Tone.info, Icons.sync_rounded),
      PostStatus.published => ('منتشرشده', Tone.success, Icons.check_circle_rounded),
      PostStatus.partial => ('نیازمند اقدام', Tone.warning, Icons.pending_actions_rounded),
      PostStatus.failed => ('ناموفق', Tone.danger, Icons.error_rounded),
      PostStatus.cancelled => ('لغوشده', Tone.neutral, Icons.block_rounded),
    };

/// A scheduled post some of whose networks already have it (the earlier
/// times of a post with a different time per network).
bool isPartlyPublished(Post p) =>
    p.status == PostStatus.scheduled && p.targets.any((t) => t.status == TargetStatus.published || t.status == TargetStatus.handedOff);

/// [postStatusStyle] for [p] itself: a post that [isPartlyPublished] reads
/// "Partly published".
(String, Tone, IconData) postStatusStyleOf(Post p) =>
    isPartlyPublished(p) ? ('انتشار جزئی', Tone.accent, Icons.timelapse_rounded) :
    p.status == PostStatus.published && p.targets.isNotEmpty && p.targets.every((t) => t.status == TargetStatus.skipped)
        ? ('صرف‌نظر شده', Tone.neutral, Icons.remove_rounded)
        : postStatusStyle(p.status);

(String, Tone, IconData) targetStatusStyle(TargetStatus s) => switch (s) {
      TargetStatus.pending => ('در صف', Tone.neutral, Icons.more_horiz_rounded),
      TargetStatus.publishing => ('در حال انتشار', Tone.info, Icons.sync_rounded),
      TargetStatus.published => ('منتشرشده', Tone.success, Icons.check_rounded),
      TargetStatus.failed => ('ناموفق', Tone.danger, Icons.close_rounded),
      TargetStatus.awaitingHandoff => ('برای انتشار بزنید', Tone.warning, Icons.touch_app_rounded),
      TargetStatus.handedOff => ('تحویل داده شد', Tone.success, Icons.ios_share_rounded),
      TargetStatus.skipped => ('صرف‌نظر شده', Tone.neutral, Icons.remove_rounded),
      TargetStatus.heldByPlatform => ('زمان‌بندی در شبکه', Tone.accent, Icons.cloud_done_rounded),
      TargetStatus.cancelled => ('لغوشده', Tone.neutral, Icons.block_rounded),
    };
