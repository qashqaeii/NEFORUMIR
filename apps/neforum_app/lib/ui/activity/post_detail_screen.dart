import 'persian_date.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:neforum_core/neforum_core.dart' hide Visibility;
import 'package:url_launcher/url_launcher.dart';

import '../../state/composer.dart';
import '../../state/providers.dart';
import '../../state/publishing_order.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../../widgets/account_avatar.dart';
import '../../widgets/badges.dart';
import '../../widgets/buttons.dart';
import '../../widgets/layout.dart';
import '../../widgets/media_thumb.dart';
import '../../widgets/publish_progress.dart';
import '../../widgets/surfaces.dart';
import '../compose/rich_text.dart';
import '../queue/post_menu.dart';
import '../router.dart';
import 'schedule_summary.dart';
import '../shell/app_backdrop.dart';
import 'time_format.dart';

/// Everything about one post: text, media and every network's outcome.
class PostDetailScreen extends ConsumerWidget {
  const PostDetailScreen({super.key, required this.postId});
  final String postId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nf = context.nf;
    final post = ref.watch(postByIdProvider(postId));
    final loading = ref.watch(postsProvider).isLoading && post == null;
    void back() => ref.read(navHistoryProvider).stepBackTo(AppSection.activity.path);

    final backButton = Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        onPressed: back,
        icon: const Icon(Icons.arrow_back_rounded, size: 18),
        label: const Text('فعالیت‌ها'),
        style: TextButton.styleFrom(foregroundColor: nf.textMuted),
      ),
    );

    if (loading) return const Center(child: CircularProgressIndicator());
    if (post == null) {
      return PageBody(maxWidth: 860, children: [
        backButton,
        const EmptyState(
          icon: Icons.search_off_rounded,
          title: 'این پست دیگر در برنامه وجود ندارد',
          body: 'پست توسط شما یا طبق تنظیمات نگهداری تاریخچه حذف شده است.',
        ),
      ]);
    }

    final (label, tone, icon) = postStatusStyleOf(post);
    final format = TimeFormatting.of(context, ref);
    final registry = ref.watch(registryProvider);
    String? networkOf(String accountId) {
      final a = ref.watch(accountByIdProvider(accountId));
      return a == null ? null : registry.descriptor(a.platformId)?.name ?? a.displayName;
    }

    final summary = scheduleSummary(post, networkOf: networkOf, format: format);
    final timeLine = switch (post.status) {
      PostStatus.scheduled when summary != null => summary,
      PostStatus.scheduled when post.scheduledAt != null => 'زمان انتشار: ${format.scheduled(post.scheduledAt!)}',
      PostStatus.draft => 'پیش‌نویس · ویرایش ${format.moment(post.updatedAt)}',
      PostStatus.publishing => 'شروع ${format.moment(post.updatedAt)}',
      PostStatus.failed => 'آخرین تلاش ${format.moment(post.updatedAt)}',
      PostStatus.cancelled => 'لغوشده ${format.moment(post.updatedAt)}',
      _ => 'منتشرشده ${format.moment(post.updatedAt)}',
    };
    final publishing = ref.watch(activePublishingProvider)[post.id];
    final style = context.text.bodyLarge!.copyWith(height: 1.55);
    // 1.4.3: the networks in the publishing order, as a run takes them.
    final targets = ref.watch(publishingSequenceProvider).targets(post.targets);

    return Scaffold(
      // Over a background picture the page lets it show, as the others do.
      backgroundColor: AppBackdrop.activeOf(context) ? Colors.transparent : nf.bg,
      body: PageBody(maxWidth: 860, children: [
        backButton,
        const SizedBox(height: Space.md),
        Row(children: [
          StatusPill(label, tone: tone, icon: icon),
          const SizedBox(width: Space.md),
          Expanded(child: Text(timeLine, style: context.text.bodyMedium?.copyWith(color: nf.textMuted))),
        ]),
        PublishRunStatus(post: post, padding: const EdgeInsets.only(top: Space.md)),
        const SizedBox(height: Space.lg),
        NfCard(
          padding: const EdgeInsets.all(Space.xl),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if ((post.title ?? '').isNotEmpty) ...[
              Text(post.title!, style: context.text.headlineSmall),
              const SizedBox(height: Space.md),
            ],
            if (post.contentWarning != null) ...[
              StatusPill('هشدار محتوا: ${post.contentWarning}', tone: Tone.warning, icon: Icons.warning_amber_rounded),
              const SizedBox(height: Space.md),
            ],
            SelectableText.rich(TextSpan(style: style, children: highlightSpans(post.text.isEmpty ? '(بدون متن)' : post.text, style, nf))),
            if (post.media.isNotEmpty) ...[
              const SizedBox(height: Space.lg),
              Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
                for (final m in post.media)
                  GestureDetector(
                    onTap: () => _viewMedia(context, m),
                    child: MouseRegion(cursor: SystemMouseCursors.zoomIn, child: MediaThumb(m, size: 120)),
                  ),
              ]),
            ],
            if (post.link != null || post.tags.isNotEmpty) ...[
              const SizedBox(height: Space.lg),
              Wrap(spacing: Space.xs + 2, runSpacing: Space.xs + 2, children: [
                if (post.link != null) StatusPill(post.link!, tone: Tone.info, icon: Icons.link_rounded),
                for (final t in post.tags) StatusPill('#$t', tone: Tone.accent),
              ]),
            ],
          ]),
        ),
        const SizedBox(height: Space.x3),
        SectionHeader('شبکه‌ها', subtitle: '${post.targets.length} مقصد'),
        const SizedBox(height: Space.md),
        NfCard(
          padding: EdgeInsets.zero,
          child: Column(children: [
            for (var i = 0; i < targets.length; i++) ...[
              if (i > 0) Divider(height: 1, color: nf.hairline),
              _TargetRow(post: post, target: targets[i]),
            ],
          ]),
        ),
        const SizedBox(height: Space.x3),
        Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
          if (publishing != null)
            OutlinedButton.icon(
              onPressed: publishing.isCancelled ? null : () => ref.read(postActionsProvider).cancelPublishing(post.id),
              icon: const Icon(Icons.block_rounded, size: 18),
              label: Text(publishing.isCancelled ? 'در حال لغو…' : 'لغو انتشار'),
            ),
          for (final a in postMenuActions(context, ref, post).where((a) => !a.destructive))
            OutlinedButton.icon(onPressed: a.onSelected, icon: Icon(a.icon, size: 18), label: Text(a.label)),
          OutlinedButton.icon(
            onPressed: () async {
              if (await confirmDeletePost(context, ref, post)) back();
            },
            icon: Icon(Icons.delete_outline_rounded, size: 18, color: nf.danger),
            label: Text('حذف', style: TextStyle(color: nf.danger)),
          ),
        ]),
      ]),
    );
  }

  void _viewMedia(BuildContext context, MediaAttachment m) {
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.black,
        clipBehavior: Clip.antiAlias,
        child: Stack(children: [
          InteractiveViewer(child: MediaThumb(m, size: MediaQuery.sizeOf(context).height * 0.7, aspect: m.aspectRatio ?? 1, fit: BoxFit.contain, radius: BorderRadius.zero)),
          PositionedDirectional(end: 8, top: 8, child: IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded, color: Colors.white), tooltip: 'بستن')),
          if ((m.altText ?? '').isNotEmpty)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                color: Colors.black54,
                padding: const EdgeInsets.all(Space.md),
                child: Text(m.altText!, style: const TextStyle(color: Colors.white)),
              ),
            ),
        ]),
      ),
    );
  }
}

/// What a target's [PublishResult.additionalRemoteIds] stand for: the frames
/// of a story ([placement] story, after the first) or the story next to the
/// feed post (Post + Story).
String copiesLabel(PostPlacement placement, int additional) => placement == PostPlacement.story
    ? 'انتشار به‌صورت استوری ${additional + 1} قابی'
    : 'انتشار همراه استوری $additional قابی';

/// What of a target that broke off is live: "2 of the thread's parts are",
/// "The first 3 posts are".
String _liveCount(PostTarget t) {
  final r = t.result!;
  if (r.seriesRemoteIds.isNotEmpty || (r.remoteId != null && r.threadRemoteIds.isEmpty)) {
    final n = 1 + r.seriesRemoteIds.length;
    return n == 1 ? '۱ پست' : '$n پست';
  }
  final n = r.threadRemoteIds.length;
  return n == 1 ? '۱ بخش رشته' : '$n بخش رشته';
}

class _TargetRow extends ConsumerStatefulWidget {
  const _TargetRow({required this.post, required this.target});
  final Post post;
  final PostTarget target;

  @override
  ConsumerState<_TargetRow> createState() => _TargetRowState();
}

class _TargetRowState extends ConsumerState<_TargetRow> {
  bool _details = false;
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } on HeldCopiesException catch (e) {
      if (mounted) await showHeldCopiesDialog(context, e);
    } on Object catch (e) {
      if (mounted) showToast(context, 'انجام عملیات ناموفق بود: $e', icon: Icons.error_outline_rounded);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final nf = context.nf;
    final t = widget.target;
    final a = ref.watch(accountByIdProvider(t.accountId));
    final d = a == null ? null : ref.watch(registryProvider).descriptor(a.platformId);
    // This process is posting to it right now: what it is doing, with the same
    // figures the sheet shows.
    final live = ref.watch(publishProgressOfProvider(widget.post.id));
    TargetProgress? running;
    for (final r in live?.targets ?? const <TargetProgress>[]) {
      if (r.accountId == t.accountId && !r.finished) running = r;
    }
    final (label, tone, icon) = targetStatusStyle(running?.stage != null ? TargetStatus.publishing : t.status);
    final err = running == null ? t.result?.error : null;
    final url = t.result?.remoteUrl;
    final actions = ref.read(postActionsProvider);
    final format = TimeFormatting.of(context, ref);
    // This network's own time, not the post's last change.
    final due = widget.post.dueAtFor(t);
    final (String? timeLabel, DateTime? timeAt) = switch (t.status) {
      // Its own time when the post has a different time per network.
      TargetStatus.pending when widget.post.status == PostStatus.scheduled && due != null && t.attempts == 0 => ('زمان انتشار', due),
      TargetStatus.published => ('منتشرشده', t.result?.publishedAt ?? t.lastAttemptAt),
      TargetStatus.handedOff => ('انتشار دستی', t.lastAttemptAt),
      TargetStatus.failed || TargetStatus.cancelled => ('آخرین تلاش', t.lastAttemptAt),
      _ => (null, null),
    };
    final busyElsewhere = ref.watch(activePublishingProvider).containsKey(widget.post.id);

    final buttons = <Widget>[
      if (url != null && t.status == TargetStatus.published)
        TextButton.icon(onPressed: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication), icon: const Icon(Icons.open_in_new_rounded, size: 16), label: const Text('باز کردن')),
      if (t.status == TargetStatus.awaitingHandoff) ...[
        FilledButton.icon(onPressed: _busy ? null : () => _run(() => actions.runHandoff(widget.post.id, t.accountId)), icon: const Icon(Icons.ios_share_rounded, size: 16), label: const Text('انتشار دستی اکنون')),
        TextButton(onPressed: _busy ? null : () => _run(() => actions.markHandedOff(widget.post.id, t.accountId)), child: const Text('علامت‌گذاری به‌عنوان منتشرشده')),
      ],
      if (t.status == TargetStatus.handedOff)
        TextButton(onPressed: _busy ? null : () => _run(() => actions.markHandedOff(widget.post.id, t.accountId, done: false)), child: const Text('علامت‌گذاری به‌عنوان منتشرنشده')),
      if (needsRetry(t) && !busyElsewhere)
        OutlinedButton.icon(
          onPressed: _busy ? null : () => _run(() => actions.publishExisting(widget.post.id, accountIds: {t.accountId})),
          icon: const Icon(Icons.refresh_rounded, size: 16),
          label: const Text('تلاش مجدد'),
        ),
    ];

    return Padding(
      padding: const EdgeInsets.all(Space.lg),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (a != null) AccountAvatar(a, size: 38) else const Icon(Icons.person_off_outlined),
          const SizedBox(width: Space.md),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(spacing: Space.sm, runSpacing: Space.xs, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text(d?.name ?? 'حساب حذف‌شده', style: context.text.titleSmall),
                StatusPill(label, tone: tone, icon: icon, dense: true),
              ]),
              Text(a?.handle ?? (a?.platformId == 'youtube_posts' && a?.displayName == 'YouTube Posts' ? 'پست‌های یوتیوب' : a?.displayName) ?? '', style: context.text.bodySmall?.copyWith(color: nf.textFaint)),
              if (timeLabel != null && timeAt != null && running == null) Text('$timeLabel ${format.moment(timeAt)}', style: context.text.bodySmall?.copyWith(color: nf.textMuted)),
              if (running != null) ...[
                const SizedBox(height: Space.xs),
                TargetProgressLine(running, reportedAt: live?.at),
              ],
              // Automatic posting filled the page in without a confirmed post.
              if (t.status == TargetStatus.awaitingHandoff && t.handoffNote != null) ...[
                const SizedBox(height: Space.xs + 2),
                Text(t.handoffNote!, style: context.text.bodySmall?.copyWith(color: nf.warning)),
              ],
              // 1.4.1: something about a post that went (YouTube refused the thumbnail).
              if (t.result?.notice case final notice? when err == null) ...[
                const SizedBox(height: Space.xs + 2),
                Text(notice, style: context.text.bodySmall?.copyWith(color: nf.warning)),
              ],
              if (err != null) ...[
                const SizedBox(height: Space.xs + 2),
                Text(err.message, style: context.text.bodySmall?.copyWith(color: nf.danger)),
                // Retry posts only the rest when NEFORUM knows what is live;
                // otherwise no Retry: it would post the live copies again.
                if (t.canResume)
                  Text('${persianDigits(_liveCount(t))} در ${d?.name ?? 'شبکه مقصد'} منتشر شده است؛ تلاش مجدد فقط موارد باقی‌مانده را ارسال می‌کند.', style: context.text.bodySmall)
                else if (t.isPartlyLive)
                  Text('بخشی از پست در ${d?.name ?? 'شبکه مقصد'} منتشر شده است؛ نشرینو آن را دوباره ارسال نمی‌کند. موارد باقی‌مانده را به‌عنوان پست جدید منتشر کنید.', style: context.text.bodySmall),
              ] else if (t.isHeldByPlatform && t.result?.scheduledFor != null) ...[
                const SizedBox(height: Space.xs),
                Text(
                  '${d?.name ?? 'شبکه مقصد'} این پست را در ${format.exactTime(t.result!.scheduledFor!)} حتی با دستگاه خاموش منتشر می‌کند. ویرایش یا حذف در نشرینو، نسخه زمان‌بندی‌شده را پس می‌گیرد.',
                  style: context.text.bodySmall,
                ),
              ] else if (t.result?.seriesRemoteIds.isNotEmpty ?? false) ...[
                const SizedBox(height: Space.xs),
                Text('در قالب ${persianDigits(t.result!.seriesRemoteIds.length + 1)} پست پی‌درپی منتشر شد', style: context.text.bodySmall),
              ] else if (t.result?.threadRemoteIds.isNotEmpty ?? false) ...[
                const SizedBox(height: Space.xs),
                Text('به‌صورت رشته ${persianDigits(t.result!.threadRemoteIds.length)} بخشی منتشر شد', style: context.text.bodySmall),
              ] else if (t.result?.additionalRemoteIds.isNotEmpty ?? false) ...[
                const SizedBox(height: Space.xs),
                Text(copiesLabel(placementOfExtra(t.overrides.extra), t.result!.additionalRemoteIds.length), style: context.text.bodySmall),
              ],
              if (t.attempts > 1) Text('${persianDigits(t.attempts)} تلاش', style: context.text.bodySmall?.copyWith(color: nf.textFaint, fontSize: 11)),
            ]),
          ),
          if (_busy) const Padding(padding: EdgeInsets.all(Space.sm), child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))),
        ]),
        if (buttons.isNotEmpty) ...[
          const SizedBox(height: Space.sm),
          Padding(padding: const EdgeInsetsDirectional.only(start: 50), child: Wrap(spacing: Space.sm, runSpacing: Space.xs, children: buttons)),
        ],
        if (err != null) ...[
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 42),
            child: TextButton.icon(
              onPressed: () => setState(() => _details = !_details),
              icon: Icon(_details ? Icons.expand_less_rounded : Icons.expand_more_rounded, size: 18),
              label: const Text('جزئیات فنی'),
              style: TextButton.styleFrom(foregroundColor: nf.textMuted),
            ),
          ),
          AnimatedSize(
            duration: Motion.medium,
            child: !_details
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsetsDirectional.only(start: 50),
                    child: NfWell(
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(
                          child: SelectableText(
                            'kind: ${err.kind.name}\nretryable: ${err.retryable}${err.statusCode == null ? '' : '\nHTTP ${err.statusCode}'}${err.raw == null ? '' : '\n\n${err.raw}'}',
                            style: monoStyle(context, size: 11.5),
                          ),
                        ),
                        ToolButton(
                          icon: Icons.copy_rounded,
                          tooltip: 'کپی',
                          size: 32,
                          onPressed: () => Clipboard.setData(ClipboardData(text: '${err.message}\n${err.kind.name} ${err.statusCode ?? ''}\n${err.raw ?? ''}')),
                        ),
                      ]),
                    ),
                  ),
          ),
        ],
      ]),
    );
  }
}
