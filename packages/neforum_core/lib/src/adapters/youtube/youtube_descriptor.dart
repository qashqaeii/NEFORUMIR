import '../../model/platform_descriptor.dart';
import '../connect_spec.dart';
import '../network_options.dart';
import '../subscription_tiers.dart';

/// Video MIME types YouTube accepts for upload. The API takes `video/*`
/// (or `application/octet-stream`); these are the containers YouTube lists.
const youtubeVideoMimeTypes = {
  'video/mp4',
  'video/quicktime',
  'video/webm',
  'video/x-msvideo',
  'video/x-ms-wmv',
  'video/x-flv',
  'video/3gpp',
  'video/mpeg',
  'video/x-matroska',
};

/// Static description of YouTube (YouTube Data API v3 `videos` resource
/// and `videos.insert` reference, quota page last updated 2026-10-08).
const youtubeDescriptor = PlatformDescriptor(
  id: 'youtube',
  options: youTubeOptions,
  // 1.4.1: named for what it does, beside YouTube Posts (the channel's text
  // and image posts), so nobody takes one for the other.
  name: 'YouTube videos',
  shortName: 'YT videos',
  iconKey: 'youtube',
  homepage: 'https://www.youtube.com',
  tiers: {PlatformTier.byokApi, PlatformTier.handoff},
  defaultTier: PlatformTier.byokApi,
  text: TextRules(
    // The post text is the video description: "maximum length of 5000
    // bytes", no '<' or '>'.
    maxLength: 5000,
    counting: CountingRule.utf8Bytes,
    // snippet.title: "maximum length of 100 characters", required.
    titleMax: 100,
    titleRequired: true,
    titleSupported: true,
    supportsThreads: false,
    supportsContentWarning: false,
    supportsHashtags: true,
    // snippet.tags: all tags together max 500 characters (checked in
    // validate(); there is no count limit).
    hashtagsAsField: true,
    linkInText: true,
    notes: 'Title max 100 characters, description max 5000 bytes (UTF-8); neither may contain < or >. '
        'Tags go into the tags field: all tags together max 500 characters, counting the commas between them '
        'and two quote marks for every tag that contains a space.',
  ),
  media: MediaRules(
    // Sound goes as a video of one still picture, made by the app.
    audioAsVideo: true,
    maxImages: 0,
    maxVideos: 1,
    requiresMedia: true,
    allowsMixedImageVideo: false,
    // "Maximum file size: 256GB"; channels allow up to 12 hours.
    videoMaxBytes: 256 * 1024 * 1024 * 1024,
    videoMaxSeconds: 12 * 60 * 60,
    imageMimeTypes: {},
    videoMimeTypes: youtubeVideoMimeTypes,
    supportsAltText: false,
    requiresPublicMediaUrl: false,
    notes: 'A video upload, not a post: exactly one video (up to 12 hours / 256 GB; channels that are not phone-verified are limited '
        'to 15 minutes). Vertical or square clips of 3 minutes or less automatically become Shorts. Text and image posts go to '
        'YouTube Posts. A custom thumbnail (JPEG or PNG) can go with the video: Customize > YouTube video.',
  ),
  defaultQuotas: [
    QuotaRule(
      id: 'youtube.uploads_per_day',
      limit: 100,
      window: Duration(days: 1),
      note: '۱۰۰ درخواست videos.insert روزانه برای هر پروژه Google Cloud (سهمیه مستقل از ۱ ژوئن ۲۰۲۶)؛ سایر درخواست‌ها مجموعاً ۱۰٬۰۰۰ واحد در روز. بازنشانی در نیمه‌شب به وقت اقیانوس آرام.',
      appliesToTier: PlatformTier.byokApi,
    ),
  ],
  personalAccountOk: true,
  accountRequirements: 'حساب گوگل دارای کانال یوتیوب لازم است. انتشار با کلیدهای اختصاصی به پروژه رایگان Google Cloud و کلاینت OAuth نیاز دارد (حدود ۱۰ دقیقه)؛ انتشار دستی فقط به برنامه یا وب‌سایت یوتیوب نیاز دارد.',
  apiCostSummary: 'رایگان؛ گوگل به هر پروژه ۱۰۰ بارگذاری روزانه اختصاص می‌دهد و طرح پولی ندارد. ممکن است بارگذاری پروژه تأییدنشده به حالت خصوصی محدود شود؛ در این صورت برای ویدیوی عمومی از انتشار دستی استفاده کنید.',
  setupGuide: 'docs/platforms/youtube.md',
  serverSideScheduling: true,
  supportsLinkField: false,
  categories: {PlatformCategory.video},
);

/// 1.4.4: YouTube's long uploads, per channel. Not a paid plan: a channel
/// uploads videos over 15 minutes once it is verified by phone and in good
/// standing. The YouTube Data API reports it as the channel's
/// `status.longUploadsStatus` ("allowed", "eligible" or "disallowed",
/// developers.google.com/youtube/v3/docs/channels), read when the account
/// connects.
abstract final class YouTubeLongUploads {
  static const String allowedId = 'long_uploads';

  /// A channel without long uploads: 15 minutes.
  static const int standardVideoMaxSeconds = 15 * 60;

  static const SubscriptionPlans plans = SubscriptionPlans(
    fieldLabel: 'Verified YouTube channel',
    help: 'یوتیوب ویدیوهای بیش از ۱۵ دقیقه (تا ۱۲ ساعت) را فقط از کانال‌های تأییدشده تلفنی می‌پذیرد. وضعیت هنگام اتصال از یوتیوب دریافت می‌شود.',
    detectedBy: 'YouTube',
    // Channels connected before 1.4.4 keep their 12 hours until a reconnect
    // reads the real answer.
    assumedId: allowedId,
    tiers: [
      SubscriptionTier(id: SubscriptionTier.freeId, label: 'کانال استاندارد', summary: 'ویدیو تا ۱۵ دقیقه'),
      SubscriptionTier(id: allowedId, label: 'کانال تأییدشده', summary: 'ویدیو تا ۱۲ ساعت و ۲۵۶ گیگابایت'),
    ],
  );

  /// The plan id for a `longUploadsStatus` value, or null when YouTube sent
  /// none (only the channel's owner gets it).
  static String? tierIdFor(Object? longUploadsStatus) => switch (longUploadsStatus) {
        'allowed' => allowedId,
        'eligible' || 'disallowed' => SubscriptionTier.freeId,
        _ => null,
      };

  /// [youtubeDescriptor] for a channel without long uploads.
  static final PlatformDescriptor standardDescriptor = youtubeDescriptor.copyWith(
    media: youtubeDescriptor.media.copyWith(
      videoMaxSeconds: standardVideoMaxSeconds,
      notes: 'A video upload, not a post: exactly one video, up to 15 minutes on this channel (YouTube takes up to 12 '
          'hours once the channel is verified by phone at youtube.com/verify; reconnect it afterwards). Vertical or '
          'square clips of 3 minutes or less automatically become Shorts. Text and image posts go to YouTube Posts.',
    ),
  );
}

/// The loopback redirect the desktop broker listens on.
const youtubeLoopbackRedirect = 'http://127.0.0.1:52771/callback';

const _byokIntro = '''
**Heads-up: YouTube may make these uploads PRIVATE.** YouTube's help pages say videos uploaded through an API project that Google has not audited are locked as private (no appeal; you would re-upload them in YouTube). Your own project is unaudited. Google's API reference changed its wording on 2026-10-08, so NEFORUM checks what YouTube reports after each upload and warns you. For guaranteed public videos, use the Hand-off tier.

1. Open [console.cloud.google.com/projectcreate](https://console.cloud.google.com/projectcreate) and create a project (any name, e.g. "NEFORUM for me").
2. Enable **YouTube Data API v3**: [APIs & Services > Library > YouTube Data API v3](https://console.cloud.google.com/apis/library/youtube.googleapis.com) > **Enable**.
3. Open **Google Auth Platform** (formerly "OAuth consent screen"): [console.cloud.google.com/auth/overview](https://console.cloud.google.com/auth/overview) > **Get started**. Enter an app name and your e-mail, choose **External**, finish.
4. Under **Audience**, click **Publish app** so it is *In production*. (In *Testing* mode Google signs you out every 7 days; if you stay in Testing, add your own Google address as a test user.)
5. Under **Data Access** > **Add or remove scopes**, add `https://www.googleapis.com/auth/youtube.upload`, `https://www.googleapis.com/auth/youtube.readonly` and `https://www.googleapis.com/auth/youtube.force-ssl`, then **Save**. (The last one lets NEFORUM delete a video YouTube is holding for a scheduled post when you edit or cancel that post.)
6. Under **Clients** > **Create client**, pick Application type **Desktop app**. Desktop clients need no redirect URI: NEFORUM signs in through `$youtubeLoopbackRedirect` automatically.
7. Copy the **Client ID** and **Client secret** into the fields below and click Connect.
8. Google will warn "Google hasn't verified this app". That is your own app: click **Advanced** > **Go to (your app name)**, then tick **every** YouTube box. Without the "manage your videos" box, scheduled posts stay on this device and are uploaded at their time.

Google only accepts `http://127.0.0.1` sign-ins for this kind of client (not `neforum://`), so connect from NEFORUM on Windows or macOS.
''';

/// Connect specs: BYOK YouTube Data API, and hand-off (no setup).
const youtubeConnectSpecs = <ConnectSpec>[
  ConnectSpec(
    tier: PlatformTier.byokApi,
    usesBrowser: true,
    intro: _byokIntro,
    redirectNote: 'کلاینت OAuth از نوع Desktop app بسازید؛ آدرس $youtubeLoopbackRedirect بدون ثبت پذیرفته می‌شود. گوگل neforum:// را نمی‌پذیرد؛ طرح آدرس سفارشی باید نقطه داشته باشد و متعلق به کلاینت اندروید یا iOS باشد.',
    loopbackRedirectOk: true,
    customSchemeRedirectOk: false,
    fields: [
      ConnectField(
        key: 'client_id',
        label: 'شناسه کلاینت',
        placeholder: '1234567890-abc123.apps.googleusercontent.com',
        help: 'از بخش Clients در Google Auth Platform، نوع Desktop app.',
      ),
      ConnectField(
        key: 'client_secret',
        label: 'رمز کلاینت',
        kind: FieldKind.password,
        required: false,
        secret: true,
        help: 'هنگام ایجاد کلاینت Desktop app یا در جزئیات آن نمایش داده می‌شود؛ فقط در فضای امن همین دستگاه ذخیره می‌شود.',
      ),
    ],
  ),
  ConnectSpec(
    tier: PlatformTier.handoff,
    intro: 'نیازی به تنظیمات نیست. نشرینو عنوان و توضیحات را کپی و ویدیو را به برنامه یوتیوب منتقل می‌کند یا صفحه بارگذاری را در رایانه باز می‌کند. متن را جای‌گذاری، محدوده نمایش را انتخاب و انتشار را بزنید.',
    fields: [
      ConnectField(
        key: 'display_name',
        label: 'نام نمایشی حساب',
        required: false,
        placeholder: 'My channel',
        help: 'فقط داخل نشرینو نمایش داده می‌شود.',
      ),
    ],
    loopbackRedirectOk: false,
    customSchemeRedirectOk: false,
  ),
];
