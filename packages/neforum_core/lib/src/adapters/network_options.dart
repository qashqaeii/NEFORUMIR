import '../model/platform_descriptor.dart';

// The per-network options of a post, one list per network, each linked from
// its PlatformDescriptor.options. Every PostVariant.extra key an adapter reads
// is declared here once (test/post_options_declared_test.dart fails
// otherwise), and the app draws the customize sheet from these declarations.
//
// The choices follow each network's own API reference (apiField names the
// request field). `dart run tool/post_options_report.dart` prints the table.

const _api = {PlatformTier.openApi, PlatformTier.byokApi};

// ------------------------------------------------------------------ Telegram
// Bot API (core.telegram.org/bots/api). NEFORUM posts through the user's own
// bot, so nothing here depends on Telegram Premium.

/// `disable_notification` on every message of the post.
const String kTelegramSilent = 'silent';

/// `protect_content` on every message of the post.
const String kTelegramProtectContent = 'protectContent';

/// `show_caption_above_media` (sendPhoto, sendVideo, sendAnimation, and the
/// first InputMedia of an album).
const String kTelegramCaptionAbove = 'captionAboveMedia';

/// `has_spoiler` for these photos and videos (media ids), on top of the
/// spoiler every photo and video gets when the post is marked sensitive.
const String kTelegramSpoilerMedia = 'spoilerMedia';

/// `link_preview_options.is_disabled`.
const String kTelegramNoLinkPreview = 'disableLinkPreview';

/// `link_preview_options.url`.
const String kTelegramLinkPreviewUrl = 'linkPreviewUrl';

/// `link_preview_options.prefer_small_media` / `prefer_large_media`.
const String kTelegramLinkPreviewSize = 'linkPreviewSize';

/// `link_preview_options.show_above_text`.
const String kTelegramLinkPreviewAbove = 'linkPreviewAbove';

/// `message_thread_id`: the forum topic.
const String kTelegramTopic = 'topicId';

/// Several photos and videos as one album (`sendMediaGroup`) or as separate
/// messages.
const String kTelegramMediaGrouping = 'mediaGrouping';

/// `pinChatMessage` on the post's first message.
const String kTelegramPin = 'pin';

const List<PostOption> telegramOptions = [
  PostOption(
    key: kTelegramSilent,
    label: 'ارسال بی‌صدا',
    kind: PostOptionKind.toggle,
    defaultValue: false,
    help: 'اعضا پست را بدون صدای اعلان دریافت می‌کنند.',
    scope: PostOptionScope.postOrAccount,
    tiers: {PlatformTier.openApi},
    apiField: 'disable_notification',
  ),
  PostOption(
    key: kTelegramPin,
    label: 'سنجاق کردن پست',
    kind: PostOptionKind.toggle,
    defaultValue: false,
    help: 'اولین پیام پست در گفتگو سنجاق می‌شود.',
    gate: 'ربات باید مجوز سنجاق پیام داشته باشد: Edit messages of others در کانال یا Pin messages در گروه. در صورت رد تلگرام، پست بدون سنجاق باقی می‌ماند و دلیل نمایش داده می‌شود.',
    tiers: {PlatformTier.openApi},
    apiField: 'pinChatMessage',
  ),
  PostOption(
    key: kTelegramCaptionAbove,
    label: 'کپشن بالای رسانه',
    kind: PostOptionKind.toggle,
    defaultValue: false,
    help: 'متن به‌جای زیر رسانه، بالای تصویر، ویدیو یا آلبوم نمایش داده می‌شود.',
    gate: 'برای تصویر، ویدیو و GIF؛ کپشن فایل صوتی همیشه پایین آن قرار دارد.',
    scope: PostOptionScope.postOrAccount,
    tiers: {PlatformTier.openApi},
    apiField: 'show_caption_above_media',
  ),
  PostOption(
    key: kTelegramSpoilerMedia,
    label: 'پنهان کردن با پوشش هشدار',
    kind: PostOptionKind.mediaSelection,
    help: 'تصاویر و ویدیوهای انتخابی تا لمس کاربر محو می‌مانند؛ در پست حساس همه رسانه‌ها محو می‌شوند.',
    tiers: {PlatformTier.openApi},
    apiField: 'has_spoiler',
  ),
  PostOption(
    key: kTelegramNoLinkPreview,
    label: 'بدون پیش‌نمایش لینک',
    kind: PostOptionKind.toggle,
    defaultValue: false,
    help: 'لینک به‌صورت متن ساده و بدون کارت پیش‌نمایش نمایش داده می‌شود.',
    scope: PostOptionScope.postOrAccount,
    tiers: {PlatformTier.openApi},
    apiField: 'link_preview_options.is_disabled',
  ),
  PostOption(
    key: kTelegramProtectContent,
    label: 'جلوگیری از بازنشر و ذخیره',
    kind: PostOptionKind.toggle,
    defaultValue: false,
    help: 'اعضا نمی‌توانند پست را بازنشر یا تصاویر و ویدیوهای آن را ذخیره کنند.',
    scope: PostOptionScope.postOrAccount,
    surface: PostOptionSurface.more,
    tiers: {PlatformTier.openApi},
    apiField: 'protect_content',
  ),
  PostOption(
    key: kTelegramMediaGrouping,
    label: 'چند تصویر یا ویدیو',
    kind: PostOptionKind.choice,
    choices: [PostOptionChoice('separate', 'هر فایل در یک پیام')],
    defaultLabel: 'یک آلبوم',
    help: 'ارسال جداگانه حرکت GIF را حفظ می‌کند؛ کپشن همراه اولین پیام ارسال می‌شود.',
    scope: PostOptionScope.postOrAccount,
    surface: PostOptionSurface.more,
    tiers: {PlatformTier.openApi},
    apiField: 'sendMediaGroup',
  ),
  PostOption(
    key: kTelegramLinkPreviewSize,
    label: 'اندازه پیش‌نمایش لینک',
    kind: PostOptionKind.choice,
    choices: [PostOptionChoice('small', 'تصویر کوچک'), PostOptionChoice('large', 'تصویر بزرگ')],
    defaultLabel: 'انتخاب خودکار تلگرام',
    help: 'برای پیام متنی دارای لینک؛ بعضی سایت‌ها فقط یک اندازه دارند.',
    scope: PostOptionScope.postOrAccount,
    surface: PostOptionSurface.more,
    tiers: {PlatformTier.openApi},
    apiField: 'link_preview_options.prefer_small_media / prefer_large_media',
  ),
  PostOption(
    key: kTelegramLinkPreviewAbove,
    label: 'پیش‌نمایش لینک بالای متن',
    kind: PostOptionKind.toggle,
    defaultValue: false,
    scope: PostOptionScope.postOrAccount,
    surface: PostOptionSurface.more,
    tiers: {PlatformTier.openApi},
    apiField: 'link_preview_options.show_above_text',
  ),
  PostOption(
    key: kTelegramLinkPreviewUrl,
    label: 'لینک پیش‌نمایش',
    kind: PostOptionKind.text,
    hint: 'https://example.org/article',
    help: 'لینک موردنظر برای پیش‌نمایش؛ در صورت خالی بودن اولین لینک متن.',
    surface: PostOptionSurface.more,
    tiers: {PlatformTier.openApi},
    apiField: 'link_preview_options.url',
  ),
  PostOption(
    key: kTelegramTopic,
    label: 'موضوع',
    kind: PostOptionKind.number,
    hint: 'مثلاً 42',
    help: 'موضوع گروه؛ شماره آن در لینک پیام به شکل t.me/c/group/TOPIC/message قرار دارد.',
    gate: 'فقط گروه‌های دارای موضوع.',
    scope: PostOptionScope.postOrAccount,
    surface: PostOptionSurface.more,
    tiers: {PlatformTier.openApi},
    apiField: 'message_thread_id',
  ),
];

// ------------------------------------------------------------------- Discord

const List<PostOption> discordOptions = [
  PostOption(
    // The app's kMentionEveryoneKey; its default is a setting.
    key: 'mentionEveryone',
    label: 'منشن همه اعضا',
    kind: PostOptionKind.toggle,
    defaultValue: false,
    help: 'اولین پیام با @everyone آغاز می‌شود و همه اعضای کانال را مطلع می‌کند؛ پیش‌فرض در تنظیمات انتشار است.',
    apiField: 'content, allowed_mentions.parse',
  ),
  PostOption(
    key: 'disableLinkPreview',
    label: 'بدون پیش‌نمایش لینک',
    kind: PostOptionKind.toggle,
    defaultValue: false,
    help: 'لینک‌ها بدون محتوای جاسازی‌شده نمایش داده می‌شوند.',
    scope: PostOptionScope.postOrAccount,
    apiField: 'flags: SUPPRESS_EMBEDS',
  ),
];

// ------------------------------------------------------------------- Bluesky

const List<PostOption> blueskyOptions = [
  PostOption(
    key: 'bluesky.selfLabel',
    label: 'برچسب محتوا',
    kind: PostOptionKind.choice,
    choices: [
      PostOptionChoice('sexual', 'مضامین حساس'),
      PostOptionChoice('nudity', 'برهنگی'),
      PostOptionChoice('porn', 'بزرگسالان'),
      PostOptionChoice('graphic-media', 'رسانه حساس و صریح'),
    ],
    defaultLabel: 'هیچ‌کدام (برای پست حساس، رسانه حساس)',
    help: 'برچسب روی تصویر یا ویدیو؛ افرادی که این محتوا را پنهان کرده‌اند آن را نمی‌بینند.',
    gate: 'فقط پست دارای تصویر یا ویدیو.',
    tiers: {PlatformTier.openApi},
    apiField: 'labels (com.atproto.label.defs#selfLabels)',
  ),
  PostOption(
    key: 'bluesky.linkCard',
    label: 'کارت لینک',
    kind: PostOptionKind.toggle,
    defaultValue: true,
    help: 'کارت پیش‌نمایش لینک پست؛ در حالت خاموش لینک فقط در متن باقی می‌ماند.',
    scope: PostOptionScope.postOrAccount,
    surface: PostOptionSurface.more,
    tiers: {PlatformTier.openApi},
    apiField: 'embed (app.bsky.embed.external)',
  ),
];

// ------------------------------------------------------------------- Misskey

const List<PostOption> misskeyOptions = [
  PostOption(
    key: 'visibility',
    label: 'محدوده نمایش',
    kind: PostOptionKind.choice,
    choices: [
      PostOptionChoice('public', 'عمومی'),
      PostOptionChoice('home', 'صفحه اصلی (بدون نمایش در فید عمومی)'),
      PostOptionChoice('followers', 'دنبال‌کنندگان'),
      PostOptionChoice('specified', 'مستقیم (افراد منشن‌شده)'),
    ],
    defaultLabel: 'مطابق محدوده نمایش پست',
    scope: PostOptionScope.postOrAccount,
    apiField: 'visibility',
  ),
  PostOption(
    key: 'localOnly',
    label: 'فقط این سرور',
    kind: PostOptionKind.toggle,
    defaultValue: false,
    help: 'پست به سرورهای دیگر ارسال نمی‌شود؛ فقط کاربران سرور شما آن را می‌بینند.',
    scope: PostOptionScope.postOrAccount,
    apiField: 'localOnly',
  ),
  PostOption(
    key: 'reactionAcceptance',
    label: 'واکنش‌ها',
    kind: PostOptionKind.choice,
    choices: [
      PostOptionChoice('likeOnly', 'فقط پسندیدن'),
      PostOptionChoice('likeOnlyForRemote', 'فقط پسندیدن از سرورهای دیگر'),
      PostOptionChoice('nonSensitiveOnly', 'بدون واکنش حساس'),
      PostOptionChoice('nonSensitiveOnlyForLocalLikeOnlyForRemote', 'بدون واکنش حساس؛ فقط پسندیدن از سرورهای دیگر'),
    ],
    defaultLabel: 'همه واکنش‌ها',
    scope: PostOptionScope.postOrAccount,
    surface: PostOptionSurface.more,
    tiers: {PlatformTier.openApi},
    apiField: 'reactionAcceptance',
  ),
  PostOption(
    key: 'channelId',
    label: 'شناسه کانال',
    kind: PostOptionKind.text,
    hint: 'e.g. 9xyz1abc2d',
    help: 'پست در کانال میس‌کی منتشر می‌شود؛ شناسه آخرین بخش آدرس کانال است.',
    scope: PostOptionScope.postOrAccount,
    surface: PostOptionSurface.more,
    tiers: {PlatformTier.openApi},
    apiField: 'channelId',
  ),
  PostOption(
    key: 'visibleUserIds',
    label: 'قابل مشاهده برای (شناسه کاربران)',
    kind: PostOptionKind.text,
    help: 'ارائه نمی‌شود؛ پست مستقیم به افراد منشن‌شده می‌رسد و نیازی به شناسه ندارد.',
    surface: PostOptionSurface.internal,
    tiers: {PlatformTier.openApi},
    apiField: 'visibleUserIds',
  ),
  PostOption(
    key: 'replyId',
    label: 'پاسخ به (شناسه پست)',
    kind: PostOptionKind.text,
    help: 'ارائه نمی‌شود؛ نشرینو پست و رشته جدید منتشر می‌کند، نه پاسخ به پست‌های دیگر.',
    surface: PostOptionSurface.internal,
    tiers: {PlatformTier.openApi},
    apiField: 'replyId',
  ),
];

// --------------------------------------------------------------------- Lemmy

const List<PostOption> lemmyOptions = [
  PostOption(
    key: 'community',
    label: 'انجمن',
    kind: PostOptionKind.text,
    hint: 'e.g. selfhosted@lemmy.world',
    help: 'خالی: انجمن پیش‌فرض حساب.',
    apiField: 'community_id (looked up by name)',
  ),
  PostOption(
    key: 'nsfw',
    label: 'علامت‌گذاری محتوای حساس',
    kind: PostOptionKind.toggle,
    defaultValue: false,
    help: 'پست حساس به‌طور خودکار با این برچسب مشخص می‌شود.',
    apiField: 'nsfw',
  ),
  PostOption(
    key: 'communityId',
    label: 'شناسه انجمن',
    kind: PostOptionKind.number,
    hint: 'e.g. 1234',
    help: 'شناسه عددی انجمن لمی؛ بر نام انجمن اولویت دارد.',
    surface: PostOptionSurface.more,
    apiField: 'community_id',
  ),
  PostOption(
    key: 'languageId',
    label: 'شناسه زبان',
    kind: PostOptionKind.number,
    hint: 'e.g. 37',
    help: 'شناسه عددی زبان در لمی؛ خالی: زبان پست.',
    surface: PostOptionSurface.more,
    apiField: 'language_id',
  ),
];

// ------------------------------------------------------------------------- X

const List<PostOption> xOptions = [
  PostOption(
    key: 'replySettings',
    label: 'چه کسانی می‌توانند پاسخ دهند',
    kind: PostOptionKind.choice,
    choices: [
      PostOptionChoice('following', 'افرادی که دنبال می‌کنید'),
      PostOptionChoice('mentionedUsers', 'فقط افراد منشن‌شده'),
      PostOptionChoice('verified', 'حساب‌های تأییدشده'),
      PostOptionChoice('subscribers', 'مشترکان شما'),
    ],
    defaultLabel: 'همه',
    gate: 'گزینه مشترکان فقط برای حساب‌های دارای اشتراک.',
    scope: PostOptionScope.postOrAccount,
    tiers: {PlatformTier.byokApi},
    apiField: 'reply_settings',
  ),
  PostOption(
    key: kXArticleKey,
    label: 'انتشار به‌صورت مقاله ایکس',
    kind: PostOptionKind.toggle,
    defaultValue: false,
    help: 'مقاله پست به‌صورت مقاله بلند همراه عنوان، تصویر و لینک به ایکس ارسال می‌شود و به اشتراک Premium نیاز دارد؛ خاموش: نسخه کوتاه ارسال می‌شود.',
    gate: 'فقط زمانی که پست مقاله دارد.',
    scope: PostOptionScope.postOrAccount,
    tiers: {PlatformTier.byokApi},
  ),
];

/// 1.4.4: [PostOverrides.extra] key: `true` sends the post's article
/// ([Post.article]) to X as an X Article instead of the short version
/// ([PlatformDescriptor.articleOptionKey]).
const String kXArticleKey = 'xArticle';

// ------------------------------------------------------------------- Threads

const List<PostOption> threadsOptions = [
  PostOption(
    key: 'reply_control',
    label: 'چه کسانی می‌توانند پاسخ دهند',
    kind: PostOptionKind.choice,
    choices: [
      PostOptionChoice('accounts_you_follow', 'حساب‌هایی که دنبال می‌کنید'),
      PostOptionChoice('followers_only', 'دنبال‌کنندگان شما'),
      PostOptionChoice('mentioned_only', 'فقط افراد منشن‌شده'),
      PostOptionChoice('parent_post_author_only', 'فقط شما'),
    ],
    defaultLabel: 'همه',
    gate: 'فقط شما: نیازمند انتشار با کلید اختصاصی؛ در انتشار دستی قابل تنظیم نیست.',
    scope: PostOptionScope.postOrAccount,
    apiField: 'reply_control',
  ),
  PostOption(
    key: 'topic_tag',
    label: 'موضوع',
    kind: PostOptionKind.text,
    hint: 'e.g. Photography',
    help: 'یک موضوع برای هر پست؛ ۱ تا ۵۰ کاراکتر، بدون نقطه یا علامت &.',
    apiField: 'topic_tag',
  ),
];

// ------------------------------------------------------------------ Facebook

const List<PostOption> facebookOptions = [
  PostOption(
    key: 'placement',
    label: 'پست یا استوری',
    kind: PostOptionKind.choice,
    choices: [PostOptionChoice('feed', 'پست'), PostOptionChoice('story', 'استوری'), PostOptionChoice('feedAndStory', 'پست و استوری')],
    surface: PostOptionSurface.dedicated,
    tiers: {PlatformTier.byokApi},
  ),
  PostOption(
    key: 'storyMode',
    label: 'استوری (نسخه ۱٫۲)',
    kind: PostOptionKind.toggle,
    help: 'گزینه سازگاری استوری با نسخه‌های قدیمی برنامه.',
    surface: PostOptionSurface.internal,
    tiers: {PlatformTier.byokApi},
  ),
  PostOption(
    key: 'videoTitle',
    label: 'عنوان ویدیو',
    kind: PostOptionKind.text,
    help: 'عنوان ویدیو؛ خالی: عنوان پست.',
    surface: PostOptionSurface.more,
    tiers: {PlatformTier.byokApi},
    apiField: 'title (/{page-id}/videos)',
  ),
];

// ----------------------------------------------------------------- Instagram

const List<PostOption> instagramOptions = [
  PostOption(
    key: 'placement',
    label: 'پست یا استوری',
    kind: PostOptionKind.choice,
    choices: [PostOptionChoice('feed', 'پست'), PostOptionChoice('story', 'استوری'), PostOptionChoice('feedAndStory', 'پست و استوری')],
    surface: PostOptionSurface.dedicated,
  ),
  PostOption(
    key: 'storyMode',
    label: 'استوری (نسخه ۱٫۲)',
    kind: PostOptionKind.toggle,
    help: 'گزینه سازگاری استوری با نسخه‌های قدیمی برنامه.',
    surface: PostOptionSurface.internal,
  ),
  PostOption(
    key: 'shareToFeed',
    label: 'نمایش ریلز در فید',
    kind: PostOptionKind.toggle,
    defaultValue: true,
    help: 'خاموش: ریلز فقط در تب ریلز نمایش داده می‌شود.',
    gate: 'فقط یک ویدیو (ریلز).',
    scope: PostOptionScope.postOrAccount,
    tiers: {PlatformTier.byokApi},
    apiField: 'share_to_feed',
  ),
  PostOption(
    key: 'thumbOffsetMs',
    label: 'فریم کاور ریلز (میلی‌ثانیه)',
    kind: PostOptionKind.number,
    hint: 'e.g. 2500',
    help: 'زمان انتخاب کاور از ابتدای ویدیو؛ خالی: اولین فریم.',
    surface: PostOptionSurface.more,
    tiers: {PlatformTier.byokApi},
    apiField: 'thumb_offset',
  ),
];

// ------------------------------------------------------------------ LinkedIn

const List<PostOption> linkedInOptions = [
  PostOption(
    key: 'linkedinVisibility',
    label: 'محدوده نمایش',
    kind: PostOptionKind.choice,
    choices: [
      PostOptionChoice('PUBLIC', 'همه افراد'),
      PostOptionChoice('CONNECTIONS', 'فقط ارتباطات'),
      PostOptionChoice('LOGGED_IN', 'اعضای واردشده لینکدین'),
    ],
    defaultLabel: 'مطابق محدوده نمایش پست',
    scope: PostOptionScope.postOrAccount,
    tiers: {PlatformTier.byokApi},
    apiField: 'visibility',
  ),
  PostOption(
    key: 'linkedinDisableReshare',
    label: 'غیرفعال کردن بازنشر',
    kind: PostOptionKind.toggle,
    defaultValue: false,
    scope: PostOptionScope.postOrAccount,
    tiers: {PlatformTier.byokApi},
    apiField: 'isReshareDisabledByAuthor',
  ),
  PostOption(
    key: 'linkTitle',
    label: 'عنوان لینک',
    kind: PostOptionKind.text,
    help: 'عنوان کارت لینک مقاله؛ خالی: عنوان پست.',
    surface: PostOptionSurface.more,
    tiers: {PlatformTier.byokApi},
    apiField: 'content.article.title',
  ),
  PostOption(
    key: 'linkDescription',
    label: 'توضیحات لینک',
    kind: PostOptionKind.text,
    surface: PostOptionSurface.more,
    tiers: {PlatformTier.byokApi},
    apiField: 'content.article.description',
  ),
];

// -------------------------------------------------------------------- Reddit

const List<PostOption> redditOptions = [
  PostOption(
    key: 'subreddit',
    label: 'ساب‌ردیت',
    kind: PostOptionKind.text,
    hint: 'e.g. selfhosted (without r/)',
    help: 'خالی: ساب‌ردیت پیش‌فرض حساب.',
    aliases: ['sr'],
    apiField: 'sr',
  ),
  PostOption(
    key: 'flairId',
    label: 'شناسه برچسب انجمن',
    kind: PostOptionKind.text,
    hint: 'برخی ساب‌ردیت‌ها آن را الزامی می‌دانند',
    help: 'شناسه یکی از برچسب‌های ساب‌ردیت.',
    aliases: ['flair_id'],
    tiers: {PlatformTier.byokApi},
    apiField: 'flair_id',
  ),
  PostOption(
    key: 'nsfw',
    label: 'علامت‌گذاری محتوای حساس',
    kind: PostOptionKind.toggle,
    defaultValue: false,
    help: 'پست حساس به‌طور خودکار با این برچسب مشخص می‌شود.',
    tiers: {PlatformTier.byokApi},
    apiField: 'nsfw',
  ),
  PostOption(
    key: 'spoiler',
    label: 'علامت‌گذاری هشدار افشای محتوا',
    kind: PostOptionKind.toggle,
    defaultValue: false,
    help: 'پست دارای هشدار محتوا خودکار با این برچسب مشخص می‌شود.',
    tiers: {PlatformTier.byokApi},
    apiField: 'spoiler',
  ),
  PostOption(
    key: 'flairText',
    label: 'متن برچسب انجمن',
    kind: PostOptionKind.text,
    help: 'متن دلخواه برچسب در صورت پشتیبانی (حداکثر ۶۴ کاراکتر).',
    aliases: ['flair_text'],
    surface: PostOptionSurface.more,
    tiers: {PlatformTier.byokApi},
    apiField: 'flair_text',
  ),
  PostOption(
    key: 'bodyAsComment',
    label: 'متن به‌عنوان اولین دیدگاه',
    kind: PostOptionKind.toggle,
    defaultValue: true,
    help: 'پست‌های لینک، تصویر و ویدیو در ردیت متن جداگانه ندارند؛ با فعال‌سازی متن در اولین دیدگاه منتشر می‌شود.',
    scope: PostOptionScope.postOrAccount,
    surface: PostOptionSurface.more,
    tiers: {PlatformTier.byokApi},
  ),
  PostOption(
    key: 'sendReplies',
    label: 'اعلان پاسخ‌ها',
    kind: PostOptionKind.toggle,
    defaultValue: true,
    aliases: ['sendreplies'],
    scope: PostOptionScope.postOrAccount,
    surface: PostOptionSurface.more,
    tiers: {PlatformTier.byokApi},
    apiField: 'sendreplies',
  ),
  PostOption(
    key: 'resubmit',
    label: 'اجازه انتشار لینک تکراری',
    kind: PostOptionKind.toggle,
    defaultValue: true,
    help: 'خاموش: ردیت لینک موجود در ساب‌ردیت را رد می‌کند.',
    scope: PostOptionScope.postOrAccount,
    surface: PostOptionSurface.more,
    tiers: {PlatformTier.byokApi},
    apiField: 'resubmit',
  ),
  PostOption(
    key: 'videogif',
    label: 'ویدیو به‌صورت GIF',
    kind: PostOptionKind.toggle,
    defaultValue: false,
    help: 'ویدیو بی‌صدا و تکرارشونده پخش می‌شود.',
    surface: PostOptionSurface.more,
    tiers: {PlatformTier.byokApi},
    apiField: 'kind: videogif',
  ),
  PostOption(
    key: 'videoPoster',
    label: 'کاور ویدیو (مسیر فایل)',
    kind: PostOptionKind.text,
    help: 'Not offered: a file path on this device. Without it NEFORUM makes a plain dark poster, which Reddit replaces with a frame.',
    surface: PostOptionSurface.internal,
    tiers: {PlatformTier.byokApi},
    apiField: 'video_poster_url',
  ),
];

// -------------------------------------------------------------------- Tumblr

const List<PostOption> tumblrOptions = [
  PostOption(
    key: 'tumblrPostType',
    label: 'نوع پست',
    kind: PostOptionKind.choice,
    choices: [
      PostOptionChoice('quote', 'نقل‌قول'),
      PostOptionChoice('chat', 'گفتگو'),
      PostOptionChoice('audio', 'صوت (لینک SoundCloud، Spotify یا Bandcamp)'),
    ],
    defaultLabel: 'خودکار (متن، تصویر، ویدیو یا لینک)',
    help: 'Quote: the text is the quote. Chat: one line per speaker, like "Alex: hi". Audio: the post\'s link is the track.',
    tiers: {PlatformTier.byokApi},
    apiField: 'content blocks (NPF)',
  ),
  PostOption(
    key: 'tumblrQuoteSource',
    label: 'منبع نقل‌قول',
    kind: PostOptionKind.text,
    hint: 'نام گوینده؛ در صورت نبودن از عنوان استفاده می‌شود.',
    tiers: {PlatformTier.byokApi},
  ),
  PostOption(
    key: 'state',
    label: 'وضعیت انتشار',
    kind: PostOptionKind.choice,
    choices: [
      PostOptionChoice('published', 'منتشرشده'),
      PostOptionChoice('queue', 'در صف'),
      PostOptionChoice('draft', 'پیش‌نویس'),
      PostOptionChoice('private', 'خصوصی'),
    ],
    defaultLabel: 'مطابق محدوده نمایش پست',
    scope: PostOptionScope.postOrAccount,
    tiers: {PlatformTier.byokApi},
    apiField: 'state',
  ),
  PostOption(
    key: 'tumblrSourceUrl',
    label: 'آدرس منبع',
    kind: PostOptionKind.text,
    help: 'لینک منبع زیر پست؛ خالی: لینک پست.',
    surface: PostOptionSurface.more,
    tiers: {PlatformTier.byokApi},
    apiField: 'source_url',
  ),
  PostOption(
    key: 'linkTitle',
    label: 'عنوان لینک',
    kind: PostOptionKind.text,
    help: 'The title of the post\'s link card. Empty: the page\'s own (a sound file\'s: its artist and title).',
    surface: PostOptionSurface.more,
    tiers: {PlatformTier.byokApi},
    apiField: 'link block title',
  ),
  PostOption(
    key: 'linkDescription',
    label: 'توضیحات لینک',
    kind: PostOptionKind.text,
    surface: PostOptionSurface.more,
    tiers: {PlatformTier.byokApi},
    apiField: 'link block description',
  ),
];

// -------------------------------------------------------------------- TikTok
// Content Posting API. TikTok's content sharing guidelines ask apps to leave
// comments, Duet and Stitch off until the creator turns them on.

const List<PostOption> tikTokOptions = [
  PostOption(
    key: 'privacyLevel',
    label: 'مخاطبان ویدیو',
    kind: PostOptionKind.choice,
    choices: [
      PostOptionChoice('PUBLIC_TO_EVERYONE', 'همه'),
      PostOptionChoice('MUTUAL_FOLLOW_FRIENDS', 'دوستان'),
      PostOptionChoice('FOLLOWER_OF_CREATOR', 'دنبال‌کنندگان'),
      PostOptionChoice('SELF_ONLY', 'فقط من'),
    ],
    defaultLabel: 'فقط من',
    gate: 'برنامه‌های تأییدنشده تیک‌تاک فقط می‌توانند برای خود کاربر منتشر کنند.',
    tiers: {PlatformTier.byokApi},
    apiField: 'post_info.privacy_level',
  ),
  PostOption(
    key: 'allowComments',
    label: 'اجازه دیدگاه',
    kind: PostOptionKind.toggle,
    defaultValue: false,
    scope: PostOptionScope.postOrAccount,
    tiers: {PlatformTier.byokApi},
    apiField: 'post_info.disable_comment',
  ),
  PostOption(
    key: 'allowDuet',
    label: 'اجازه دوئت',
    kind: PostOptionKind.toggle,
    defaultValue: false,
    gate: 'فقط ویدیو.',
    scope: PostOptionScope.postOrAccount,
    tiers: {PlatformTier.byokApi},
    apiField: 'post_info.disable_duet',
  ),
  PostOption(
    key: 'allowStitch',
    label: 'اجازه استیچ',
    kind: PostOptionKind.toggle,
    defaultValue: false,
    gate: 'فقط ویدیو.',
    scope: PostOptionScope.postOrAccount,
    tiers: {PlatformTier.byokApi},
    apiField: 'post_info.disable_stitch',
  ),
  PostOption(
    key: 'isAigc',
    label: 'ساخته‌شده با هوش مصنوعی',
    kind: PostOptionKind.toggle,
    defaultValue: false,
    help: 'تیک‌تاک برچسب محتوای تولیدشده با هوش مصنوعی را اضافه می‌کند.',
    tiers: {PlatformTier.byokApi},
    apiField: 'post_info.is_aigc',
  ),
  PostOption(
    key: 'postMode',
    label: 'روش ارسال',
    kind: PostOptionKind.choice,
    choices: [PostOptionChoice('draft', 'پیش‌نویس در صندوق تیک‌تاک')],
    defaultLabel: 'پست',
    help: 'پیش‌نویس برای تکمیل در تیک‌تاک باقی می‌ماند؛ پیش‌نویس ویدیو کپشن ندارد.',
    surface: PostOptionSurface.more,
    tiers: {PlatformTier.byokApi},
    apiField: 'post_mode',
  ),
  PostOption(
    key: 'brandContent',
    label: 'همکاری تبلیغاتی پولی',
    kind: PostOptionKind.toggle,
    defaultValue: false,
    help: 'پست تبلیغ برند حامی است؛ تیک‌تاک برچسب همکاری پولی نمایش می‌دهد.',
    gate: 'در حالت فقط من در دسترس نیست.',
    surface: PostOptionSurface.more,
    tiers: {PlatformTier.byokApi},
    apiField: 'post_info.brand_content_toggle',
  ),
  PostOption(
    key: 'brandOrganic',
    label: 'تبلیغ کسب‌وکار خودم',
    kind: PostOptionKind.toggle,
    defaultValue: false,
    help: 'تیک‌تاک برچسب محتوای تبلیغاتی نمایش می‌دهد.',
    surface: PostOptionSurface.more,
    tiers: {PlatformTier.byokApi},
    apiField: 'post_info.brand_organic_toggle',
  ),
  PostOption(
    key: 'coverTimestampMs',
    label: 'فریم کاور ویدیو (میلی‌ثانیه)',
    kind: PostOptionKind.number,
    hint: 'e.g. 1000',
    surface: PostOptionSurface.more,
    tiers: {PlatformTier.byokApi},
    apiField: 'post_info.video_cover_timestamp_ms',
  ),
  PostOption(
    key: 'photoCoverIndex',
    label: 'تصویر کاور (۰ اولین تصویر است)',
    kind: PostOptionKind.number,
    hint: '0',
    gate: 'فقط پست تصویری.',
    surface: PostOptionSurface.more,
    tiers: {PlatformTier.byokApi},
    apiField: 'source_info.photo_cover_index',
  ),
  PostOption(
    key: 'autoAddMusic',
    label: 'افزودن موسیقی',
    kind: PostOptionKind.toggle,
    defaultValue: false,
    help: 'تیک‌تاک صدای پیشنهادی اضافه می‌کند.',
    gate: 'فقط پست تصویری.',
    surface: PostOptionSurface.more,
    tiers: {PlatformTier.byokApi},
    apiField: 'post_info.auto_add_music',
  ),
];

// ----------------------------------------------------------------- Pinterest

const List<PostOption> pinterestOptions = [
  PostOption(
    key: 'pinterestBoardId',
    label: 'شناسه برد',
    kind: PostOptionKind.text,
    hint: 'فقط عدد',
    help: 'خالی: برد انتخاب‌شده حساب.',
    aliases: ['board'],
    tiers: {PlatformTier.byokApi},
    apiField: 'board_id',
  ),
  PostOption(
    key: 'pinterestBoardSectionId',
    label: 'شناسه بخش برد',
    kind: PostOptionKind.text,
    hint: 'فقط عدد',
    surface: PostOptionSurface.more,
    tiers: {PlatformTier.byokApi},
    apiField: 'board_section_id',
  ),
  PostOption(
    key: 'pinterestCoverImageUrl',
    label: 'تصویر کاور ویدیو (لینک)',
    kind: PostOptionKind.text,
    hint: 'https://',
    gate: 'پین‌های ویدیویی.',
    surface: PostOptionSurface.more,
    tiers: {PlatformTier.byokApi},
    apiField: 'media_source.cover_image_url',
  ),
  PostOption(
    key: 'pinterestCoverKeyFrameSeconds',
    label: 'فریم کاور ویدیو (ثانیه)',
    kind: PostOptionKind.number,
    hint: '1',
    gate: 'پین ویدیویی بدون تصویر کاور.',
    surface: PostOptionSurface.more,
    tiers: {PlatformTier.byokApi},
    apiField: 'media_source.cover_image_key_frame_time',
  ),
  PostOption(
    key: 'pinterestMediaUrl',
    label: 'لینک رسانه',
    kind: PostOptionKind.text,
    help: 'توسط نشرینو تنظیم می‌شود؛ لینک رسانه موجود روی میزبان شما.',
    aliases: ['mediaUrl'],
    surface: PostOptionSurface.internal,
    tiers: {PlatformTier.byokApi},
    apiField: 'media_source.url',
  ),
];

// ------------------------------------------------------------------- YouTube

const List<PostOption> youTubeOptions = [
  PostOption(
    key: 'privacyStatus',
    label: 'محدوده نمایش',
    kind: PostOptionKind.choice,
    choices: [
      PostOptionChoice('public', 'عمومی'),
      PostOptionChoice('unlisted', 'فهرست‌نشده (فقط دارندگان لینک)'),
      PostOptionChoice('private', 'خصوصی'),
    ],
    defaultLabel: 'مطابق محدوده نمایش پست',
    tiers: {PlatformTier.byokApi},
    apiField: 'status.privacyStatus',
  ),
  PostOption(
    key: 'categoryId',
    label: 'دسته‌بندی',
    kind: PostOptionKind.choice,
    choices: [
      PostOptionChoice('1', 'فیلم و انیمیشن'),
      PostOptionChoice('2', 'خودرو و وسایل نقلیه'),
      PostOptionChoice('10', 'موسیقی'),
      PostOptionChoice('15', 'حیوانات'),
      PostOptionChoice('17', 'ورزش'),
      PostOptionChoice('19', 'سفر و رویدادها'),
      PostOptionChoice('20', 'بازی'),
      PostOptionChoice('22', 'افراد و وبلاگ‌ها'),
      PostOptionChoice('23', 'طنز'),
      PostOptionChoice('24', 'سرگرمی'),
      PostOptionChoice('25', 'اخبار و سیاست'),
      PostOptionChoice('26', 'آموزش و سبک زندگی'),
      PostOptionChoice('27', 'آموزش'),
      PostOptionChoice('28', 'علم و فناوری'),
      PostOptionChoice('29', 'سازمان‌های غیرانتفاعی و فعالیت اجتماعی'),
    ],
    defaultLabel: 'افراد و وبلاگ‌ها (پیش‌فرض یوتیوب)',
    scope: PostOptionScope.postOrAccount,
    tiers: {PlatformTier.byokApi},
    apiField: 'snippet.categoryId',
  ),
  PostOption(
    key: 'madeForKids',
    label: 'مخصوص کودکان',
    kind: PostOptionKind.toggle,
    defaultValue: false,
    help: 'یوتیوب برای هر ویدیو این گزینه را می‌پرسد؛ ویدیوهای کودک تبلیغات شخصی‌سازی‌شده و دیدگاه ندارند.',
    scope: PostOptionScope.postOrAccount,
    tiers: {PlatformTier.byokApi},
    apiField: 'status.selfDeclaredMadeForKids',
  ),
  PostOption(
    key: 'containsSyntheticMedia',
    label: 'محتوای تغییر‌یافته یا مصنوعی',
    kind: PostOptionKind.toggle,
    defaultValue: false,
    help: 'محتوای واقع‌گرایانه ساخته یا تغییر‌یافته با هوش مصنوعی یا ابزارهای دیگر؛ یوتیوب برچسب نمایش می‌دهد.',
    tiers: {PlatformTier.byokApi},
    apiField: 'status.containsSyntheticMedia',
  ),
  PostOption(
    key: 'notifySubscribers',
    label: 'اطلاع‌رسانی به مشترکان',
    kind: PostOptionKind.toggle,
    defaultValue: true,
    help: 'خاموش: ویدیو بدون اعلان به مشترکان منتشر می‌شود.',
    scope: PostOptionScope.postOrAccount,
    tiers: {PlatformTier.byokApi},
    apiField: 'notifySubscribers',
  ),
  PostOption(
    // YouTubeAdapter.thumbnailKey: a picture picked in its own control.
    key: 'thumbnail',
    label: 'تصویر بندانگشتی',
    kind: PostOptionKind.text,
    surface: PostOptionSurface.dedicated,
    gate: 'کانال تأییدشده لازم است؛ در صورت رد تصویر، ویدیو منتشر می‌شود و دلیل نمایش داده خواهد شد.',
    tiers: {PlatformTier.byokApi},
    apiField: 'thumbnails.set',
  ),
];

const List<PostOption> youTubePostsOptions = [
  PostOption(
    // The app's kTextCardChoiceKey: the app reads it, to give the target its
    // text card or not.
    key: 'textCardChoice',
    label: 'پست صرفاً متنی',
    kind: PostOptionKind.choice,
    choices: [PostOptionChoice('card', 'همراه کارت متنی (تصویر متن)'), PostOptionChoice('text', 'فقط متن')],
    defaultLabel: 'کارت متنی در صورت تولید برای شبکه دیگر',
    help: 'پست یوتیوب متن تنها یا همراه تصویر می‌پذیرد؛ همان کارت سایر شبکه‌ها استفاده می‌شود.',
  ),
];

// --------------------------------------------------------------------- Blogs

const PostOption _slug = PostOption(
  key: 'slug',
  label: 'نامک آدرس',
  kind: PostOptionKind.text,
  hint: 'my-post-title',
  help: 'آخرین بخش آدرس پست؛ خالی: از عنوان ساخته می‌شود.',
  surface: PostOptionSurface.more,
  tiers: _api,
);

const PostOption _canonical = PostOption(
  key: 'canonicalUrl',
  label: 'آدرس اصلی (Canonical)',
  kind: PostOptionKind.text,
  hint: 'https://',
  help: 'آدرس اولین انتشار برای انتساب محتوا توسط موتورهای جست‌وجو.',
  surface: PostOptionSurface.more,
  tiers: _api,
);

const PostOption _excerpt = PostOption(
  key: 'excerpt',
  label: 'خلاصه',
  kind: PostOptionKind.text,
  help: 'خلاصه کوتاه برای فهرست‌ها و پیش‌نمایش‌ها.',
  surface: PostOptionSurface.more,
  tiers: _api,
);

const PostOption _featuredImage = PostOption(
  key: 'featuredImage',
  label: 'اولین تصویر به‌عنوان تصویر شاخص',
  kind: PostOptionKind.toggle,
  defaultValue: true,
  help: 'خاموش: همه تصاویر در متن قرار می‌گیرند.',
  scope: PostOptionScope.postOrAccount,
  surface: PostOptionSurface.more,
  tiers: _api,
);

const PostOption _rawHtml = PostOption(
  key: 'html',
  label: 'متن به‌صورت HTML',
  kind: PostOptionKind.toggle,
  defaultValue: false,
  help: 'روشن: متن بدون تغییر ارسال می‌شود؛ خاموش: پاراگراف‌ها و لینک‌ها به HTML تبدیل می‌شوند.',
  surface: PostOptionSurface.more,
  tiers: _api,
);

const PostOption _rawHtmlFormat = PostOption(
  key: 'format',
  label: 'قالب متن',
  kind: PostOptionKind.text,
  help: 'گزینه سازگاری قالب HTML با نسخه‌های قدیمی.',
  surface: PostOptionSurface.internal,
  tiers: _api,
);

const PostOption _coverFromFirstImage = PostOption(
  key: 'coverFromFirstImage',
  label: 'اولین تصویر به‌عنوان کاور',
  kind: PostOptionKind.toggle,
  defaultValue: true,
  help: 'خاموش: همه تصاویر در متن قرار می‌گیرند.',
  scope: PostOptionScope.postOrAccount,
  surface: PostOptionSurface.more,
  tiers: _api,
);

const List<PostOption> wordPressOptions = [
  PostOption(
    key: 'status',
    label: 'وضعیت انتشار',
    kind: PostOptionKind.choice,
    choices: [
      PostOptionChoice('publish', 'منتشرشده'),
      PostOptionChoice('draft', 'پیش‌نویس'),
      PostOptionChoice('pending', 'در انتظار بررسی'),
      PostOptionChoice('private', 'خصوصی'),
    ],
    defaultLabel: 'مطابق تنظیمات حساب (با حفظ زمان‌بندی پست)',
    scope: PostOptionScope.postOrAccount,
    tiers: _api,
    apiField: 'status',
  ),
  PostOption(
    key: 'categories',
    label: 'دسته‌بندی‌ها',
    kind: PostOptionKind.text,
    hint: 'اخبار، تصاویر (نام یا شناسه)',
    help: 'با ویرگول جدا کنید؛ خالی: دسته‌بندی حساب.',
    scope: PostOptionScope.postOrAccount,
    tiers: _api,
    apiField: 'categories',
  ),
  _excerpt,
  _slug,
  _featuredImage,
  _rawHtml,
  _rawHtmlFormat,
];

/// 1.4.3 (integration): EmDash, which reads the same blog keys as
/// WordPress and Ghost.
const List<PostOption> emdashOptions = [
  PostOption(
    key: 'status',
    label: 'وضعیت انتشار',
    kind: PostOptionKind.choice,
    choices: [PostOptionChoice('published', 'منتشرشده'), PostOptionChoice('draft', 'پیش‌نویس')],
    defaultLabel: 'مطابق تنظیمات حساب',
    scope: PostOptionScope.postOrAccount,
    tiers: _api,
    apiField: 'status',
  ),
  _excerpt,
  _slug,
  _featuredImage,
];

const List<PostOption> ghostOptions = [
  PostOption(
    key: 'status',
    label: 'وضعیت انتشار',
    kind: PostOptionKind.choice,
    choices: [PostOptionChoice('published', 'منتشرشده'), PostOptionChoice('draft', 'پیش‌نویس')],
    defaultLabel: 'مطابق تنظیمات حساب (با حفظ زمان‌بندی پست)',
    scope: PostOptionScope.postOrAccount,
    tiers: _api,
    apiField: 'status',
  ),
  PostOption(
    key: 'ghostVisibility',
    label: 'چه کسانی می‌توانند بخوانند',
    kind: PostOptionKind.choice,
    choices: [
      PostOptionChoice('public', 'همه'),
      PostOptionChoice('members', 'اعضا'),
      PostOptionChoice('paid', 'اعضای پولی'),
      PostOptionChoice('tiers', 'سطوح عضویت مشخص (در گوست)'),
    ],
    defaultLabel: 'مطابق محدوده نمایش پست',
    scope: PostOptionScope.postOrAccount,
    tiers: _api,
    apiField: 'visibility',
  ),
  _excerpt,
  _slug,
  _canonical,
  _featuredImage,
  PostOption(
    key: 'ghostHtmlCard',
    label: 'کل پست در یک کارت HTML',
    kind: PostOptionKind.toggle,
    defaultValue: false,
    help: 'ویرایشگر گوست پست را بدون تغییر در یک کارت HTML نگه می‌دارد.',
    surface: PostOptionSurface.more,
    tiers: _api,
  ),
  _rawHtml,
  _rawHtmlFormat,
];

const List<PostOption> writeFreelyOptions = [
  PostOption(
    key: 'font',
    label: 'فونت',
    kind: PostOptionKind.choice,
    choices: [
      PostOptionChoice('norm', 'سریف'),
      PostOptionChoice('sans', 'بدون سریف'),
      PostOptionChoice('mono', 'تک‌عرض'),
      PostOptionChoice('wrap', 'تک‌عرض با شکست خط'),
      PostOptionChoice('code', 'کد'),
    ],
    defaultLabel: 'فونت وبلاگ',
    scope: PostOptionScope.postOrAccount,
    tiers: _api,
    apiField: 'font',
  ),
  PostOption(
    key: 'rtl',
    label: 'متن راست‌به‌چپ',
    kind: PostOptionKind.toggle,
    defaultValue: false,
    help: 'خاموش: راست‌چین فقط برای زبان‌های راست‌به‌چپ.',
    surface: PostOptionSurface.more,
    tiers: _api,
    apiField: 'rtl',
  ),
  _slug,
];

const List<PostOption> micropubOptions = [
  PostOption(
    key: 'postStatus',
    label: 'وضعیت انتشار',
    kind: PostOptionKind.choice,
    choices: [PostOptionChoice('published', 'منتشرشده'), PostOptionChoice('draft', 'پیش‌نویس')],
    defaultLabel: 'مطابق تنظیمات سایت (معمولاً انتشار)',
    scope: PostOptionScope.postOrAccount,
    apiField: 'post-status',
  ),
  PostOption(
    key: 'draft',
    label: 'پیش‌نویس',
    kind: PostOptionKind.toggle,
    help: 'گزینه قدیمی ذخیره پیش‌نویس برای سازگاری.',
    surface: PostOptionSurface.internal,
    apiField: 'post-status',
  ),
  PostOption(
    key: 'syndicateTo',
    label: 'بازنشر در',
    kind: PostOptionKind.text,
    hint: 'https://example.social/@me',
    help: 'شناسه مقصدهای بازنشر را با ویرگول جدا کنید؛ خالی: فهرست حساب.',
    scope: PostOptionScope.postOrAccount,
    surface: PostOptionSurface.more,
    apiField: 'mp-syndicate-to',
  ),
  PostOption(
    key: 'destination',
    label: 'مقصد',
    kind: PostOptionKind.text,
    help: 'شناسه وبلاگ مقصد؛ خالی: وبلاگ حساب.',
    scope: PostOptionScope.postOrAccount,
    surface: PostOptionSurface.more,
    apiField: 'mp-destination',
  ),
  PostOption(
    key: 'slug',
    label: 'نامک آدرس',
    kind: PostOptionKind.text,
    hint: 'my-post-title',
    surface: PostOptionSurface.more,
    apiField: 'mp-slug',
  ),
];

const List<PostOption> devtoOptions = [
  PostOption(
    key: 'draft',
    label: 'ذخیره پیش‌نویس',
    kind: PostOptionKind.toggle,
    defaultValue: false,
    scope: PostOptionScope.postOrAccount,
    tiers: _api,
    apiField: 'published',
  ),
  PostOption(
    key: 'series',
    label: 'مجموعه',
    kind: PostOptionKind.text,
    help: 'مقاله‌های با نام مجموعه یکسان به هم مرتبط می‌شوند.',
    surface: PostOptionSurface.more,
    tiers: _api,
    apiField: 'series',
  ),
  PostOption(
    key: 'description',
    label: 'توضیحات',
    kind: PostOptionKind.text,
    help: 'خلاصه زیر عنوان در فید و جست‌وجو.',
    surface: PostOptionSurface.more,
    tiers: _api,
    apiField: 'description',
  ),
  _canonical,
  PostOption(
    key: 'mainImage',
    label: 'تصویر کاور (لینک)',
    kind: PostOptionKind.text,
    hint: 'https://',
    surface: PostOptionSurface.more,
    tiers: _api,
    apiField: 'main_image',
  ),
  _coverFromFirstImage,
  PostOption(
    key: 'organizationId',
    label: 'شناسه سازمان',
    kind: PostOptionKind.number,
    help: 'مقاله به نام سازمانی که عضو آن هستید منتشر می‌شود.',
    scope: PostOptionScope.postOrAccount,
    surface: PostOptionSurface.more,
    tiers: _api,
    apiField: 'organization_id',
  ),
];

const List<PostOption> hashnodeOptions = [
  PostOption(
    key: 'subtitle',
    label: 'زیرعنوان',
    kind: PostOptionKind.text,
    tiers: _api,
    apiField: 'subtitle',
  ),
  PostOption(
    key: 'disableComments',
    label: 'غیرفعال کردن دیدگاه‌ها',
    kind: PostOptionKind.toggle,
    defaultValue: false,
    scope: PostOptionScope.postOrAccount,
    surface: PostOptionSurface.more,
    tiers: _api,
    apiField: 'disableComments',
  ),
  _slug,
  PostOption(
    key: 'canonicalUrl',
    label: 'آدرس اصلی (Canonical)',
    kind: PostOptionKind.text,
    hint: 'https://',
    help: 'آدرس اولین انتشار برای انتساب محتوا توسط موتورهای جست‌وجو.',
    surface: PostOptionSurface.more,
    tiers: _api,
    apiField: 'originalArticleURL',
  ),
  PostOption(
    key: 'coverImageUrl',
    label: 'تصویر کاور (لینک)',
    kind: PostOptionKind.text,
    hint: 'https://',
    surface: PostOptionSurface.more,
    tiers: _api,
    apiField: 'coverImageOptions.coverImageURL',
  ),
  _coverFromFirstImage,
];

// ----------------------------------------------------------------------- Art

const List<PostOption> flickrOptions = [
  PostOption(
    key: 'flickrContentType',
    label: 'نوع محتوا',
    kind: PostOptionKind.choice,
    choices: [PostOptionChoice('photo', 'تصویر'), PostOptionChoice('screenshot', 'اسکرین‌شات'), PostOptionChoice('art', 'اثر هنری یا تصویرسازی')],
    defaultLabel: 'اثر هنری یا تصویرسازی',
    scope: PostOptionScope.postOrAccount,
    tiers: {PlatformTier.byokApi},
    apiField: 'content_type',
  ),
];

const List<PostOption> inkbunnyOptions = [
  PostOption(
    key: 'inkbunnyType',
    label: 'نوع اثر',
    kind: PostOptionKind.choice,
    choices: [
      PostOptionChoice('1', 'تصویر یا پوستر'),
      PostOptionChoice('2', 'طرح اولیه'),
      PostOptionChoice('3', 'مجموعه تصاویر'),
      PostOptionChoice('4', 'کمیک'),
      PostOptionChoice('5', 'نمونه‌کار'),
      PostOptionChoice('13', 'برگه شخصیت'),
      PostOptionChoice('14', 'عکاسی'),
    ],
    defaultLabel: 'مطابق تنظیمات اینک‌بانی',
    tiers: {PlatformTier.openApi},
    apiField: 'type (api_editsubmission.php)',
  ),
  PostOption(
    key: 'inkbunnyScraps',
    label: 'انتقال به گالری فرعی',
    kind: PostOptionKind.toggle,
    defaultValue: false,
    help: 'اثر به‌جای گالری اصلی در گالری فرعی قرار می‌گیرد.',
    tiers: {PlatformTier.openApi},
    apiField: 'scraps',
  ),
];
