import '../../model/paragraph_media.dart';
import '../../model/platform_descriptor.dart';
import '../connect_spec.dart';
import '../network_options.dart';
import 'facebook_api.dart';

/// What NEFORUM knows about Facebook. Numbers come from the Graph API
/// reference pages (read 2026-10-07): 63,206-character message limit, photos
/// up to 10 MB in jpeg/bmp/png/gif/tiff, non-resumable video uploads up to
/// 1 GB and 20 minutes, Pages API budget of 4800 calls x engaged users per
/// rolling 24 hours.
const PlatformDescriptor facebookDescriptor = PlatformDescriptor(
  id: 'facebook',
  options: facebookOptions,
  name: 'Facebook',
  iconKey: 'facebook',
  homepage: 'https://www.facebook.com',
  tiers: {PlatformTier.byokApi, PlatformTier.handoff},
  defaultTier: PlatformTier.handoff,
  personalAccountOk: false,
  serverSideScheduling: true,
  supportsLinkField: true,
  setupGuide: 'docs/platforms/facebook.md',
  accountRequirements: 'انتشار خودکار فقط برای صفحات فیسبوک تحت مدیریت شما با برنامه رایگان متا ممکن است. برای پروفایل شخصی و گروه از انتشار دستی استفاده کنید.',
  apiCostSummary: 'Graph API رایگان است؛ سهمیه تقریبی روزانه ۴۸۰۰ درخواست ضربدر تعداد کاربران تعامل‌کننده با صفحه است. صفحات تازه سهمیه کمتری دارند.',
  text: TextRules(
    maxLength: 63206,
    counting: CountingRule.utf16,
    supportsThreads: false,
    supportsContentWarning: false,
    supportsHashtags: true,
    linkInText: true,
    notes: 'پس از حدود ۴۷۷ کاراکتر گزینه مشاهده بیشتر نمایش داده می‌شود. نشرینو سقف ۶۳٬۲۰۶ را بر اساس واحد UTF-16 محاسبه می‌کند.',
  ),
  media: MediaRules(
    // Sound goes as a video of one still picture, made by the app.
    audioAsVideo: true,
    maxImages: 10,
    maxVideos: 1,
    allowsMixedImageVideo: false,
    imageMaxBytes: 10 * 1024 * 1024,
    videoMaxBytes: 1024 * 1024 * 1024,
    videoMaxSeconds: 20 * 60,
    imageMimeTypes: {'image/jpeg', 'image/png', 'image/gif', 'image/bmp', 'image/tiff'},
    videoMimeTypes: {
      'video/mp4',
      'video/quicktime',
      'video/x-m4v',
      'video/x-matroska',
      'video/x-msvideo',
      'video/x-ms-wmv',
      'video/3gpp',
      'video/x-flv',
      'video/mpeg',
      'video/ogg',
      'video/mp2t',
    },
    supportsAltText: true,
    requiresPublicMediaUrl: false,
    // 1.4.3: photos in the order of their paragraphs, numbered in the text.
    paragraphMedia: ParagraphMediaStyle.markers,
    notes: 'تصاویر مستقیم بارگذاری می‌شوند و میزبان رسانه لازم نیست. برای جلوگیری از افت کیفیت PNG را زیر ۱ مگابایت نگه دارید. هر پست یک ویدیو می‌پذیرد و ترکیب تصویر و ویدیو مجاز نیست.',
  ),
  defaultQuotas: [
    QuotaRule(
      id: 'facebook.pages_calls_per_day',
      limit: 4800,
      window: Duration(hours: 24),
      note: 'سهمیه API صفحات در ۲۴ ساعت شناور ۴۸۰۰ درخواست ضربدر کاربران تعامل‌کننده است؛ هر تصویر یک درخواست و پست نهایی یک درخواست دیگر مصرف می‌کند.',
      appliesToTier: PlatformTier.byokApi,
    ),
  ],
);

const String _byokIntro = '''
**انتشار در صفحه تحت مدیریت شما** با برنامه رایگان متا انجام می‌شود.

1. در <https://developers.facebook.com/apps/creation/> برنامه بسازید و **Manage everything on your Page** را انتخاب کنید.
2. در **Use cases > Customize** مجوزهای `pages_read_engagement` و `pages_manage_posts` را اضافه کنید. مجوزهای `pages_show_list` و `business_management` را نیز بررسی کنید.
3. از **App settings > Basic** شناسه و رمز برنامه را بردارید.
4. در <https://developers.facebook.com/tools/explorer/> برنامه خود را در **Meta App** انتخاب کنید، **User or Page** را تغییر ندهید و چهار مجوز را اضافه کنید.
5. **Generate Access Token** را بزنید، دسترسی صفحه موردنظر را تأیید و توکن کاربر را کپی کنید.
6. توکن را وارد کنید و اتصال را بزنید. نشرینو توکن صفحه را دریافت می‌کند؛ متا همچنان می‌تواند آن را لغو کند.
7. برای نمایش عمومی پست‌ها وضعیت **Publish** برنامه و سیاست حریم خصوصی معتبر خود را بررسی کنید.

ورود مرورگری ممکن است به علت محدودیت نشانی بازگشت متا کار نکند؛ در این صورت از توکن استفاده کنید.
''';

const String _handoffIntro = '''
برای پروفایل شخصی و صفحه بدون تنظیمات توسعه‌دهنده قابل استفاده است. نشرینو متن را کپی و فیسبوک را باز می‌کند؛ متن را جای‌گذاری و خودتان انتشار را تأیید کنید.
''';

/// Connect forms for both tiers.
final List<ConnectSpec> facebookConnectSpecs = [
  ConnectSpec(
    tier: PlatformTier.byokApi,
    usesBrowser: true,
    intro: _byokIntro,
    redirectNote: 'نشانی بازگشت فقط برای ورود مرورگری است که توصیه نمی‌شود. متا ثبت نشانی فیسبوک را نمی‌پذیرد؛ اگر ورود مسدود شد از توکن Graph API Explorer استفاده کنید.',
    loopbackRedirectOk: false,
    customSchemeRedirectOk: false,
    fixedRedirectUri: facebookLoginSuccessUri,
    fields: const [
      ConnectField(
        key: 'app_id',
        label: 'شناسه برنامه',
        placeholder: '1234567890123456',
        help: 'در developers.facebook.com/apps از App settings > Basic شناسه App ID را بردارید.',
      ),
      ConnectField(
        key: 'app_secret',
        label: 'رمز برنامه',
        kind: FieldKind.password,
        secret: true,
        help: 'در App settings > Basic گزینه Show کنار App Secret را بزنید. برای توکن بلندمدت لازم است و روی دستگاه می‌ماند.',
      ),
      ConnectField(
        key: 'user_access_token',
        label: 'توکن کاربر از Graph API Explorer',
        kind: FieldKind.password,
        required: false,
        secret: true,
        help: 'روش پیشنهادی: در Graph API Explorer برنامه خود را انتخاب کنید، User or Page را تغییر ندهید و Generate Access Token را بزنید. فقط برای ورود مرورگری این فیلد را خالی بگذارید.',
      ),
      ConnectField(
        key: 'page',
        label: 'نام، شناسه، نام کاربری یا پیوند صفحه',
        required: false,
        help: 'نام، شناسه، نام کاربری یا پیوند صفحه را وارد کنید. اگر خالی باشد نخستین صفحه مجاز انتخاب می‌شود؛ برای تغییر صفحه دوباره متصل شوید.',
      ),
      ConnectField(
        key: 'scopes',
        label: 'مجوزها (پیشرفته)',
        required: false,
        defaultValue: 'pages_show_list,pages_read_engagement,pages_manage_posts,business_management',
        help: 'مجوزها را با ویرگول جدا کنید. اگر Invalid Scopes دریافت شد business_management را حذف کنید.',
      ),
    ],
  ),
  const ConnectSpec(
    tier: PlatformTier.handoff,
    intro: _handoffIntro,
    fields: [
      ConnectField(
        key: 'page_url',
        label: 'نشانی پروفایل یا صفحه (اختیاری)',
        kind: FieldKind.url,
        required: false,
        placeholder: 'https://www.facebook.com/YourPage',
        help: 'در رایانه، وقتی پیوندی برای اشتراک وجود ندارد این نشانی باز می‌شود.',
      ),
    ],
  ),
];
