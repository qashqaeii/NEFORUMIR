import '../../handoff/handoff_plan.dart';
import '../../model/account.dart';
import '../../model/platform_descriptor.dart';
import '../../model/post_variant.dart';
import '../../model/validation.dart';
import 'handoff_common.dart';

/// Google Business Profile updates ("posts") via hand-off.
///
/// The Business Profile API (`localPosts`) exists, but every Google Cloud
/// project starts with a quota of 0 requests per minute until Google approves
/// a separate access application, which needs a verified profile older than
/// 60 days and a business website. A FOSS app cannot ship one shared approved
/// project, so NEFORUM opens business.google.com (or the Google Maps app) with
/// the text on the clipboard and the user adds the post there
/// (Posts > Add post > Update).
class GoogleBusinessAdapter extends HandoffOnlyAdapter {
  /// Where owners manage their profile on a computer.
  static const String desktopUrl = 'https://business.google.com/';

  /// The standalone Google My Business app (`com.google.android.apps.vega`)
  /// was retired in 2022 (its Play listing is gone); owners now manage their
  /// profile on Google Search / business.google.com or in Google Maps.
  static const String androidPackage = 'com.google.android.apps.maps';

  /// Google Maps iOS URL scheme.
  static const String iosScheme = 'comgooglemaps://';

  /// Widely cited post limit (not on Google's own help pages).
  static const int summaryMax = 1500;

  /// Google Business Profile photo guidelines: 10 KB to 5 MB.
  static const int photoMaxBytes = 5 * 1024 * 1024;

  /// Google Business Profile video guidelines: up to 75 MB, 30 seconds.
  static const int videoMaxBytes = 75 * 1024 * 1024;
  static const int videoMaxSeconds = 30;

  /// Rough phone-number pattern: digit groups with the usual separators.
  static final RegExp _phone = RegExp(r'(?<![\w/.])\+?\(?\d{1,4}\)?(?:[\s.-]?\d{2,4}){2,4}(?![\w/])');

  /// True when [text] seems to contain a phone number (9 or more digits in
  /// one group run, so dates like 2026-10-07 do not count).
  static bool hasPhoneNumber(String text) =>
      _phone.allMatches(text).any((m) => m[0]!.replaceAll(RegExp(r'\D'), '').length >= 9);

  static const PlatformDescriptor _descriptor = PlatformDescriptor(
    id: 'google_business',
    name: 'Google Business Profile',
    shortName: 'Google Business',
    iconKey: 'google_business',
    homepage: 'https://business.google.com/',
    tiers: {PlatformTier.handoff},
    defaultTier: PlatformTier.handoff,
    text: TextRules(
      maxLength: summaryMax,
      counting: CountingRule.utf16,
      supportsHashtags: false,
      notes: 'حدود ۱۵۰۰ کاراکتر؛ گوگل سقف رسمی اعلام نکرده است. عنوان رویداد و پیشنهاد را در گوگل وارد کنید.',
    ),
    media: MediaRules(
      maxImages: 1,
      maxVideos: 1,
      imageMaxBytes: photoMaxBytes,
      videoMaxBytes: videoMaxBytes,
      videoMaxSeconds: videoMaxSeconds,
      imageMimeTypes: {'image/jpeg', 'image/png'},
      videoMimeTypes: {'video/mp4', 'video/quicktime'},
      notes: 'تصویر JPG/PNG از ۱۰ کیلوبایت تا ۵ مگابایت، حداقل ۲۵۰×۲۵۰ (پیشنهادی ۷۲۰×۷۲۰). ویدیو تا ۳۰ ثانیه و ۷۵ مگابایت، حداقل 720p.',
    ),
    personalAccountOk: false,
    accountRequirements: 'مالک یا مدیر نمایه تأییدشده باشید. انتشار در گوگل یا نقشه گوگل انجام می‌شود.',
    apiCostSummary: 'رایگان؛ دسترسی API نیازمند تأیید جداگانه گوگل است؛ نشرینو از انتشار دستی استفاده می‌کند.',
    setupGuide: 'docs/platforms/google_business.md',
    supportsLinkField: true,
  );

  @override
  SignInPolicy signInPolicyFor(ConnectedAccount account) => SignInPolicy.noConnection;

  @override
  PlatformDescriptor get descriptor => _descriptor;

  @override
  String get connectIntro => '''
**نمایه کسب‌وکار گوگل فقط انتشار دستی دارد.** نیازی به ساخت برنامه یا ورود در نشرینو نیست. سهمیه API پروژه جدید صفر است تا گوگل درخواست دسترسی را تأیید کند؛ برای درخواست باید نمایه تأییدشده و فعال حداقل ۶۰ روزه و وب‌سایت کسب‌وکار داشته باشید. نشرینو متن را کپی و [نمایه گوگل](https://business.google.com/) را باز می‌کند. پست‌ها (Posts)، افزودن پست (Add post)، به‌روزرسانی (Update) را انتخاب کنید و پس از افزودن محتوا انتشار را بزنید.''';

  @override
  List<ValidationIssue> validate(PostVariant variant, ConnectedAccount account) {
    final issues = [...super.validate(variant, account)];
    if (hasPhoneNumber(variant.text)) {
      issues.add(const ValidationIssue.warning(
        'google_business.phone_in_text',
        'گوگل ممکن است پست دارای اطلاعات تماس تأییدنشده را حذف کند؛ به‌جای شماره تلفن دکمه تماس را اضافه کنید',
        field: 'text',
      ));
    }
    return issues;
  }

  @override
  HandoffPlan? buildHandoff(PostVariant variant, {ConnectedAccount? account}) {
    final text = handoffFullText(variant);
    final link = (variant.link ?? '').trim();
    final hasMedia = variant.media.isNotEmpty;
    // Labels from Google's help page "How to make a post & track its status
    // for your Business Profile" (support.google.com/business/answer/7390603).
    final steps = <String>[
      'Open your profile on **business.google.com** (phone: your Business Profile in the Google Maps app), choose '
          '**Posts** > **Add post** and pick **Update**.',
      hasMedia
          ? 'متن را از کلیپ‌بورد جای‌گذاری و تصویر یا ویدیو را اضافه کنید.'
          : 'متن را از کلیپ‌بورد جای‌گذاری کنید.',
      if (link.isNotEmpty) 'در بخش دکمه، **Learn more** (اطلاعات بیشتر) را انتخاب و $link را وارد کنید',
      '**Post** (انتشار) را بزنید.',
    ];
    return HandoffPlan(
      platformId: descriptor.id,
      preferred: HandoffMethod.manual,
      clipboardText: nonEmptyOrNull(text),
      shareFiles: variant.media,
      androidPackage: androidPackage,
      iosScheme: iosScheme,
      desktopUrl: desktopUrl,
      instructions: [for (var i = 0; i < steps.length; i++) '${i + 1}. ${steps[i]}'].join('\n'),
      mediaNote: 'Google has no link that opens a prefilled update, so your text is on the clipboard'
          '${hasMedia ? ' and you add the photo or video yourself' : ''}.',
    );
  }
}
