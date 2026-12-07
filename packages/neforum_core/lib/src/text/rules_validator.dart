import 'package:characters/characters.dart';

import '../model/audio.dart';
import '../model/media.dart';
import '../model/paragraph_media.dart';
import '../model/platform_descriptor.dart';
import '../model/poll.dart';
import '../model/post_variant.dart';
import '../model/validation.dart';
import 'text_counter.dart';

/// Generic checks derived purely from a [PlatformDescriptor]. Adapters add
/// platform-specific ones on top.
class RulesValidator {
  RulesValidator._();

  static List<ValidationIssue> validate(PostVariant v, PlatformDescriptor d, {PlatformTier? tier}) {
    final issues = <ValidationIssue>[];
    final t = d.text;
    final m = d.media;

    // --- text -----------------------------------------------------------
    final parts = v.isThread ? v.threadParts : [v.text];
    // A post sent section by section (paragraphs linked to their files) on a
    // network with threads is cut into messages of the right length by the
    // adapter.
    final cutBySections = v.hasParagraphMedia && m.paragraphMedia == ParagraphMediaStyle.sections && t.supportsThreads;
    // 1.4.4: an article a target opts into (an X Article) is not a post of
    // the network's usual length: that limit is not the article's.
    final optedArticle = v.hasArticle && d.articleOptionKey != null;
    if (t.maxLength != null && !cutBySections && !optedArticle) {
      for (var i = 0; i < parts.length; i++) {
        final n = TextCounter.count(parts[i], t);
        if (n > t.maxLength!) {
          issues.add(ValidationIssue.error(
            'text.too_long',
            '${parts.length > 1 ? 'بخش ${i + 1}' : 'متن'} برای ${d.name}: $n/${t.maxLength} کاراکتر',
            field: 'text',
          ));
        }
      }
    }
    final textEmpty = v.text.trim().isEmpty;
    if (textEmpty && v.media.isEmpty && (v.title ?? '').trim().isEmpty && (v.link ?? '').trim().isEmpty) {
      issues.add(const ValidationIssue.error('post.empty', 'محتوایی برای انتشار وجود ندارد', field: 'text'));
    }

    // --- title ----------------------------------------------------------
    if (t.titleRequired && (v.title ?? '').trim().isEmpty) {
      issues.add(ValidationIssue.error('title.required', 'پست‌های ${d.name} به عنوان نیاز دارند', field: 'title'));
    }
    if (t.titleMax != null && v.title != null && v.title!.length > t.titleMax!) {
      issues.add(ValidationIssue.error('title.too_long', 'عنوان: ${v.title!.length}/${t.titleMax} کاراکتر', field: 'title'));
    }

    // --- hashtags -------------------------------------------------------
    if (t.maxHashtags != null) {
      final inText = RegExp(r'(?<!\w)#\w+').allMatches(v.text).length;
      final total = t.hashtagsAsField ? v.tags.length : inText;
      if (total > t.maxHashtags!) {
        issues.add(ValidationIssue.warning('hashtags.too_many', '$total هشتگ؛ حداکثر مجاز در ${d.name}: ${t.maxHashtags}', field: 'text'));
      }
    }

    // --- media ----------------------------------------------------------
    final images = v.media.where((x) => x.isImage).toList();
    final videos = v.media.where((x) => x.isVideo).toList();
    if (m.requiresMedia && v.media.isEmpty) {
      // What the network takes, said as it is: a video upload is not a post.
      final need = m.maxImages == 0 && m.maxVideos > 0
          ? 'برای انتشار در ${d.name} یک ویدیو اضافه کنید'
          : m.maxVideos == 0 && m.maxImages > 0
              ? '${d.name} به حداقل یک تصویر نیاز دارد'
              : 'پست‌های ${d.name} به حداقل یک تصویر یا ویدیو نیاز دارند';
      issues.add(ValidationIssue.error('media.required', need, field: 'media'));
    }
    final sound = v.media.where((x) => x.isAudio).toList();
    if (sound.isNotEmpty) issues.addAll(_validateAudio(sound, v, d));
    if (!m.supportsAnyMedia && v.media.any((x) => !x.isAudio)) {
      issues.add(ValidationIssue.warning('media.unsupported', '${d.name} رسانه نمی‌پذیرد؛ رسانه ارسال نخواهد شد', field: 'media'));
    } else {
      // The limits apply to each post that carries media (one group unless
      // a thread places media in later parts). 1.4.4: an article's files are
      // not a social post's: no count per post (its serializer reports a
      // format's own limit, such as NPF's 30 photos).
      final groups = v.hasArticle ? const <List<MediaAttachment>>[] : v.mediaGroups;
      for (final group in groups) {
        final where = groups.length > 1 ? ' در یک پست' : '';
        final groupImages = group.where((x) => x.isImage).length;
        final groupVideos = group.where((x) => x.isVideo).length;
        if (groupImages > m.maxImages) {
          issues.add(ValidationIssue.error('media.too_many_images', '$groupImages تصویر$where؛ حداکثر مجاز در ${d.name}: ${m.maxImages}', field: 'media'));
        }
        if (groupVideos > m.maxVideos) {
          issues.add(ValidationIssue.error('media.too_many_videos', '$groupVideos ویدیو$where؛ حداکثر مجاز در ${d.name}: ${m.maxVideos}', field: 'media'));
        }
        final maxItems = m.maxItems;
        if (maxItems != null && groupImages + groupVideos > maxItems) {
          issues.add(ValidationIssue.error(
              'media.too_many', '${groupImages + groupVideos} تصویر و ویدیو$where؛ حداکثر مجاز در ${d.name}: $maxItems', field: 'media'));
        }
        if (groupImages > 0 && groupVideos > 0 && !m.allowsMixedImageVideo) {
          issues.add(ValidationIssue.error('media.mixed', '${d.name} ترکیب تصویر و ویدیو در یک پست را نمی‌پذیرد', field: 'media'));
        }
      }
      for (final x in images) {
        if (m.imageMaxBytes != null && x.sizeBytes > m.imageMaxBytes!) {
          issues.add(ValidationIssue.error('media.image_too_large', 'حجم ${x.fileName ?? x.id}: ${_mb(x.sizeBytes)}؛ حداکثر مجاز: ${_mb(m.imageMaxBytes!)}', field: 'media'));
        }
        if (!m.imageMimeTypes.contains(x.mimeType)) {
          issues.add(ValidationIssue.error('media.image_type', 'فرمت ${x.mimeType} در ${d.name} پشتیبانی نمی‌شود', field: 'media'));
        }
      }
      for (final x in videos) {
        if (m.videoMaxBytes != null && x.sizeBytes > m.videoMaxBytes!) {
          issues.add(ValidationIssue.error(
            'media.video_too_large',
            'حجم ${x.fileName ?? 'ویدیو'} برابر ${_mb(x.sizeBytes)} است؛ ${_mb(x.sizeBytes - m.videoMaxBytes!)} بیش از حد مجاز ${_mb(m.videoMaxBytes!)} در ${d.name}',
            field: 'media',
          ));
        }
        if (m.videoMaxSeconds != null && x.durationMs != null && x.durationMs! > m.videoMaxSeconds! * 1000) {
          final seconds = (x.durationMs! / 1000).ceil();
          issues.add(ValidationIssue.error(
            'media.video_too_long',
            'مدت ${x.fileName ?? 'ویدیو'} برابر ${_clock(seconds)} است؛ ${_clock(seconds - m.videoMaxSeconds!)} بیش از حد مجاز ${_clock(m.videoMaxSeconds!)} در ${d.name}',
            field: 'media',
          ));
        }
        if (!m.videoMimeTypes.contains(x.mimeType)) {
          issues.add(ValidationIssue.error('media.video_type', 'فرمت ${x.mimeType} در ${d.name} پشتیبانی نمی‌شود', field: 'media'));
        }
      }
    }
    if (m.supportsAltText && v.media.any((x) => !x.isAudio && (x.altText ?? '').isEmpty)) {
      issues.add(const ValidationIssue.info('media.no_alt', 'برای دسترس‌پذیری متن جایگزین اضافه کنید', field: 'media'));
    }

    // --- poll / quiz -----------------------------------------------------
    final poll = v.poll;
    final pr = d.polls;
    if (poll != null && pr != null) issues.addAll(_validatePoll(poll, pr, v, d.name));

    // --- tier-specific ---------------------------------------------------
    if (tier == PlatformTier.handoff && v.isThread) {
      issues.add(const ValidationIssue.warning('thread.handoff', 'در انتشار دستی، فقط بخش اول رشته پست به‌صورت خودکار آماده می‌شود', field: 'text'));
    }
    return issues;
  }

  /// Sound files: as sound where the network takes it, else as a video or a
  /// link, which the app and the adapter make; one still here on a network
  /// that takes sound only as a video means the device could not make it.
  static List<ValidationIssue> _validateAudio(List<MediaAttachment> sound, PostVariant v, PlatformDescriptor d) {
    final m = d.media;
    final issues = <ValidationIssue>[];
    if (m.supportsAudio) {
      // Like photos and videos: per post that carries media, so a thread
      // may have a sound file in one part and photos in another.
      final groups = v.mediaGroups;
      for (final group in groups) {
        final where = groups.length > 1 ? ' در یک پست' : '';
        final groupSounds = group.where((x) => x.isAudio).length;
        if (groupSounds > m.maxAudios) {
          issues.add(ValidationIssue.error('media.too_many_audios', '$groupSounds فایل صوتی$where؛ حداکثر مجاز در ${d.name}: ${m.maxAudios}', field: 'media'));
        }
        if (!m.audioWithOtherMedia && groupSounds > 0 && group.any((x) => !x.isAudio)) {
          issues.add(ValidationIssue.error('media.audio_mixed', '${d.name} فایل صوتی را فقط بدون تصویر یا ویدیو می‌پذیرد', field: 'media'));
        }
      }
      for (final x in sound) {
        final max = m.audioMaxBytes;
        if (max != null && x.sizeBytes > max) {
          issues.add(ValidationIssue.error('media.audio_too_large', 'حجم ${x.fileName ?? x.id}: ${_mb(x.sizeBytes)}؛ حداکثر حجم صوت در ${d.name}: ${_mb(max)}',
              field: 'media'));
        }
        if (!m.audioMimeTypes.contains(x.mimeType)) {
          issues.add(ValidationIssue.error('media.audio_type', '${d.name} فایل ${audioFormatLabel(x)} را نمی‌پذیرد', field: 'media'));
        }
      }
    } else if (m.audioAsVideo) {
      issues.add(ValidationIssue.error('media.audio_needs_video', '${d.name} صوت را فقط به‌صورت ویدیو می‌پذیرد؛ دستگاه امکان تبدیل آن را ندارد', field: 'media'));
    } else if (m.audioAsLink) {
      issues.add(ValidationIssue.info('media.audio_link', 'فایل صوتی در ${d.name} به‌صورت لینک میزبان رسانه ارسال می‌شود', field: 'media'));
    } else {
      issues.add(ValidationIssue.warning('media.audio_unsupported', '${d.name} فایل صوتی نمی‌پذیرد؛ صوت ارسال نمی‌شود', field: 'media'));
    }
    return issues;
  }

  static List<ValidationIssue> _validatePoll(PostPoll poll, PollRules r, PostVariant v, String name) {
    final issues = <ValidationIssue>[];
    final options = poll.cleanOptions;
    final what = poll.isQuiz ? 'آزمون' : 'نظرسنجی';
    if (v.text.trim().isEmpty) {
      issues.add(ValidationIssue.error('poll.no_question', 'سؤال $what را در متن پست بنویسید', field: 'text'));
    }
    if (poll.isQuiz && !r.quizzes) {
      issues.add(ValidationIssue.error('poll.no_quizzes', '$name نظرسنجی دارد اما از آزمون پشتیبانی نمی‌کند', field: 'poll'));
    }
    if (poll.imageOptions && !r.imagePolls) {
      issues.add(ValidationIssue.error('poll.no_image_polls', '$name از نظرسنجی تصویری پشتیبانی نمی‌کند', field: 'poll'));
    }
    if (options.length < r.minOptions || options.length > r.maxOptions) {
      issues.add(ValidationIssue.error(
        'poll.option_count',
        '$what در $name به ${r.minOptions} تا ${r.maxOptions} پاسخ نیاز دارد؛ ${options.length} پاسخ وارد شده است',
        field: 'poll',
      ));
    }
    if (options.length != poll.options.length) {
      issues.add(const ValidationIssue.warning('poll.empty_option', 'پاسخ‌های خالی حذف می‌شوند', field: 'poll'));
    }
    final max = poll.imageOptions ? r.imageOptionMaxLength : (poll.isQuiz ? r.quizOptionMaxLength : r.optionMaxLength);
    if (max != null) {
      for (var i = 0; i < options.length; i++) {
        final n = options[i].characters.length;
        if (n > max) {
          issues.add(ValidationIssue.error('poll.option_too_long', 'پاسخ ${i + 1} برای $name: $n/$max کاراکتر', field: 'poll'));
        }
      }
    }
    if (poll.isQuiz) {
      final c = poll.correctIndex;
      if (c == null || c < 0 || c >= poll.options.length || poll.options[c].trim().isEmpty) {
        issues.add(const ValidationIssue.error('poll.no_correct', 'پاسخ صحیح آزمون را مشخص کنید', field: 'poll'));
      }
      final e = poll.explanation?.trim() ?? '';
      if (r.quizExplanationMaxLength != null && e.characters.length > r.quizExplanationMaxLength!) {
        issues.add(ValidationIssue.error(
          'poll.explanation_too_long',
          'توضیحات برای $name: ${e.characters.length}/${r.quizExplanationMaxLength} کاراکتر',
          field: 'poll',
        ));
      }
    }
    if (poll.imageOptions) {
      final images = v.media.where((m) => m.isImage).length;
      if (images != options.length) {
        issues.add(ValidationIssue.error(
          'poll.image_count',
          'نظرسنجی تصویری برای هر پاسخ یک تصویر نیاز دارد؛ $images تصویر و ${options.length} پاسخ',
          field: 'poll',
        ));
      }
    }
    return issues;
  }

  static String _mb(int bytes) => '${(bytes / (1024 * 1024)).toStringAsFixed(1)} مگابایت';

  /// Seconds as a duration: "45 s", "2:05", "1:00:00".
  static String _clock(int seconds) {
    if (seconds < 60) return '$seconds ثانیه';
    final s = (seconds % 60).toString().padLeft(2, '0');
    if (seconds < 3600) return '${seconds ~/ 60}:$s';
    return '${seconds ~/ 3600}:${(seconds % 3600 ~/ 60).toString().padLeft(2, '0')}:$s';
  }
}
