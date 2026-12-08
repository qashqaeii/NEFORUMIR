import '../../model/media.dart';
import '../../model/paragraph_media.dart';
import '../../model/photo_fit.dart';
import '../../model/platform_descriptor.dart';
import '../../model/post_placement.dart';
import '../../model/post_variant.dart';
import '../../model/validation.dart';
import '../network_options.dart';

/// Static facts about Instagram, taken from the Instagram Platform docs
/// (content publishing guide, IG User Media reference, error-code reference;
/// re-checked 2026-10-11 against developers.facebook.com/documentation/
/// instagram-platform) and `docs/research/instagram.json`.
class InstagramRules {
  InstagramRules._();

  static const int captionMax = 2200;
  static const int maxHashtags = 30;
  static const int maxMentions = 20;
  static const int altTextMax = 1000;
  static const int carouselMax = 10;
  static const int imageMaxBytes = 8 * 1024 * 1024;
  static const int reelMaxBytes = 300 * 1024 * 1024;
  static const int reelMaxSeconds = 15 * 60;
  static const int storyVideoMaxBytes = 100 * 1024 * 1024;
  static const int storyVideoMaxSeconds = 60;
  static const int videoMinSeconds = 3;

  /// Feed / carousel images: 4:5 (0.8) to 1.91:1.
  static const double minFeedRatio = 0.8;
  static const double maxFeedRatio = 1.91;
  static const double _ratioTolerance = 0.005;

  /// What the Instagram app accepts through the share sheet (hand-off tier).
  static const Set<String> handoffImageTypes = {'image/jpeg', 'image/png', 'image/gif'};

  static const PlatformDescriptor descriptor = PlatformDescriptor(
    id: 'instagram',
    options: instagramOptions,
    name: 'Instagram',
    iconKey: 'instagram',
    homepage: 'https://www.instagram.com/',
    tiers: {PlatformTier.handoff, PlatformTier.byokApi},
    defaultTier: PlatformTier.handoff,
    personalAccountOk: false,
    setupGuide: 'docs/platforms/instagram.md',
    serverSideScheduling: false,
    supportsLinkField: false,
    accountRequirements:
        'انتشار دستی با همه حساب‌های اینستاگرام، حتی شخصی، کار می‌کند. نشرینو کپشن را کپی و تصویر یا ویدیو را به اینستاگرام منتقل می‌کند. انتشار خودکار به حساب حرفه‌ای (Business یا Creator) و برنامه رایگان توسعه‌دهنده متا نیاز دارد؛ حساب شخصی نمی‌تواند از API استفاده کند.',
    apiCostSummary:
        'API اینستاگرام رایگان است. مستندات متا در یک بخش سقف ۱۰۰ پست در ۲۴ ساعت شناور و در دو بخش دیگر ۵۰ پست را اعلام کرده‌اند. نشرینو تا ۱۰۰ پست شمارش می‌کند و خطای محدودیت اینستاگرام را به‌عنوان سهمیه در نظر می‌گیرد. تصاویر باید در میزبان رسانه عمومی انتخابی شما قرار گیرند، زیرا اینستاگرام آن‌ها را از لینک دانلود می‌کند.',
    text: TextRules(
      maxLength: captionMax,
      counting: CountingRule.utf16,
      supportsHashtags: true,
      maxHashtags: maxHashtags,
      linkInText: false,
      notes: 'کپشن تا ۲۲۰۰ کاراکتر، ۳۰ هشتگ و ۲۰ منشن؛ پیوند کپشن قابل کلیک نیست و استوری کپشن ندارد.',
    ),
    media: MediaRules(
      // Sound goes as a video of one still picture, made by the app.
      audioAsVideo: true,
      maxImages: carouselMax,
      maxVideos: carouselMax,
      requiresMedia: true,
      allowsMixedImageVideo: true,
      imageMaxBytes: imageMaxBytes,
      videoMaxBytes: reelMaxBytes,
      videoMaxSeconds: reelMaxSeconds,
      imageMimeTypes: {'image/jpeg'},
      videoMimeTypes: {'video/mp4', 'video/quicktime'},
      supportsAltText: true,
      requiresPublicMediaUrl: true,
      // 1.4.4: GIFs go as videos (the API) or as they are (the share sheet).
      gifAsVideo: true,
      // 1.4.3: carousel items (and story frames) in the order of their
      // paragraphs, numbered in the caption.
      paragraphMedia: ParagraphMediaStyle.markers,
      notes: 'یک تصویر، یک ریلز یا کاروسل ۲ تا ۱۰ موردی. API تصویر JPEG تا ۸ مگابایت با نسبت ۴:۵ تا ۱٫۹۱:۱ می‌پذیرد. ریلز MP4/MOV از ۳ ثانیه تا ۱۵ دقیقه و ۳۰۰ مگابایت؛ استوری ویدیویی ۳ تا ۶۰ ثانیه و ۱۰۰ مگابایت. GIF متحرک به ویدیوی MP4 تبدیل می‌شود.',
    ),
    defaultQuotas: [
      QuotaRule(
        id: 'instagram.posts_per_day',
        limit: 100,
        window: Duration(hours: 24),
        note: 'پست‌های API هر حساب در ۲۴ ساعت شناور؛ آلبوم یک پست محسوب می‌شود. راهنمای انتشار سقف ۱۰۰ و بخش آلبوم و مرجع content_publishing_limit سقف ۵۰ را اعلام کرده‌اند.',
        appliesToTier: PlatformTier.byokApi,
      ),
    ],
  );

  /// Instagram-specific checks layered on the generic rules validator.
  static List<ValidationIssue> check(PostVariant v, PlatformTier tier, List<ValidationIssue> generic) {
    final handoff = tier == PlatformTier.handoff;
    final story = isStory(v);
    final out = <ValidationIssue>[];
    for (final issue in generic) {
      // The share sheet accepts PNG/GIF and the app crops by itself, so the
      // API-only media rules do not apply to hand-off.
      if (handoff && (issue.code == 'media.image_type' || issue.code == 'media.image_too_large')) continue;
      // Alt text cannot travel through the share sheet, and stories take none.
      if ((handoff || story) && issue.code == 'media.no_alt') continue;
      // 1.4.4: a GIF still here was not made a video or a still picture
      // (photos are never changed in Settings): say how it can go.
      if (!handoff && issue.code == 'media.image_type' && issue.message.startsWith('image/gif ')) {
        for (final m in v.media.where((m) => m.kind == MediaKind.gif)) {
          out.add(ValidationIssue.error('instagram.gif',
              'فایل ${_name(m)} از نوع GIF است و API اینستاگرام آن را نمی‌پذیرد. با فعال بودن تطبیق تصویر در تنظیمات، نشرینو آن را به ویدیو یا در دستگاه فاقد امکان ساخت ویدیو به تصویر ثابت تبدیل می‌کند.',
              field: 'media'));
        }
        continue;
      }
      // Too many hashtags is a hard API error (2207010), not just a warning.
      if (issue.code == 'hashtags.too_many' && !handoff) {
        out.add(ValidationIssue.error(issue.code, issue.message, field: issue.field));
        continue;
      }
      out.add(issue);
    }

    if (handoff) {
      for (final m in v.media.where((m) => m.isImage)) {
        if (!handoffImageTypes.contains(m.mimeType)) {
          out.add(ValidationIssue.error('media.image_type', 'اشتراک ${m.mimeType} در اینستاگرام ممکن نیست', field: 'media'));
        }
      }
    }

    final mentions = RegExp(r'(?<![\w@])@[A-Za-z0-9._]+').allMatches(v.text).length;
    if (mentions > maxMentions) {
      out.add(ValidationIssue.error('instagram.too_many_mentions',
          '$mentions منشن؛ سقف هر کپشن $maxMentions است',
          field: 'text'));
    }

    if (v.media.length > carouselMax && !story) {
      out.add(ValidationIssue.error('instagram.carousel_too_big',
          '${v.media.length} فایل؛ سقف کاروسل $carouselMax است',
          field: 'media'));
    }

    for (final m in v.media) {
      final alt = m.altText ?? '';
      if (alt.length > altTextMax) {
        out.add(ValidationIssue.error('instagram.alt_too_long',
            'متن جایگزین ${_name(m)} دارای ${alt.length}/$altTextMax کاراکتر است',
            field: 'media'));
      }
      if (m.isVideo && m.durationMs != null && m.durationMs! < videoMinSeconds * 1000) {
        out.add(ValidationIssue.error('instagram.video_too_short',
            '${_name(m)} کوتاه‌تر از $videoMinSeconds ثانیه است',
            field: 'media'));
      }
    }

    if (story) {
      out.addAll(_storyIssues(v, handoff));
    } else if (!handoff) {
      out.addAll(_feedIssues(v));
    }
    return out;
  }

  static List<ValidationIssue> _storyIssues(PostVariant v, bool handoff) {
    final out = <ValidationIssue>[];
    if (v.media.length > 1) {
      out.add(ValidationIssue.info('instagram.story_frames',
          'هر یک از ${v.media.length} فایل به یک قاب استوری تبدیل می‌شود', field: 'media'));
    }
    if (v.text.trim().isNotEmpty && !handoff) {
      out.add(const ValidationIssue.warning('instagram.story_no_caption',
          'استوری اینستاگرام کپشن ندارد؛ متن منتشر نمی‌شود', field: 'text'));
    }
    for (final m in v.media.where((m) => m.isVideo)) {
      if (m.sizeBytes > storyVideoMaxBytes) {
        out.add(ValidationIssue.error('instagram.story_video_too_large',
            '${_name(m)} از سقف ۱۰۰ مگابایت استوری بیشتر است', field: 'media'));
      }
      if (m.durationMs != null && m.durationMs! > storyVideoMaxSeconds * 1000) {
        out.add(ValidationIssue.error('instagram.story_video_too_long',
            '${_name(m)} از سقف $storyVideoMaxSeconds ثانیه استوری طولانی‌تر است', field: 'media'));
      }
    }
    return out;
  }

  static List<ValidationIssue> _feedIssues(PostVariant v) {
    final out = <ValidationIssue>[];
    final images = v.media.where((m) => m.isImage).toList();
    for (final m in images) {
      final r = m.aspectRatio;
      if (r == null) continue;
      if (r < minFeedRatio - _ratioTolerance || r > maxFeedRatio + _ratioTolerance) {
        out.add(ValidationIssue.error('instagram.aspect_ratio',
            'نسبت تصویر ${_name(m)} برابر ${r.toStringAsFixed(2)}:1 است؛ نسبت مجاز ۴:۵ تا ۱٫۹۱:۱ است',
            field: 'media'));
      }
      if (m.width != null && m.width! < 320) {
        out.add(ValidationIssue.warning('instagram.image_small',
            'عرض ${_name(m)} برابر ${m.width} پیکسل است؛ اینستاگرام تصاویر باریک‌تر از ۳۲۰ پیکسل را بزرگ می‌کند', field: 'media'));
      }
    }
    if (v.media.length > 1) {
      final first = v.media.first.aspectRatio;
      final differs = first != null &&
          v.media.skip(1).any((m) => m.aspectRatio != null && (m.aspectRatio! - first).abs() > 0.02);
      if (differs) {
        out.add(const ValidationIssue.info('instagram.carousel_crop',
            'اینستاگرام همه تصاویر کاروسل را با نسبت تصویر اول برش می‌دهد', field: 'media'));
      }
    } else if (v.media.length == 1 && v.media.first.isVideo) {
      final r = v.media.first.aspectRatio;
      if (r != null && (r - 9 / 16).abs() > 0.02) {
        out.add(const ValidationIssue.info('instagram.reel_ratio',
            'این ویدیو به‌صورت ریلز منتشر می‌شود؛ نسبت عمودی ۹:۱۶ پیشنهاد می‌شود', field: 'media'));
      }
    }
    final noAltNeeded = v.media.length == 1 && v.media.first.isVideo;
    if (noAltNeeded && (v.media.first.altText ?? '').isNotEmpty) {
      out.add(const ValidationIssue.info('instagram.alt_ignored',
          'ریلز متن جایگزین نمی‌پذیرد؛ این متن ارسال نمی‌شود', field: 'media'));
    }
    return out;
  }

  /// The photos Instagram takes. The API: JPEG up to 8 MB, and feed and
  /// carousel photos between 4:5 and 1.91:1 (stories take any shape). The
  /// share sheet (hand-off): JPEG, PNG or GIF; the app crops by itself.
  static PhotoFit photoFit(PlatformTier tier, PostVariant v) {
    if (tier == PlatformTier.handoff) return const PhotoFit(mimeTypes: handoffImageTypes, label: 'Instagram');
    return PhotoFit(
      minAspect: isStory(v) ? null : minFeedRatio,
      maxAspect: isStory(v) ? null : maxFeedRatio,
      mimeTypes: const {'image/jpeg'},
      maxBytes: imageMaxBytes,
      label: isStory(v) ? 'استوری اینستاگرام' : 'تصاویر فید اینستاگرام',
      // 1.4.4: the API takes no GIF; an animated one goes as a video.
      gifAsVideo: true,
    );
  }

  /// The variant is placed as a story only ([PostPlacement.story]; also the
  /// 1.2 flag `extra['storyMode']`). A Post + Story variant is checked and
  /// fitted as its two copies ([validatePlacements]).
  static bool isStory(PostVariant v) => v.placement == PostPlacement.story;

  static String _name(MediaAttachment m) => m.fileName ?? m.id;
}
