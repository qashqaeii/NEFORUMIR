import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:neforum_core/neforum_core.dart' hide Visibility;

import '../../state/account_connection.dart';
import '../../state/composer.dart';
import '../../state/providers.dart';
import '../../state/sign_in_risks.dart';
import '../../state/sign_in_view.dart';
import '../../widgets/layout.dart';
import '../../widgets/post_card.dart';
import '../accounts/sign_in_risk_notes.dart';
import '../activity/time_format.dart';
import '../compose/open_in_composer.dart';
import '../compose/schedule_sheet.dart';
import '../router.dart';

/// The actions that make sense for [p] in lists and detail views.
List<PostMenuAction> postMenuActions(BuildContext context, WidgetRef ref, Post p) {
  final actions = ref.read(postActionsProvider);
  final editable = p.status == PostStatus.draft || p.status == PostStatus.scheduled;
  return [
    if (editable)
      PostMenuAction('ویرایش', Icons.edit_outlined, () {
        openPostInComposer(context, ref, p);
        context.go(AppSection.compose.path);
      }),
    if (editable)
      PostMenuAction('انتشار اکنون', Icons.send_rounded, () async {
        final done = await guardHeldCopies(context, () => actions.publishExisting(p.id));
        if (done != null && context.mounted) showPublishedToast(context, done);
      }),
    if (editable)
      PostMenuAction(p.status == PostStatus.scheduled ? 'تغییر زمان انتشار' : 'زمان‌بندی', Icons.schedule_rounded, () async {
        final when = await showScheduleSheet(context, initial: p.scheduledAt, post: p);
        if (when == null || !context.mounted) return;
        if (when == kClearSchedule) {
          final done = await guardHeldCopies(context, () => actions.unschedule(p));
          if (done != null && context.mounted) showToast(context, 'به پیش‌نویس منتقل شد', icon: Icons.inventory_2_outlined);
        } else {
          // Nothing moves to where it misses a network without the person being told.
          final risks = signInRisksOfReschedule(
            p,
            when,
            accounts: ref.read(accountListProvider),
            statuses: ref.read(signInStatusesProvider).value ?? const {},
            registry: ref.read(registryProvider),
            settings: ref.read(settingsProvider),
            now: ref.read(signInClockProvider)(),
          );
          if (!await confirmSignInRisks(context, risks) || !context.mounted) return;
          final done = await guardHeldCopies(context, () => actions.reschedule(p, when));
          if (done != null && context.mounted) {
            final format = TimeFormatting.from(ref.read(settingsProvider), context);
            showToast(context, 'زمان‌بندی برای ${format.scheduled(when)}', icon: Icons.event_available_rounded);
          }
        }
      }),
    if (p.status == PostStatus.scheduled)
      PostMenuAction('انتقال به پیش‌نویس', Icons.inventory_2_outlined, () async {
        final done = await guardHeldCopies(context, () => actions.unschedule(p));
        if (done != null && context.mounted) showToast(context, 'به پیش‌نویس منتقل شد', icon: Icons.inventory_2_outlined);
      }),
    PostMenuAction('تکثیر به‌عنوان پست جدید', Icons.copy_all_rounded, () {
      duplicatePostInComposer(context, ref, p);
      context.go(AppSection.compose.path);
    }),
    PostMenuAction('حذف', Icons.delete_outline_rounded, () => confirmDeletePost(context, ref, p), destructive: true),
  ];
}

Future<bool> confirmDeletePost(BuildContext context, WidgetRef ref, Post p) async {
  final published = p.targets.any((t) => t.status == TargetStatus.published);
  final ok = await confirmDialog(
    context,
    title: 'این پست حذف شود؟',
    message: published
        ? 'این پست فقط از نشرینو حذف می‌شود. نسخه‌های منتشرشده در شبکه‌ها باقی می‌مانند و باید در همان شبکه حذف شوند.'
        : 'این عملیات قابل بازگشت نیست.',
    confirmLabel: 'حذف',
    destructive: true,
  );
  if (!ok) return false;
  final actions = ref.read(postActionsProvider);
  // Taking back the copies the networks hold for their own scheduling goes
  // over the network and can take a few seconds: say so at once.
  if (p.hasHeldTargets && context.mounted) {
    showToast(context, 'در حال حذف نسخه‌های زمان‌بندی‌شده از شبکه‌ها…', icon: Icons.hourglass_top_rounded);
  }
  try {
    await actions.delete(p);
  } on HeldCopiesException catch (e) {
    if (!context.mounted) return false;
    final anyway = await confirmDialog(
      context,
      title: 'هنوز در ${e.platforms.join(', ')} زمان‌بندی شده است',
      message: '${e.message}\n\nبا وجود این از نشرینو حذف شود؟ نسخه زمان‌بندی‌شده در مقصد همچنان منتشر خواهد شد.',
      confirmLabel: 'حذف از نشرینو با وجود هشدار',
      destructive: true,
    );
    if (!anyway) return false;
    await actions.delete(p, force: true);
  }
  if (context.mounted) showToast(context, 'پست حذف شد', icon: Icons.delete_outline_rounded);
  return true;
}

/// Runs [action]. When a platform still holds a copy NEFORUM could not take
/// back, explains that instead of failing silently; returns null then.
Future<T?> guardHeldCopies<T>(BuildContext context, Future<T> Function() action) async {
  try {
    return await action();
  } on HeldCopiesException catch (e) {
    if (context.mounted) await showHeldCopiesDialog(context, e);
    return null;
  }
}

Future<void> showHeldCopiesDialog(BuildContext context, HeldCopiesException e) => showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.cloud_off_rounded),
        title: Text('هنوز در ${e.platforms.join(', ')} زمان‌بندی شده است'),
        content: Text(e.message),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('باشه'))],
      ),
    );

void showPublishedToast(BuildContext context, Post p) {
  final ok = p.targets.where((t) => t.status == TargetStatus.published || t.status == TargetStatus.handedOff).length;
  final failed = p.targets.where((t) => t.status == TargetStatus.failed).length;
  final waiting = p.targets.where((t) => t.status == TargetStatus.awaitingHandoff).length;
  final cancelled = p.targets.where((t) => t.status == TargetStatus.cancelled).length;
  final parts = ['انتشار موفق در $ok مقصد', if (failed > 0) '$failed ناموفق', if (cancelled > 0) '$cancelled لغوشده', if (waiting > 0) '$waiting در انتظار اقدام شما'];
  showToast(context, parts.join(' · '), icon: failed > 0 ? Icons.error_outline_rounded : Icons.check_circle_rounded);
}
