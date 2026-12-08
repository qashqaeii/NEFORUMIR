import '../../model/platform_descriptor.dart';
import '../connect_spec.dart';
import '../network_options.dart';

/// Static description of TikTok (numbers from the Content Posting API
/// reference and media transfer guide, checked 2026-10-10).
const tiktokDescriptor = PlatformDescriptor(
  id: 'tiktok',
  options: tikTokOptions,
  name: 'TikTok',
  iconKey: 'tiktok',
  homepage: 'https://www.tiktok.com',
  tiers: {PlatformTier.handoff, PlatformTier.byokApi},
  defaultTier: PlatformTier.handoff,
  text: TextRules(
    // Direct Post video `title` (the caption): "2200 UTF-16 runes".
    maxLength: 2200,
    counting: CountingRule.utf16,
    // Photo posts only: post_info.title, "90 in UTF-16 runes".
    titleMax: 90,
    titleSupported: true,
    supportsThreads: false,
    supportsContentWarning: false,
    supportsHashtags: true,
    hashtagsAsField: false,
    // Links in TikTok captions are not clickable.
    linkInText: false,
    notes: 'کپشن ویدیو تا ۲۲۰۰ واحد UTF-16 است و هشتگ و منشن در متن قرار می‌گیرند. پست تصویری توضیح تا ۴۰۰۰ و عنوان تا ۹۰ کاراکتر دارد. پیوندهای کپشن قابل کلیک نیستند.',
  ),
  media: MediaRules(
    // Sound goes as a video of one still picture, made by the app.
    audioAsVideo: true,
    maxImages: 35,
    maxVideos: 1,
    requiresMedia: true,
    allowsMixedImageVideo: false,
    imageMaxBytes: 20 * 1024 * 1024,
    videoMaxBytes: 4 * 1024 * 1024 * 1024,
    videoMaxSeconds: 600,
    imageMimeTypes: {'image/jpeg', 'image/webp'},
    videoMimeTypes: {'video/mp4', 'video/quicktime', 'video/webm'},
    supportsAltText: false,
    // Videos are uploaded directly (FILE_UPLOAD); only photos need a public
    // URL, which validate()/publish() check separately.
    requiresPublicMediaUrl: false,
    notes: 'یک ویدیو MP4/MOV/WebM با ابعاد ۳۶۰ تا ۴۰۹۶ پیکسل، ۲۳ تا ۶۰ فریم بر ثانیه، تا ۱۰ دقیقه و ۴ گیگابایت؛ یا ۱ تا ۳۵ تصویر JPEG/WebP تا ۱۰۸۰p و هرکدام ۲۰ مگابایت. دریافت تصویر از API فقط از نشانی HTTPS دامنه تأییدشده در برنامه توسعه‌دهنده ممکن است.',
  ),
  defaultQuotas: [
    QuotaRule(
      id: 'tiktok.posts_per_day',
      limit: 15,
      window: Duration(days: 1),
      note: 'سقف روزانه پست‌های API برای هر تولیدکننده، مشترک میان برنامه‌ها و وابسته به حساب است؛ معمولاً حدود ۱۵ پست.',
      appliesToTier: PlatformTier.byokApi,
    ),
    QuotaRule(
      id: 'tiktok.init_per_minute',
      limit: 6,
      window: Duration(minutes: 1),
      note: 'هر توکن دسترسی حداکثر ۶ بارگذاری در دقیقه آغاز می‌کند.',
      appliesToTier: PlatformTier.byokApi,
    ),
    // TikTok also limits pending inbox drafts (about 5 per 24 h), but that
    // only applies to upload-to-inbox, not direct posts, so it is not tracked
    // locally; the API's spam_risk_too_many_pending_share maps to quota.
  ],
  personalAccountOk: true,
  accountRequirements: 'انتشار دستی با هر حساب تیک‌تاک کار می‌کند؛ نشرینو ویدیو را منتقل و کپشن را کپی می‌کند. انتشار با کلید اختصاصی نیازمند برنامه توسعه‌دهنده است؛ تا تأیید تیک‌تاک همه پست‌ها فقط برای خودتان هستند و حساب نیز باید خصوصی باشد.',
  apiCostSummary: 'رایگان؛ تیک‌تاک طرح پولی API ندارد. برنامه تأییدنشده فقط ویدیوی خصوصی منتشر می‌کند و سقف تقریبی انتشار API هر حساب ۱۵ پست در روز است.',
  setupGuide: 'docs/platforms/tiktok.md',
  serverSideScheduling: false,
  supportsLinkField: false,
);

const _byokIntro = '''
**توجه: انتشار با برنامه اختصاصی تأییدنشده تیک‌تاک خصوصی است.** حساب نیز باید خصوصی باشد. انتشار عمومی نیازمند تأیید Content Posting است؛ برای انتشار عمومی از روش دستی استفاده کنید.

1. در [پنل توسعه‌دهندگان](https://developers.tiktok.com/apps) وارد شوید و از **Manage apps > Connect an app** برنامه بسازید.
2. محصولات **Login Kit** و **Content Posting API** را اضافه و **Direct Post** را فعال کنید.
3. در **Sandbox** محیط آزمایشی بسازید و حساب خود را در **Target users** اضافه کنید؛ ممکن است یک ساعت طول بکشد.
4. در تنظیمات **Login Kit > Desktop** نشانی بازگشت را دقیقاً `http://127.0.0.1:52771/callback` وارد کنید.
5. مجوزهای **user.info.basic**، **video.publish** و **video.upload** را انتخاب کنید.
6. **Client key** و **Client secret** محیط آزمایشی را وارد کنید و اتصال مرورگری را تأیید کنید.

تیک‌تاک نشانی neforum:// را نمی‌پذیرد؛ اتصال را در ویندوز یا macOS انجام دهید.
''';

/// Connect specs: hand-off (no setup) and BYOK Content Posting API.
const tiktokConnectSpecs = <ConnectSpec>[
  ConnectSpec(
    tier: PlatformTier.handoff,
    intro: 'نیازی به تنظیمات نیست. نشرینو کپشن را کپی و تیک‌تاک را با ویدیوی پیوست‌شده باز می‌کند؛ روی گوشی از اشتراک‌گذاری و در رایانه از صفحه بارگذاری TikTok Studio استفاده کنید. کپشن را جای‌گذاری و انتشار را بزنید.',
    fields: [
      ConnectField(
        key: 'display_name',
        label: 'نام نمایشی حساب',
        required: false,
        placeholder: 'تیک‌تاک من',
        help: 'فقط در نشرینو نمایش داده می‌شود.',
      ),
    ],
    loopbackRedirectOk: false,
    customSchemeRedirectOk: false,
  ),
  ConnectSpec(
    tier: PlatformTier.byokApi,
    usesBrowser: true,
    intro: _byokIntro,
    redirectNote: 'آدرس http://127.0.0.1:52771/callback را در Login Kit > Desktop ثبت کنید؛ تیک‌تاک طرح آدرس سفارشی را نمی‌پذیرد.',
    loopbackRedirectOk: true,
    customSchemeRedirectOk: false,
    fields: [
      ConnectField(
        key: 'client_key',
        label: 'کلید کلاینت',
        placeholder: 'aw1b2c3d4e5f6g7h',
        help: 'از برنامه توسعه‌دهنده تیک‌تاک؛ تا زمان تأیید برنامه از اطلاعات محیط آزمایشی استفاده کنید.',
      ),
      ConnectField(
        key: 'client_secret',
        label: 'رمز کلاینت',
        kind: FieldKind.password,
        secret: true,
        help: 'کنار کلید کلاینت نمایش داده می‌شود و فقط در حافظه امن دستگاه ذخیره خواهد شد.',
      ),
    ],
  ),
];
