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
    notes: 'عنوان تا ۱۰۰ کاراکتر و توضیح تا ۵۰۰۰ بایت UTF-8؛ هیچ‌کدام نباید علامت کوچک‌تر یا بزرگ‌تر داشته باشند. مجموع برچسب‌ها تا ۵۰۰ کاراکتر با احتساب ویرگول‌ها و دو علامت نقل‌قول برای هر برچسب دارای فاصله.',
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
    notes: 'دقیقاً یک ویدیو تا ۱۲ ساعت یا ۲۵۶ گیگابایت؛ کانال تأییدنشده تلفنی تا ۱۵ دقیقه. ویدیوهای عمودی یا مربعی حداکثر ۳ دقیقه خودکار Shorts می‌شوند. پست متنی و تصویری را در بخش پست‌های یوتیوب بسازید. تصویر بندانگشتی JPEG یا PNG از بخش سفارشی‌سازی ویدیو قابل افزودن است.',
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
    fieldLabel: 'کانال تأییدشده یوتیوب',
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
      notes: 'این کانال فقط یک ویدیو تا ۱۵ دقیقه می‌پذیرد. پس از تأیید تلفنی در youtube.com/verify و اتصال مجدد، سقف تا ۱۲ ساعت افزایش می‌یابد. ویدیوهای عمودی یا مربعی تا ۳ دقیقه Shorts می‌شوند. پست متنی و تصویری در بخش پست‌های یوتیوب قرار می‌گیرد.',
    ),
  );
}

/// The loopback redirect the desktop broker listens on.
const youtubeLoopbackRedirect = 'http://127.0.0.1:52771/callback';

const _byokIntro = '''
**توجه: ممکن است ویدیوهای پروژه تأییدنشده گوگل خصوصی باقی بمانند.** نشرینو وضعیت گزارش‌شده پس از بارگذاری را بررسی می‌کند. برای انتشار عمومی از روش دستی استفاده کنید.

1. در [Google Cloud](https://console.cloud.google.com/projectcreate) پروژه بسازید.
2. از [کتابخانه API](https://console.cloud.google.com/apis/library/youtube.googleapis.com) گزینه **YouTube Data API v3 > Enable** را فعال کنید.
3. در [Google Auth Platform](https://console.cloud.google.com/auth/overview) گزینه **Get started** را بزنید، نام برنامه و ایمیل را وارد و **External** را انتخاب کنید.
4. در **Audience > Publish app** وضعیت را به **In production** تغییر دهید؛ در حالت Testing ورود هر ۷ روز منقضی می‌شود و باید ایمیل خود را به کاربران آزمایشی اضافه کنید.
5. در **Data Access > Add or remove scopes** مجوزهای `https://www.googleapis.com/auth/youtube.upload`، `https://www.googleapis.com/auth/youtube.readonly` و `https://www.googleapis.com/auth/youtube.force-ssl` را اضافه و ذخیره کنید. مجوز آخر برای حذف ویدیوی زمان‌بندی‌شده هنگام لغو یا ویرایش لازم است.
6. در **Clients > Create client** نوع **Desktop app** را انتخاب کنید. نشانی بازگشت خودکار نشرینو `$youtubeLoopbackRedirect` است.
7. **Client ID** و **Client secret** را وارد و اتصال را آغاز کنید.
8. پس از بررسی اینکه برنامه متعلق به خودتان است، در صفحه هشدار گوگل **Advanced > Go to (your app name)** را انتخاب و همه مجوزهای یوتیوب را بررسی کنید. بدون مجوز مدیریت ویدیو، زمان‌بندی روی دستگاه باقی می‌ماند.

اتصال این نوع کلاینت با نشانی محلی http://127.0.0.1 در ویندوز یا macOS انجام می‌شود.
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
        placeholder: 'کانال من',
        help: 'فقط داخل نشرینو نمایش داده می‌شود.',
      ),
    ],
    loopbackRedirectOk: false,
    customSchemeRedirectOk: false,
  ),
];
