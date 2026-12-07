import '../activity/time_format.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../state/composer.dart';
import '../../theme/tokens.dart';
import '../../widgets/buttons.dart';
import '../accounts/sign_in_risk_notes.dart';

/// Bottom bar of the composer: draft, readiness summary, schedule, post.
class ComposerActionBar extends ConsumerWidget {
  const ComposerActionBar({
    super.key,
    required this.onSaveDraft,
    required this.onSchedule,
    required this.onPublish,
    required this.onShowProblems,
    this.onHideKeyboard,
    this.busy = false,
  });

  final VoidCallback onSaveDraft;
  final VoidCallback onSchedule;
  final VoidCallback onPublish;
  final VoidCallback onShowProblems;

  /// Set while the on-screen keyboard is showing (phones and tablets): adds
  /// a "Hide keyboard" button. The bar sits right above the keyboard.
  final VoidCallback? onHideKeyboard;
  final bool busy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nf = context.nf;
    final c = ref.watch(composerProvider);
    final r = ref.watch(composerReadinessProvider);
    final compact = context.isCompact;
    final targets = r.ready + r.handoff + r.blocked;
    final when = c.scheduledAt;

    String labelFor({required bool short}) {
      if (when != null && c.schedulesEachTarget) return 'زمان‌بندی';
      if (when != null) return short ? 'زمان‌بندی' : 'زمان‌بندی برای ${const TimeFormatting().scheduled(when)}';
      if (targets == 0) return 'انتشار';
      return 'انتشار در $targets حساب';
    }

    String? why;
    if (c.isEmpty) {
      why = 'ابتدا متن بنویسید یا رسانه اضافه کنید';
    } else if (targets == 0) {
      why = 'حداقل یک حساب مقصد انتخاب کنید';
    } else if (r.blocked > 0) {
      why = '${r.blocked} شبکه نیازمند بررسی است؛ پیش‌نمایش‌ها را ببینید';
    }

    final summary = Wrap(spacing: Space.md, runSpacing: Space.xs, crossAxisAlignment: WrapCrossAlignment.center, children: [
      if (r.ready > 0) _Dot(color: nf.success, label: '${r.ready} آماده'),
      if (r.handoff > 0) _Dot(color: nf.warning, label: '${r.handoff} انتشار دستی'),
      if (r.blocked > 0)
        InkWell(
          onTap: onShowProblems,
          borderRadius: Radii.rSm,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
            child: _Dot(color: nf.danger, label: '${r.blocked} نیازمند بررسی', underline: true),
          ),
        ),
    ]);

    Widget scheduleFor({required bool short}) => when == null
        ? (compact
            ? IconButton.outlined(
                onPressed: busy ? null : onSchedule,
                tooltip: 'زمان‌بندی',
                icon: const Icon(Icons.schedule_rounded),
                style: IconButton.styleFrom(side: BorderSide(color: nf.hairline), minimumSize: const Size(44, 44)),
              )
            : PillButton(label: 'زمان‌بندی', icon: Icons.schedule_rounded, onPressed: busy ? null : onSchedule))
        : InputChip(
            avatar: Icon(Icons.schedule_rounded, size: 16, color: nf.accent),
            // With a time per network, [when] is the first of them.
            label: Text('${c.schedulesEachTarget ? 'از ' : ''}${(short ? DateFormat.MMMd() : DateFormat.MMMEd()).add_jm().format(when)}',
                maxLines: 1, overflow: TextOverflow.ellipsis),
            tooltip: c.schedulesEachTarget ? 'هر شبکه در زمان اختصاصی خود منتشر می‌شود' : null,
            onPressed: onSchedule,
            onDeleted: () => ref.read(composerProvider.notifier).setSchedule(null),
            side: BorderSide(color: nf.accent.withValues(alpha: 0.5)),
            backgroundColor: nf.accentSoft,
          );

    Widget postFor({required bool short}) => Tooltip(
      message: why ?? (when == null ? 'Ctrl+Enter' : 'افزودن به صف انتشار'),
      child: PrimaryAction(
        label: labelFor(short: short),
        icon: when == null ? Icons.send_rounded : Icons.event_available_rounded,
        loading: busy,
        compact: compact,
        expand: compact,
        onPressed: why == null ? onPublish : null,
      ),
    );

    final hideKeyboard = onHideKeyboard == null
        ? null
        : IconButton(onPressed: onHideKeyboard, tooltip: 'بستن صفحه‌کلید', icon: const Icon(Icons.keyboard_hide_rounded));

    final bar = Container(
      padding: EdgeInsets.fromLTRB(compact ? Space.lg : Space.xl, Space.md, compact ? Space.lg : Space.xl, Space.md),
      decoration: BoxDecoration(color: nf.bg, border: Border(top: BorderSide(color: nf.border))),
      child: compact
          ? Column(mainAxisSize: MainAxisSize.min, children: [
              // While typing, the summary gives its line back to the text.
              if (targets > 0 && hideKeyboard == null) Padding(padding: const EdgeInsets.only(bottom: Space.sm), child: summary),
              Row(children: [
                ?hideKeyboard,
                IconButton(onPressed: busy ? null : onSaveDraft, tooltip: 'ذخیره پیش‌نویس', icon: const Icon(Icons.save_outlined)),
                const SizedBox(width: Space.xs),
                if (when == null) scheduleFor(short: true) else Flexible(child: scheduleFor(short: true)),
                const SizedBox(width: Space.md),
                Expanded(child: postFor(short: true)),
              ]),
            ])
          // The composer column can be narrow on a wide window (previews take
          // the rest), so adapt to the bar's own width.
          : LayoutBuilder(builder: (context, box) {
              // A schedule adds a date chip and a longer button label.
              if (box.maxWidth < (when == null ? 460 : 780)) {
                return Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                  ?hideKeyboard,
                  IconButton(onPressed: busy ? null : onSaveDraft, tooltip: 'ذخیره پیش‌نویس', icon: const Icon(Icons.save_outlined)),
                  const Spacer(),
                  Flexible(flex: 3, child: scheduleFor(short: true)),
                  const SizedBox(width: Space.sm),
                  Flexible(flex: 3, child: postFor(short: true)),
                ]);
              }
              return Row(children: [
                if (hideKeyboard != null) ...[hideKeyboard, const SizedBox(width: Space.xs)],
                TextButton.icon(
                  onPressed: busy ? null : onSaveDraft,
                  icon: const Icon(Icons.save_outlined, size: 18),
                  label: const Text('ذخیره پیش‌نویس'),
                  style: TextButton.styleFrom(foregroundColor: nf.textMuted),
                ),
                const SizedBox(width: Space.md),
                Expanded(child: summary),
                const SizedBox(width: Space.md),
                scheduleFor(short: false),
                const SizedBox(width: Space.sm),
                postFor(short: false),
              ]);
            }),
    );
    // While typing on a phone, the warning gives its line back to the text, as
    // the summary does; Schedule still asks.
    if (hideKeyboard != null) return bar;
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [const ComposerSignInWarning(), bar]);
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color, required this.label, this.underline = false});
  final Color color;
  final String label;
  final bool underline;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: Space.xs + 2),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.labelMedium?.copyWith(
              color: context.nf.textMuted,
              decoration: underline ? TextDecoration.underline : null,
              decorationColor: color,
            ),
          ),
        ),
      ]);
}
