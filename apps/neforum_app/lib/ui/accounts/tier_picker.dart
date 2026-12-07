import 'package:flutter/material.dart';
import 'package:neforum_core/neforum_core.dart' hide Visibility;

import '../../theme/tokens.dart';
import '../../widgets/badges.dart';
import '../../widgets/buttons.dart';
import '../../widgets/surfaces.dart';

/// Step 2: choose how NEFORUM should reach the platform.
class TierPicker extends StatefulWidget {
  const TierPicker({super.key, required this.descriptor, required this.onPick});
  final PlatformDescriptor descriptor;
  final ValueChanged<PlatformTier> onPick;

  @override
  State<TierPicker> createState() => _TierPickerState();
}

class _TierPickerState extends State<TierPicker> {
  late PlatformTier _tier = widget.descriptor.defaultTier;

  static const _order = [PlatformTier.openApi, PlatformTier.byokApi, PlatformTier.handoff, PlatformTier.webSession];

  static String _headline(PlatformTier t) => switch (t) {
        PlatformTier.openApi => 'انتشار خودکار',
        PlatformTier.byokApi => 'استفاده از کلیدهای توسعه‌دهنده شما',
        PlatformTier.handoff => 'انتقال به برنامه مقصد',
        PlatformTier.webSession => 'انتشار از طریق وب (آزمایشی)',
      };

  @override
  Widget build(BuildContext context) {
    final nf = context.nf;
    final d = widget.descriptor;
    final tiers = _order.where(d.supportsTier).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final t in tiers) ...[
        NfCard(
          selected: _tier == t,
          // Its radio button marks the choice.
          selectionBadge: false,
          onTap: () => setState(() => _tier = t),
          padding: const EdgeInsets.all(Space.lg),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: AnimatedSwitcher(
                duration: Motion.fast,
                child: Icon(
                  _tier == t ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                  key: ValueKey(_tier == t),
                  color: _tier == t ? nf.accent : nf.textFaint,
                ),
              ),
            ),
            const SizedBox(width: Space.md),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Wrap(spacing: Space.sm, runSpacing: Space.xs, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  Text(_headline(t), style: context.text.titleMedium),
                  TierBadge(t),
                  if (t == d.defaultTier) const StatusPill('پیشنهادی', tone: Tone.accent, icon: Icons.star_rounded, dense: true),
                ]),
                const SizedBox(height: Space.xs + 2),
                Text(tierDescription(t), style: context.text.bodyMedium?.copyWith(color: nf.textMuted)),
                if (t != PlatformTier.handoff) ...[
                  const SizedBox(height: Space.md),
                  _Fact(icon: Icons.person_outline_rounded, text: d.accountRequirements),
                  _Fact(icon: Icons.payments_outlined, text: d.apiCostSummary),
                  for (final q in d.defaultQuotas.where((q) => q.appliesToTier == null || q.appliesToTier == t).take(3))
                    _Fact(icon: Icons.speed_rounded, text: '${q.limit} در هر ${_window(q.window)}: ${q.note}'),
                ] else ...[
                  const SizedBox(height: Space.md),
                  const _Fact(icon: Icons.verified_user_outlined, text: 'بدون نیاز به کلید، حساب تجاری یا بررسی؛ با حساب عادی کار می‌کند.'),
                  const _Fact(icon: Icons.touch_app_outlined, text: 'هر پست به تأیید شما در برنامه مقصد نیاز دارد؛ انتشار کاملاً خودکار نیست.'),
                ],
              ]),
            ),
          ]),
        ),
        const SizedBox(height: Space.md),
      ],
      const SizedBox(height: Space.sm),
      Align(
        alignment: Alignment.centerRight,
        child: PrimaryAction(label: 'ادامه', icon: Icons.arrow_forward_rounded, onPressed: () => widget.onPick(_tier)),
      ),
    ]);
  }

  static String _window(Duration w) {
    if (w.inDays >= 28) return 'ماه';
    if (w.inDays >= 1) return w.inDays == 1 ? 'روز' : '${w.inDays} روز';
    if (w.inHours >= 1) return w.inHours == 1 ? 'ساعت' : '${w.inHours} ساعت';
    if (w.inMinutes >= 1) return '${w.inMinutes} دقیقه';
    return '${w.inSeconds} ثانیه';
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final nf = context.nf;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.xs + 2),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 16, color: nf.textFaint),
        const SizedBox(width: Space.sm),
        Expanded(child: Text(text, style: context.text.bodySmall)),
      ]),
    );
  }
}
