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
    notes: 'The caption is the video "title" (max 2200 UTF-16 code units; #hashtags and @mentions inline). '
        'Photo posts use the text as the description (max 4000) and the post title as the photo title (max 90). '
        'Links in captions are not clickable.',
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
    notes: 'One video (MP4/MOV/WebM, 360-4096 px per side, 23-60 fps, up to 10 min and 4 GB) or 1-35 photos '
        '(JPEG/WebP, max 1080p, 20 MB each). Via the API, photos can only be pulled by TikTok from an HTTPS URL '
        'on a domain you verified in your TikTok developer app.',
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
**Heads-up: with your own TikTok app, posts are PRIVATE.** TikTok forces every post made by an *unaudited* app to "Only me", and the TikTok account must itself be set to private. Public posting needs TikTok's Content Posting audit, which individual apps rarely pass. If you want public posts, use the Hand-off tier instead.

1. Sign in at [developers.tiktok.com](https://developers.tiktok.com/apps) and create an app (**Manage apps > Connect an app**).
2. Add the products **Login Kit** and **Content Posting API** (turn on **Direct Post**).
3. Unreviewed apps cannot sign anyone in, so open **Sandbox**, create a sandbox and under **Target users** add your own TikTok account (it can take up to an hour to show up).
4. In the sandbox's **Login Kit** settings choose **Desktop** and add this redirect URI exactly: `http://127.0.0.1:52771/callback`
5. Tick the scopes **user.info.basic**, **video.publish** and **video.upload**.
6. Copy the sandbox's **Client key** and **Client secret** into the fields below, then click Connect and approve in the browser.

TikTok does not accept `neforum://` redirects, so connect this account from NEFORUM on Windows or macOS.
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
        placeholder: 'My TikTok',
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
