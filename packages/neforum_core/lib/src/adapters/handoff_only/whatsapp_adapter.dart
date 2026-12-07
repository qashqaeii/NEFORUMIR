import '../../handoff/handoff_plan.dart';
import '../../model/account.dart';
import '../../model/platform_descriptor.dart';
import '../../model/post_variant.dart';
import '../../model/validation.dart';
import 'handoff_common.dart';

/// WhatsApp (chats, Status and Channels) via hand-off.
///
/// There is no API for Status or Channels, and the paid WhatsApp Business
/// Platform only sends messages to customers. NEFORUM therefore opens
/// WhatsApp with the text prefilled (`https://wa.me/?text=`) or shares the
/// media to the WhatsApp app; the user picks a chat, "My status" or a Channel
/// in WhatsApp's own picker and taps Send.
class WhatsAppAdapter extends HandoffOnlyAdapter {
  /// Android package of the consumer WhatsApp app.
  static const String androidPackage = 'com.whatsapp';

  /// Android package of the WhatsApp Business app (same share target).
  static const String businessAndroidPackage = 'com.whatsapp.w4b';

  /// iOS URL scheme (`whatsapp://send?text=` opens a prefilled message).
  static const String iosScheme = 'whatsapp://';

  /// Status videos longer than this may be cut by WhatsApp (unverified,
  /// rolled out in 2024; older clients use 30 s).
  static const int statusVideoSeconds = 60;

  static const PlatformDescriptor _descriptor = PlatformDescriptor(
    id: 'whatsapp',
    name: 'WhatsApp',
    iconKey: 'whatsapp',
    homepage: 'https://www.whatsapp.com/',
    tiers: {PlatformTier.handoff},
    defaultTier: PlatformTier.handoff,
    text: TextRules(
      // WhatsApp documents no message length limit; Status text and Channel
      // updates are typed in WhatsApp itself.
      maxLength: null,
      counting: CountingRule.utf16,
      supportsHashtags: false,
      notes: 'واتساپ سقف متن پیام را اعلام نکرده است. نشرینو متن را آماده می‌کند و شما گفتگو، وضعیت من یا کانال را انتخاب می‌کنید.',
    ),
    media: MediaRules(
      // WhatsApp Help Center (web/desktop): up to 100 photos or videos at once.
      maxImages: 100,
      maxVideos: 100,
      allowsMixedImageVideo: true,
      imageMimeTypes: {'image/jpeg', 'image/png', 'image/webp', 'image/gif'},
      videoMimeTypes: {'video/mp4', 'video/quicktime', 'video/3gpp'},
      notes: 'رسانه از پنجره اشتراک‌گذاری منتقل می‌شود؛ واتساپ تصاویر و ویدیوها را فشرده می‌کند. هر وضعیت یک تصویر یا ویدیو دارد.',
    ),
    personalAccountOk: true,
    accountRequirements: 'هر حساب واتساپ با برنامه گوشی یا نسخه وب و دسکتاپ؛ نشرینو وارد حساب نمی‌شود.',
    apiCostSummary: 'رایگان؛ واتساپ برای وضعیت و کانال رابط انتشار ندارد. رابط تجاری پولی فقط برای پیام مشتریان است. نشرینو واتساپ را باز می‌کند و شما ارسال را تأیید می‌کنید.',
    setupGuide: 'docs/platforms/whatsapp.md',
  );

  @override
  SignInPolicy signInPolicyFor(ConnectedAccount account) => SignInPolicy.noConnection;

  @override
  PlatformDescriptor get descriptor => _descriptor;

  @override
  String get connectIntro => '''
**واتساپ فقط از طریق انتشار دستی کار می‌کند.** نیازی به ساخت برنامه یا ورود در نشرینو نیست.

واتساپ برای وضعیت و کانال API عمومی انتشار ندارد. رابط تجاری ابری پولی برای پیام به مشتریان است و به حساب تجاری متا و شماره اختصاصی نیاز دارد؛ وضعیت و کانال را منتشر نمی‌کند.

نشرینو متن را آماده یا رسانه را به واتساپ منتقل می‌کند. گفتگو، وضعیت من یا کانال را انتخاب کنید و ارسال را بزنید.''';

  @override
  List<ValidationIssue> validate(PostVariant variant, ConnectedAccount account) {
    final issues = [...super.validate(variant, account)];
    final longVideo = variant.media.any(
        (m) => m.isVideo && m.durationMs != null && m.durationMs! > statusVideoSeconds * 1000);
    if (longVideo) {
      issues.add(const ValidationIssue.info(
        'whatsapp.status_video_length',
        'واتساپ ممکن است ویدیوهای وضعیت طولانی‌تر از حدود $statusVideoSeconds ثانیه را کوتاه کند؛ گفتگو و کانال ویدیوی طولانی‌تر می‌پذیرند',
        field: 'media',
      ));
    }
    if (variant.media.length > 1) {
      issues.add(const ValidationIssue.info(
        'whatsapp.status_multiple',
        'در وضعیت، هر تصویر یا ویدیو یک به‌روزرسانی جداگانه است',
        field: 'media',
      ));
    }
    return issues;
  }

  /// `https://wa.me/?text=<percent-encoded>`: no recipient, so WhatsApp asks
  /// who to send it to. wa.me redirects to `api.whatsapp.com/send/?text=`,
  /// which hands over to WhatsApp Web on desktop.
  static Uri webIntentFor(String text) => Uri.parse('https://wa.me/?text=${Uri.encodeComponent(text)}');

  @override
  HandoffPlan? buildHandoff(PostVariant variant, {ConnectedAccount? account}) {
    final text = handoffFullText(variant);
    final hasMedia = variant.media.isNotEmpty;
    return HandoffPlan(
      platformId: descriptor.id,
      preferred: hasMedia ? HandoffMethod.shareSheet : HandoffMethod.webIntent,
      webIntent: text.isEmpty ? null : webIntentFor(text),
      clipboardText: nonEmptyOrNull(text),
      shareText: nonEmptyOrNull(text),
      shareFiles: variant.media,
      androidPackage: androidPackage,
      iosScheme: iosScheme,
      desktopUrl: webUrl,
      instructions: hasMedia
          ? '1. در پنجره اشتراک‌گذاری **واتساپ** را انتخاب کنید؛ در رایانه نسخه وب یا دسکتاپ را باز و فایل‌ها را اضافه کنید.\n'
              '2. وضعیت من، کانال یا گفتگو را انتخاب کنید.\n'
              '3. در صورت نیاز متن کلیپ‌بورد را به‌عنوان کپشن جای‌گذاری کنید.\n'
              '4. ارسال را بزنید.'
          : '1. واتساپ با متن آماده باز می‌شود.\n'
              '2. گفتگو یا کانال را انتخاب و ارسال کنید.\n'
              '3. برای وضعیت متنی، به به‌روزرسانی‌ها بروید، مداد را بزنید و متن کلیپ‌بورد را جای‌گذاری و ارسال کنید.',
      mediaNote: 'انتخاب مقصد در واتساپ انجام می‌شود؛ نشرینو نمی‌تواند وضعیت یا کانال را از پیش انتخاب کند. متن در کلیپ‌بورد نیز موجود است.',
      // On a computer: WhatsApp Web, where the browser extension adds the
      // text and files to the chat the user opens (wa.me forwards there).
      composerUrl: text.isEmpty ? Uri.parse(webUrl) : webIntentFor(text),
      composerInstructions: '1. واتساپ وب باز می‌شود؛ در صورت درخواست گوشی را متصل کنید.\n'
          '2. گفتگو یا کانال را انتخاب کنید.\n'
          '3. افزونه نشرینو ${hasMedia && text.isNotEmpty ? 'متن و فایل‌ها' : hasMedia ? 'فایل‌ها' : 'متن'} را اضافه می‌کند. اگر گفتگو هنوز باز نبود، در پنل افزونه دوباره درج کنید.\n'
          '4. بررسی کنید و ارسال را بزنید.',
    );
  }

  /// WhatsApp Web, where the browser extension fills in the open chat.
  static const String webUrl = 'https://web.whatsapp.com/';
}
