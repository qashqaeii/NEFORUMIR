import 'package:uuid/uuid.dart';

import '../../handoff/handoff_plan.dart';
import '../../model/account.dart';
import '../../model/media.dart';
import '../../model/platform_descriptor.dart';
import '../../model/poll.dart';
import '../../model/post_variant.dart';
import '../../model/validation.dart';
import '../adapter_context.dart';
import '../connect_spec.dart';
import '../handoff_only/handoff_common.dart';
import '../network_options.dart';

/// YouTube Posts: the text, image, poll and quiz posts on a channel's Posts
/// tab (called the Community tab until 2025), YouTube's equivalent of a
/// tweet. Separate from [YouTubeAdapter], which uploads videos.
///
/// The YouTube Data API has no way to create posts: its resources cover
/// videos, playlists, comments and channel settings only, and it dropped
/// channel discussions on 2024-04-30 (developers.google.com/youtube/v3/
/// revision_history). Tools that automate posts drive YouTube's private web
/// API with the user's cookies, which YouTube's terms forbid. So NEFORUM
/// hands the post off: text on the clipboard, then youtube.com or the
/// YouTube app, where the user picks Create > Create post.
class YouTubePostsAdapter extends HandoffOnlyAdapter {
  /// Help page the limits below come from ("Create a post",
  /// support.google.com/youtube/answer/7124474).
  static const String helpUrl = 'https://support.google.com/youtube/answer/7124474';

  /// Create > Create post is in the top bar of every youtube.com page.
  static const String desktopUrl = 'https://www.youtube.com/';
  static const String androidPackage = 'com.google.android.youtube';
  static const String iosScheme = 'youtube://';

  /// "Up to 10 images per post, which can include animated GIFs", JPG, PNG,
  /// GIF or WEBP, up to 16 MB each.
  static const int maxImages = 10;
  static const int imageMaxBytes = 16 * 1024 * 1024;

  /// Longer posts are cut off behind "Read more" at about this length.
  static const int previewLength = 280;

  /// YouTube handles: 3 to 30 letters, digits, underscores, hyphens or dots
  /// (letters from any script).
  static final RegExp _handle = RegExp(r'^@[\p{L}\p{N}._-]{3,30}$', unicode: true);
  static final RegExp _channelId = RegExp(r'^UC[\w-]{22}$');

  static const PlatformDescriptor _descriptor = PlatformDescriptor(
    id: 'youtube_posts',
    options: youTubePostsOptions,
    name: 'پست‌های یوتیوب',
    shortName: 'پست یوتیوب',
    iconKey: 'youtube',
    homepage: 'https://www.youtube.com/',
    tiers: {PlatformTier.handoff},
    defaultTier: PlatformTier.handoff,
    text: TextRules(
      counting: CountingRule.utf16,
      notes: 'یوتیوب سقف طول پست را اعلام نکرده است؛ حدود ۲۸۰ کاراکتر اول پیش از «بیشتر بخوانید» نمایش داده می‌شود. متن نظرسنجی یا آزمون همان سؤال است.',
    ),
    media: MediaRules(
      maxImages: maxImages,
      imageMaxBytes: imageMaxBytes,
      imageMimeTypes: {'image/jpeg', 'image/png', 'image/gif', 'image/webp'},
      notes: 'حداکثر ۱۰ تصویر یا GIF با فرمت JPG/PNG/GIF/WEBP و حجم ۱۶ مگابایت برای هر فایل؛ تصویر مربع در فید مناسب‌تر است. به‌جای بارگذاری ویدیو، لینک ویدیوی یوتیوب را وارد کنید.',
    ),
    accountRequirements: 'هر کانالی که امکانات پیشرفته آن در YouTube Studio > Settings > Channel > Feature eligibility فعال باشد و مخصوص کودکان نباشد. حداقل تعداد مشترک ندارد. نشرینو وارد حساب نمی‌شود؛ انتشار در خود یوتیوب انجام می‌شود.',
    apiCostSummary: 'رایگان؛ API یوتیوب ویدیو بارگذاری می‌کند اما پست متنی نمی‌سازد. نشرینو متن را کپی و یوتیوب را باز می‌کند؛ گزینه Create > Create post را انتخاب کنید. برای ویدیو، حساب یوتیوب ویدیو را متصل کنید.',
    setupGuide: 'docs/platforms/youtube_posts.md',
    // YouTube Help "Create a post": text poll answers within 65 characters,
    // up to 4; image poll captions within 36 characters, up to 4 images;
    // quiz answers up to 80 characters, up to 4, one correct; quiz
    // explanation 500 characters at most.
    polls: PollRules(
      maxOptions: 4,
      optionMaxLength: 65,
      quizzes: true,
      quizOptionMaxLength: 80,
      quizExplanationMaxLength: 500,
      imagePolls: true,
      imageOptionMaxLength: 36,
      notes: 'نظرسنجی متنی، نظرسنجی تصویری (۲ تا ۴ تصویر همراه کپشن) و آزمون با یک پاسخ صحیح.',
    ),
  );

  @override
  SignInPolicy signInPolicyFor(ConnectedAccount account) => SignInPolicy.noConnection;

  @override
  PlatformDescriptor get descriptor => _descriptor;

  @override
  String get defaultDisplayName => 'پست‌های یوتیوب';

  @override
  String get connectIntro => '''
**پست‌های یوتیوب از طریق انتشار دستی منتشر می‌شوند.** این بخش مخصوص پست‌های متنی و تصویری تب پست‌های کانال است، نه ویدیو یا شورت. برای ویدیو، حساب ویدیوهای یوتیوب را متصل کنید.

API یوتیوب امکان ساخت پست متنی ندارد. نشرینو متن را کپی و یوتیوب را باز می‌کند. گزینه **ایجاد ← ایجاد پست** (در گوشی + و سپس پست) را انتخاب کنید، متن را جای‌گذاری، تصاویر را اضافه و انتشار را تأیید کنید.

امکانات پیشرفته کانال باید در YouTube Studio > Settings > Channel > Feature eligibility فعال باشد و کانال مخصوص کودکان نباشد. حداقل تعداد مشترک لازم نیست.''';

  @override
  List<ConnectSpec> get connectSpecs => [
        ConnectSpec(
          tier: PlatformTier.handoff,
          intro: connectIntro,
          loopbackRedirectOk: false,
          customSchemeRedirectOk: false,
          fields: [
            const ConnectField(
              key: 'channel',
              label: 'کانال شما',
              required: false,
              help: 'پیشنهادی: شناسه کانال (@name) یا لینک آن را وارد کنید تا نشرینو مستقیماً تب پست‌های کانال را باز کند.',
              placeholder: '@yourchannel',
            ),
            ConnectField(
              key: 'label',
              label: 'نام نمایشی',
              required: false,
              help: labelHelp,
              placeholder: defaultDisplayName,
            ),
          ],
        ),
      ];

  /// Normalises what the user typed into `@handle` or `channel/UC…`.
  /// Returns null for an empty field; throws [ConnectException] for
  /// something that is not a channel.
  static String? parseChannel(String input) {
    var s = input.trim();
    if (s.isEmpty) return null;
    if (s.startsWith('http://') || s.startsWith('https://') || s.startsWith('www.') || s.startsWith('youtube.com')) {
      final uri = Uri.tryParse(s.startsWith('http') ? s : 'https://$s');
      final host = uri?.host.toLowerCase() ?? '';
      if (uri == null || !(host == 'youtube.com' || host.endsWith('.youtube.com'))) {
        throw const ConnectException('این آدرس لینک کانال یوتیوب نیست', field: 'channel');
      }
      final seg = uri.pathSegments.where((x) => x.isNotEmpty).toList();
      if (seg.length >= 2 && seg.first == 'channel' && _channelId.hasMatch(seg[1])) return 'channel/${seg[1]}';
      if (seg.isEmpty || !seg.first.startsWith('@')) {
        throw const ConnectException('لینک کانال (youtube.com/@name) یا شناسه @name را وارد کنید', field: 'channel');
      }
      s = Uri.decodeComponent(seg.first);
    }
    if (_channelId.hasMatch(s)) return 'channel/$s';
    if (!s.startsWith('@')) s = '@$s';
    if (!_handle.hasMatch(s)) {
      throw const ConnectException('شناسه یوتیوب با @ شروع می‌شود و شامل ۳ تا ۳۰ حرف، عدد، نقطه، خط تیره یا زیرخط است',
          field: 'channel');
    }
    return s;
  }

  @override
  Future<ConnectResult> connect(PlatformTier tier, Map<String, String> input, AdapterContext ctx) async {
    if (tier != PlatformTier.handoff) {
      throw ConnectException('${descriptor.name} در نشرینو فقط از انتشار دستی پشتیبانی می‌کند');
    }
    final channel = parseChannel(input['channel'] ?? '');
    final label = (input['label'] ?? '').trim();
    if (label.length > HandoffOnlyAdapter.maxLabelLength) {
      throw const ConnectException('نام نمایشی باید کمتر از ${HandoffOnlyAdapter.maxLabelLength} کاراکتر باشد', field: 'label');
    }
    final handle = channel != null && channel.startsWith('@') ? channel : null;
    return ConnectResult(
      account: ConnectedAccount(
        id: '$id:handoff:${const Uuid().v4()}',
        platformId: id,
        tier: PlatformTier.handoff,
        displayName: label.isNotEmpty ? label : (handle ?? defaultDisplayName),
        handle: handle,
        profileUrl: channel == null ? null : 'https://www.youtube.com/$channel',
        createdAt: ctx.now(),
        config: {
          if (label.isNotEmpty) 'label': label,
          if (channel != null) 'channel': channel,
        },
      ),
    );
  }

  @override
  List<ValidationIssue> validate(PostVariant variant, ConnectedAccount account) {
    final issues = [...super.validate(variant, account)];
    final poll = variant.poll;
    if (poll != null && !poll.imageOptions && variant.media.isNotEmpty) {
      issues.add(const ValidationIssue.warning(
        'youtube_posts.poll_images',
        'نظرسنجی متنی یا آزمون یوتیوب تصویر نمی‌پذیرد؛ تصاویر ارسال نمی‌شوند (در نظرسنجی تصویری، تصاویر پاسخ‌ها هستند)',
        field: 'media',
      ));
    }
    if (handoffFullText(variant).length > previewLength) {
      issues.add(const ValidationIssue.info(
        'youtube_posts.read_more',
        'یوتیوب حدود $previewLength کاراکتر اول را نمایش می‌دهد؛ بقیه در بخش «بیشتر بخوانید» قرار می‌گیرد',
        field: 'text',
      ));
    }
    return issues;
  }

  /// The channel's Posts tab (where YouTube puts the post box) for the
  /// account's stored `channel` (`@handle` or `channel/UC…`, both checked to
  /// open the tab), or null when the account has none.
  static String? postsTabUrl(ConnectedAccount? account) {
    final channel = account?.configString('channel') ?? '';
    return channel.isEmpty ? null : 'https://www.youtube.com/$channel/posts';
  }

  @override
  HandoffPlan? buildHandoff(PostVariant variant, {ConnectedAccount? account}) {
    final text = handoffFullText(variant);
    final poll = variant.poll;
    final answers = poll?.cleanOptions ?? const <String>[];
    // A poll or quiz post cannot carry images; an image poll uses them as
    // its answers.
    final media = poll == null || poll.imageOptions ? variant.media : const <MediaAttachment>[];
    final images = media.length;
    final saveHint = 'در رایانه هر تصویر را کپی و در صورت پشتیبانی با Ctrl+V (در مک ⌘V) جای‌گذاری کنید؛ یا رسانه را در دانلودها ذخیره و به فرم منتقل کنید. در گوشی از اشتراک‌گذاری همراه رسانه برای ذخیره تصاویر استفاده کنید.';
    final postsTab = postsTabUrl(account);

    final steps = <String>[
      if (postsTab != null)
        'نشرینو تب **پست‌های** کانال شما را باز می‌کند؛ کادر پست بالای صفحه یا ایجاد ← ایجاد پست را انتخاب کنید. در برنامه یوتیوب دکمه + و سپس پست را بزنید.'
      else
        'در youtube.com گزینه **ایجاد ← ایجاد پست** را بزنید. در برنامه یوتیوب دکمه + و سپس پست را انتخاب کنید. اگر کانال خود را در نشرینو ثبت کنید، تب پست‌ها مستقیماً باز می‌شود.',
      if (text.isNotEmpty)
        poll == null
            ? 'متن در کلیپ‌بورد است؛ با Ctrl+V (در مک ⌘V) آن را جای‌گذاری کنید.'
            : 'سؤال در کلیپ‌بورد است؛ با Ctrl+V (در مک ⌘V) آن را جای‌گذاری کنید.',
      if (poll == null && images > 0)
        'گزینه تصویر را انتخاب و $images تصویر را اضافه کنید. $saveHint',
      if (poll != null && poll.imageOptions)
        'گزینه **نظرسنجی تصویری** را انتخاب کنید. $images تصویر را به‌ترتیب اضافه و کپشن‌های زیر را وارد کنید. $saveHint',
      if (poll != null && !poll.imageOptions && !poll.isQuiz)
        'گزینه **نظرسنجی** را انتخاب و ${answers.length} پاسخ زیر را اضافه کنید؛ هر پاسخ دکمه کپی دارد.',
      if (poll != null && poll.isQuiz) ...[
        'گزینه **آزمون** را انتخاب و ${answers.length} پاسخ زیر را اضافه کنید؛ هر پاسخ دکمه کپی دارد.',
        if (_correct(poll) != null) 'پاسخ ${_correct(poll)! + 1} را صحیح مشخص کنید: «${answers[_correct(poll)!]}».',
        if ((poll.explanation ?? '').trim().isNotEmpty) 'توضیحات زیر را جای‌گذاری کنید.',
      ],
      'دکمه **انتشار** را بزنید (یا برای زمان‌بندی، فلش کنار آن را انتخاب کنید).',
    ];

    final snippets = <HandoffSnippet>[
      if (poll != null)
        for (var i = 0; i < answers.length; i++)
          HandoffSnippet(
            poll.imageOptions ? 'کپشن تصویر ${i + 1}' : 'پاسخ ${i + 1}${poll.isQuiz && _correct(poll) == i ? ' (صحیح)' : ''}',
            answers[i],
          ),
      if (poll != null && poll.isQuiz && (poll.explanation ?? '').trim().isNotEmpty)
        HandoffSnippet('توضیحات', poll.explanation!.trim()),
    ];

    return HandoffPlan(
      platformId: descriptor.id,
      preferred: HandoffMethod.manual,
      clipboardText: nonEmptyOrNull(text),
      shareFiles: media,
      androidPackage: androidPackage,
      iosScheme: iosScheme,
      desktopUrl: postsTab ?? desktopUrl,
      instructions: [for (var i = 0; i < steps.length; i++) '${i + 1}. ${steps[i]}'].join('\n'),
      snippets: snippets,
      mediaNote: 'یوتیوب لینک باز کردن پست آماده ندارد؛ ${poll == null ? 'متن' : 'سؤال'} در کلیپ‌بورد است${images > 0 ? ' و تصاویر را در ویرایشگر اضافه کنید' : ''}${answers.isNotEmpty ? '؛ ${poll!.imageOptions ? 'کپشن‌ها' : 'پاسخ‌ها'} را از پایین یکی‌یکی کپی کنید' : ''}.',
      // On a computer the NEFORUM browser extension opens the post box on
      // this page and fills it in: text, images, poll or quiz answers.
      composerUrl: Uri.parse(postsTab ?? desktopUrl),
      composerInstructions: _composerSteps(poll, answers.length, images, postsTab != null),
    );
  }

  /// The steps when the browser extension fills in the post box.
  static String _composerSteps(PostPoll? poll, int answers, int images, bool postsTab) {
    final kind = poll == null
        ? null
        : poll.imageOptions
            ? 'نظرسنجی تصویری'
            : poll.isQuiz
                ? 'آزمون'
                : 'نظرسنجی';
    final filled = [
      if (poll == null) 'متن شما' else 'سؤال شما',
      if (poll == null && images > 0) images == 1 ? 'تصویر شما' : '$images تصویر شما',
      if (kind != null) '$kind همراه $answers ${poll!.imageOptions ? 'تصویر و کپشن' : 'پاسخ'}',
      if (poll != null && poll.isQuiz && _correct(poll) != null) 'پاسخ صحیح',
      if (poll != null && poll.isQuiz && (poll.explanation ?? '').trim().isNotEmpty) 'توضیحات',
    ];
    final list = filled.length < 2 ? filled.join() : '${filled.sublist(0, filled.length - 1).join(', ')} و ${filled.last}';
    final steps = [
      '${postsTab ? 'تب پست‌های کانال شما' : 'youtube.com'} باز می‌شود؛ در صورت نیاز وارد شوید. افزونه نشرینو کادر پست را باز و $list را اضافه می‌کند.',
      'اگر موردی ناقص است، از دکمه‌های **درج** پنل نشرینو یا دکمه‌های کپی زیر استفاده کنید.',
      'پست را بررسی و **انتشار** را بزنید (یا برای زمان‌بندی، فلش کنار آن را انتخاب کنید).',
    ];
    return [for (var i = 0; i < steps.length; i++) '${i + 1}. ${steps[i]}'].join('\n');
  }

  /// Index of the quiz's correct answer within [PostPoll.cleanOptions].
  static int? _correct(PostPoll poll) {
    final c = poll.correctIndex;
    if (c == null || c < 0 || c >= poll.options.length || poll.options[c].trim().isEmpty) return null;
    var index = 0;
    for (var i = 0; i < c; i++) {
      if (poll.options[i].trim().isNotEmpty) index++;
    }
    return index;
  }
}