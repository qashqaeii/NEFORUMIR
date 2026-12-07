import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../activity/persian_date.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:neforum_core/neforum_core.dart' show PlatformTier;
import 'package:path/path.dart' as p;

import '../../brand/platform_brand.dart';
import '../../platform/browser_bridge.dart';
import '../../platform/env.dart';
import '../../state/providers.dart';
import '../../state/settings.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../../widgets/badges.dart';
import '../../widgets/layout.dart';
import '../../widgets/surfaces.dart';
import '../accounts/guide_sheet.dart';
import '../activity/time_format.dart';
import 'setting_row.dart';

/// Settings > Browser extension (desktop): the local bridge the NEFORUM
/// extension fills hand-offs from, pairing, paired browsers and the bundled
/// extension files.
class BrowserExtensionSection extends ConsumerStatefulWidget {
  const BrowserExtensionSection({super.key});

  @override
  ConsumerState<BrowserExtensionSection> createState() => _BrowserExtensionSectionState();
}

class _BrowserExtensionSectionState extends ConsumerState<BrowserExtensionSection> {
  late BrowserBridge _bridge;
  Timer? _tick;

  /// The code on screen; null when none (or after Cancel).
  PairingCode? _shown;
  int _pairedBefore = 0;

  /// The browsers installed on this computer, for "Opens in".
  List<InstalledBrowser> _installed = const [];

  @override
  void initState() {
    super.initState();
    _bridge = ref.read(servicesProvider).browserBridge;
    _bridge.pairing.addListener(_onPairing);
    // Looked up again each time, so a browser installed since shows up.
    unawaited(_loadInstalled(refresh: true));
  }

  Future<void> _loadInstalled({bool refresh = false}) async {
    final list = await BrowserBridge.installedBrowsers(refresh: refresh);
    if (mounted) setState(() => _installed = list);
  }

  /// A paired browser's name as the user knows it: its program's name.
  static String _nameOf(PairedBrowser b) => b.appName ?? b.label;

  Future<void> _setProgram(PairedBrowser b, InstalledBrowser program) async {
    await _bridge.setProgram(b.token, program);
    if (mounted) showToast(context, 'انتشار دستی این مرورگر در ${program.name} باز می‌شود', icon: Icons.check_circle_rounded);
  }

  /// "Other program…": a browser Windows doesn't list (a portable one).
  Future<void> _pickProgram(PairedBrowser b) async {
    final picked = await FilePicker.pickFiles(
      dialogTitle: 'انتخاب برنامه مرورگر',
      type: Env.isWindows ? FileType.custom : FileType.any,
      allowedExtensions: Env.isWindows ? const ['exe'] : null,
    );
    final path = picked.singleOrNull?.path;
    if (path == null || !mounted) return;
    var name = p.basenameWithoutExtension(path);
    if (name.isNotEmpty) name = name[0].toUpperCase() + name.substring(1);
    await _setProgram(b, InstalledBrowser(id: path, name: name));
  }

  @override
  void dispose() {
    _bridge.pairing.removeListener(_onPairing);
    _tick?.cancel();
    super.dispose();
  }

  bool get _expired => _shown != null && !_bridge.now().isBefore(_shown!.expiresAt);

  void _pair() {
    _pairedBefore = _bridge.browsers.value.length;
    final code = _bridge.startPairing();
    setState(() => _shown = code);
    _tick?.cancel();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {});
      if (_expired) _stopTicking();
    });
  }

  void _stopTicking() {
    _tick?.cancel();
    _tick = null;
  }

  void _cancel() {
    _shown = null;
    _stopTicking();
    _bridge.cancelPairing();
    if (mounted) setState(() {});
  }

  /// The code went away without Cancel: used, expired or tried too often.
  void _onPairing() {
    final shown = _shown;
    if (_bridge.pairing.value != null || shown == null || !mounted) return;
    _shown = null;
    _stopTicking();
    final list = _bridge.browsers.value;
    if (list.length > _pairedBefore) {
      showToast(context, 'به ${list.last.label} متصل شد', icon: Icons.check_circle_rounded);
    } else if (!_bridge.now().isBefore(shown.expiresAt)) {
      showToast(context, 'اعتبار کد پایان یافت؛ کد جدید بسازید.', icon: Icons.timer_off_outlined);
    } else {
      showToast(context, 'به دلیل تلاش‌های ناموفق متعدد، کد باطل شد؛ کد جدید بسازید.', icon: Icons.error_outline_rounded);
    }
    setState(() {});
  }

  Future<void> _showFiles() async {
    final dir = await BrowserBridge.revealExtensionFiles();
    if (!mounted || dir != null) return;
    showToast(context, 'فایل‌های افزونه در این نسخه موجود نیستند؛ راهنمای دریافت را ببینید.', icon: Icons.info_outline_rounded);
  }

  static String _postKeys() => Env.isMacOS ? '⌘+Enter' : 'Ctrl+Enter';

  /// How many different programs the paired browsers are (two Chrome
  /// profiles are one).
  static int _programs(List<PairedBrowser> list) => {for (final b in list) (b.app ?? browserFamily(b.label)).toLowerCase()}.length;

  Future<void> _swap() async {
    await _bridge.swapFirstTwo();
    final first = _bridge.browsers.value.firstOrNull;
    if (mounted && first != null) showToast(context, '${_nameOf(first)} اکنون مرورگر منتخب شماست', icon: Icons.swap_vert_rounded);
  }

  Future<void> _remove(PairedBrowser b) async {
    await _bridge.remove(b.token);
    if (mounted) showToast(context, '${_nameOf(b)} دیگر نمی‌تواند پست‌ها را تکمیل کند؛ دوباره متصل شوید.', icon: Icons.link_off_rounded);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider);
    final n = ref.read(settingsProvider.notifier);
    return ValueListenableBuilder<BrowserBridgeStatus>(
      valueListenable: _bridge.status,
      builder: (context, status, _) => ValueListenableBuilder<List<PairedBrowser>>(
        valueListenable: _bridge.browsers,
        builder: (context, browsers, _) => SettingsSection(
          title: 'Browser extension',
          icon: Icons.extension_outlined,
          subtitle: 'محتوا را در سایت مقصد تکمیل می‌کند؛ می‌توانید انتشار را تأیید کنید یا به افزونه بسپارید.',
          children: [
            SettingSwitch(
              title: 'تکمیل پست‌ها توسط افزونه',
              description: 'هنگام انتشار دستی، افزونه متن و رسانه را در صفحه مقصد وارد می‌کند. فقط همین رایانه می‌تواند متصل شود.',
              value: s.browserExtension,
              onChanged: (v) {
                if (!v) _cancel();
                n.update((x) => x.copyWith(browserExtension: v));
              },
            ),
            SettingRow(title: 'وضعیت', description: _statusText(status, s.browserExtension), trailing: _statusPill(status), stackOnCompact: true),
            SettingRow(
              title: 'نصب افزونه',
              description: 'افزونه همراه برنامه را در Chrome، Edge یا Firefox نصب کنید؛ مراحل در راهنما آمده است.',
              below: Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
                OutlinedButton.icon(onPressed: _showFiles, icon: const Icon(Icons.folder_open_outlined, size: 18), label: const Text('نمایش فایل‌های افزونه')),
                TextButton.icon(
                  onPressed: () => showGuideSheet(context, 'browser-extension', asset: 'browser-extension.md'),
                  icon: const Icon(Icons.menu_book_outlined, size: 18),
                  label: const Text('راهنما'),
                ),
              ]),
            ),
            SettingRow(
              title: 'اتصال مرورگر',
              description: 'در افزونه گزینه اتصال را انتخاب و کد نمایش‌داده‌شده را وارد کنید.',
              stackOnCompact: true,
              trailing: _shown != null
                  ? null
                  : OutlinedButton.icon(onPressed: status.listening ? _pair : null, icon: const Icon(Icons.link_rounded, size: 18), label: const Text('اتصال مرورگر')),
              below: _shown == null ? null : _codePanel(context, _shown!),
            ),
            SettingRow(
              title: 'مرورگرهای متصل',
              description: browsers.isEmpty
                  ? 'هنوز موردی وجود ندارد.'
                  : '${_programs(browsers) > 1 ? 'به ترتیب اولویت؛ انتشار دستی در اولین مرورگر باز می‌شود و فقط همان مرورگر فرم را خودکار تکمیل می‌کند. ' : ''}'
                      'نام برنامه مرورگر را بررسی کنید؛ مرورگرهای مبتنی بر Chromium ممکن است مشابه تشخیص داده شوند.',
              trailing: _programs(browsers) > 1
                  ? OutlinedButton.icon(onPressed: _swap, icon: const Icon(Icons.swap_vert_rounded, size: 18), label: const Text('جابه‌جایی'))
                  : null,
              stackOnCompact: true,
              below: browsers.isEmpty
                  ? null
                  : Column(children: [
                      for (var i = 0; i < browsers.length; i++)
                        _BrowserTile(
                          browser: browsers[i],
                          now: _bridge.now(),
                          first: i == 0 && browsers.length > 1,
                          onMakeFirst: i == 0 ? null : () => _bridge.makeFirst(browsers[i].token),
                          onRemove: () => _remove(browsers[i]),
                          installed: _installed,
                          onProgram: (program) => _setProgram(browsers[i], program),
                          onPickProgram: Env.isWindows || Env.isLinux ? () => _pickProgram(browsers[i]) : null,
                        ),
                    ]),
            ),
            SettingSwitch(
              title: 'باز کردن انتشار دستی در مرورگر منتخب',
              description: browsers.isEmpty
                  ? 'پس از اتصال مرورگر، انتشار دستی به‌جای مرورگر پیش‌فرض در آن باز می‌شود.'
                  : 'انتشار دستی در ${_nameOf(browsers.first)}${browsers.length > 1 ? ' (اولین مرورگر نصب‌شده در فهرست)' : ''} باز می‌شود، نه مرورگر پیش‌فرض.',
              value: s.browserOpenInFirst,
              onChanged: (v) => n.update((x) => x.copyWith(browserOpenInFirst: v)),
            ),
            SettingSwitch(
              title: 'انتشار با ${_postKeys()}',
              description: 'پس از تکمیل صفحه، با میانبر ${_postKeys()} یا دکمه انتشار اکنون، افزونه دکمه انتشار سایت را می‌زند. ممکن است سایت این کار را خودکارسازی تلقی کند؛ ابتدا محتوا را بررسی کنید.',
              value: s.browserQuickPost,
              onChanged: (v) => n.update((x) => x.copyWith(browserQuickPost: v)),
            ),
            SettingSwitch(
              title: 'انتشار خودکار',
              description: 'نشرینو مقصد را در مرورگر باز می‌کند؛ افزونه فرم را تکمیل می‌کند و پس از شمارش معکوس سه‌ثانیه‌ای منتشر می‌کند. با دکمه توقف می‌توانید انتشار را لغو کنید. زمان‌بندی به فعال بودن برنامه وابسته است. اگر اطلاعات ناقص باشد یا چند حساب از یک شبکه داشته باشید، تأیید شما لازم است. قوانین شبکه را بررسی کنید.',
              value: s.automaticHandoffPosting,
              onChanged: (v) => n.update((x) => x.copyWith(automaticHandoffPosting: v)),
            ),
            if (s.automaticHandoffPosting) _automaticNetworks(context, s, n),
            SettingSwitch(
              title: 'کپی بخش بعدی پس از بازگشت',
              description: 'بدون مرورگر متصل، متن ابتدا کپی می‌شود. پس از جای‌گذاری و بازگشت به نشرینو، بخش بعدی مانند پاسخ نظرسنجی، برچسب یا تصویر آماده می‌شود.',
              value: s.advanceHandoffOnReturn,
              onChanged: (v) => n.update((x) => x.copyWith(advanceHandoffOnReturn: v)),
            ),
          ],
        ),
      ),
    );
  }

  /// The networks automatic posting can apply to: those of the user's
  /// accounts that can hand off (also API accounts, which hand off when
  /// their quota runs out) on sites the extension fills in by itself, and
  /// always the ones whose terms forbid it, so their warning is seen.
  List<String> _handoffNetworks() {
    final registry = ref.read(registryProvider);
    final ids = <String>{
      for (final a in ref.watch(accountListProvider))
        if (kAutomaticPostingPlatforms.contains(a.platformId) && (registry.descriptor(a.platformId)?.tiers.contains(PlatformTier.handoff) ?? false)) a.platformId,
      ...kAutomationRestrictedPlatforms,
    };
    String name(String id) => registry.descriptor(id)?.name ?? id;
    return ids.toList()..sort((a, b) => name(a).toLowerCase().compareTo(name(b).toLowerCase()));
  }

  Widget _automaticNetworks(BuildContext context, AppSettings s, SettingsNotifier n) {
    final nf = context.nf;
    final registry = ref.watch(registryProvider);
    final restricted = [for (final id in kAutomationRestrictedPlatforms) registry.descriptor(id)?.name ?? id];
    final named = '${restricted.sublist(0, restricted.length - 1).join(', ')} and ${restricted.last}';
    return SettingRow(
      title: 'شبکه‌های دارای انتشار خودکار',
      description: 'برای خارج کردن شبکه از انتشار خودکار یا بازگرداندن آن، شبکه را انتخاب کنید.',
      stackOnCompact: true,
      below: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.warning_amber_rounded, size: 18, color: nf.warning),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Text(
              'شرایط استفاده $named انتشار اسکریپتی را ممنوع کرده و ممکن است حساب را تعلیق کند؛ بنابراین پیش‌فرض غیرفعال هستند. فعال‌سازی همچنان اختیاری است.',
              style: context.text.bodySmall?.copyWith(color: nf.warning),
            ),
          ),
        ]),
        const SizedBox(height: Space.sm),
        Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
          for (final id in _handoffNetworks())
            FilterChip(
              key: ValueKey('automatic-$id'),
              label: Text(registry.descriptor(id)?.name ?? id),
              avatar: kAutomationRestrictedPlatforms.contains(id) ? Icon(Icons.warning_amber_rounded, size: 18, color: nf.warning) : PlatformTile(id, size: 18),
              selected: s.postsHandoffAutomatically(id),
              onSelected: (on) {
                n.update((x) => x.copyWith(
                      automaticHandoffExcludedPlatforms: on
                          ? x.automaticHandoffExcludedPlatforms.where((p) => p != id).toList()
                          : {...x.automaticHandoffExcludedPlatforms, id}.toList(),
                    ));
                if (on && kAutomationRestrictedPlatforms.contains(id)) {
                  showToast(context, '${registry.descriptor(id)?.name ?? id} انتشار اسکریپتی را ممنوع کرده است؛ احتمال تعلیق حساب وجود دارد.', icon: Icons.warning_amber_rounded);
                }
              },
            ),
        ]),
      ]),
    );
  }

  static String? _statusText(BrowserBridgeStatus status, bool on) => switch (status.state) {
        BrowserBridgeState.listening => isFallbackPort(status.port)
            ? 'مرورگرهای متصل به نشرینو دسترسی دارند؛ صفحات وب دسترسی ندارند. پورت‌های معمول (${describePorts([...kBrowserBridgePorts.where((p) => !isFallbackPort(p))])}) باز نشدند؛ افزونه نسخه ۱٫۰٫۱ یا جدیدتر لازم است.'
            : 'مرورگرهای متصل به نشرینو دسترسی دارند؛ صفحات وب دسترسی ندارند.',
        BrowserBridgeState.portBusy => 'پورت‌های ${describePorts(kBrowserBridgePorts)} اشغال هستند؛ یک پورت آزاد کنید و افزونه را دوباره فعال کنید.',
        BrowserBridgeState.portBlocked => Env.isWindows
            ? 'ویندوز اجازه باز کردن پورت‌های ${describePorts(kBrowserBridgePorts)} را نداد. ممکن است Hyper-V یا برنامه دیگری آن‌ها را رزرو کرده باشد. پس از آزادسازی یا راه‌اندازی مجدد، افزونه را دوباره فعال کنید.'
            : 'سیستم اجازه باز کردن پورت‌های ${describePorts(kBrowserBridgePorts)} را نداد. فایروال یا برنامه دیگری ممکن است مانع باشد. پورت را آزاد و افزونه را دوباره فعال کنید.',
        _ => on ? 'در حال راه‌اندازی…' : 'انتشار دستی مانند قبل: کپی، باز کردن و جای‌گذاری.',
      };

  static Widget _statusPill(BrowserBridgeStatus status) => switch (status.state) {
        BrowserBridgeState.listening => StatusPill('فعال روی پورت ${status.port}', tone: Tone.success, icon: Icons.check_rounded, dense: false),
        BrowserBridgeState.portBusy => const StatusPill('پورت اشغال است', tone: Tone.warning, icon: Icons.warning_amber_rounded, dense: false),
        BrowserBridgeState.portBlocked => const StatusPill('پورت‌ها مسدود هستند', tone: Tone.warning, icon: Icons.block_rounded, dense: false),
        _ => const StatusPill('خاموش', dense: false),
      };

  Widget _codePanel(BuildContext context, PairingCode code) {
    final nf = context.nf;
    final left = code.expiresAt.difference(_bridge.now());
    final expired = left <= Duration.zero;
    final secs = (left.inMilliseconds / 1000).ceil();
    final mmss = '${secs ~/ 60}:${(secs % 60).toString().padLeft(2, '0')}';
    return NfWell(
      padding: const EdgeInsets.all(Space.lg),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(expired ? 'اعتبار کد پایان یافته است' : 'کد اتصال شما', style: context.text.labelSmall?.copyWith(color: nf.textFaint)),
            const SizedBox(height: Space.xs),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                '${code.code.substring(0, 3)} ${code.code.substring(3)}',
                style: monoStyle(context, size: 40, weight: FontWeight.w700, color: expired ? nf.textFaint : nf.text).copyWith(letterSpacing: 4),
              ),
            ),
            const SizedBox(height: Space.xs),
            Text(expired ? 'برای اتصال کد جدید بسازید.' : 'یک‌بار مصرف؛ اعتبار باقی‌مانده $mmss.', style: context.text.bodySmall?.copyWith(color: nf.textMuted)),
          ]),
        ),
        const SizedBox(width: Space.md),
        Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
          if (expired) ...[FilledButton(onPressed: _pair, child: const Text('کد جدید')), const SizedBox(height: Space.xs)],
          TextButton(onPressed: _cancel, style: TextButton.styleFrom(foregroundColor: nf.textMuted), child: const Text('انصراف')),
        ]),
      ]),
    );
  }
}

class _BrowserTile extends StatelessWidget {
  const _BrowserTile({
    required this.browser,
    required this.now,
    required this.onRemove,
    required this.installed,
    required this.onProgram,
    this.onPickProgram,
    this.first = false,
    this.onMakeFirst,
  });
  final PairedBrowser browser;
  final DateTime now;
  final VoidCallback onRemove;

  /// Shows the "First choice" badge.
  final bool first;

  /// Moves this browser to the top (null for the first one).
  final VoidCallback? onMakeFirst;

  /// The installed browsers "Opens in" offers.
  final List<InstalledBrowser> installed;
  final ValueChanged<InstalledBrowser> onProgram;

  /// "Other program…" (null where it is not offered).
  final VoidCallback? onPickProgram;

  static const _other = '\u0000other';

  Widget _opensIn(BuildContext context) {
    final nf = context.nf;
    final current = browser.app;
    final listed = current != null && installed.any((b) => b.id.toLowerCase() == current.toLowerCase());
    final items = <DropdownMenuItem<String>>[
      for (final b in installed) DropdownMenuItem(value: b.id, child: Text(b.name, overflow: TextOverflow.ellipsis)),
      if (current != null && !listed)
        DropdownMenuItem(value: current, child: Text(browser.appName ?? current, overflow: TextOverflow.ellipsis)),
      if (onPickProgram != null) const DropdownMenuItem(value: _other, child: Text('برنامه دیگر…')),
    ];
    final value = current == null ? null : (listed ? installed.firstWhere((b) => b.id.toLowerCase() == current.toLowerCase()).id : current);
    return Row(children: [
      Text('باز شدن در ', style: context.text.bodySmall?.copyWith(color: nf.textMuted)),
      Flexible(
        child: DropdownButton<String>(
          key: ValueKey('opens-in-${browser.token}'),
          value: value,
          hint: Text('انتخاب مرورگر', style: context.text.bodySmall?.copyWith(color: nf.warning)),
          isDense: true,
          isExpanded: true,
          underline: const SizedBox.shrink(),
          style: context.text.bodySmall?.copyWith(color: nf.text, fontWeight: FontWeight.w600),
          items: items,
          onChanged: (id) {
            if (id == null || id == current) return;
            if (id == _other) return onPickProgram?.call();
            final program = installed.where((b) => b.id == id).firstOrNull;
            if (program != null) onProgram(program);
          },
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final nf = context.nf;
    final used = relativeTime(browser.lastSeen.toLocal(), now: now.toLocal());
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.xs),
      child: Row(children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(color: nf.accentSoft, borderRadius: Radii.rSm),
          child: Icon(Icons.public_rounded, size: 19, color: nf.accent),
        ),
        const SizedBox(width: Space.md),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Flexible(child: Text(browser.appName ?? browser.label, style: context.text.titleSmall, overflow: TextOverflow.ellipsis)),
              if (first) ...[const SizedBox(width: Space.sm), const StatusPill('گزینه اول', tone: Tone.success, icon: Icons.star_rounded)],
            ]),
            Text(
              'اتصال در ${persianDate(browser.createdAt)} · آخرین استفاده ${used == 'now' ? 'همین حالا' : used}',
              style: context.text.bodySmall?.copyWith(color: nf.textMuted),
            ),
            _opensIn(context),
          ]),
        ),
        if (onMakeFirst != null)
          IconButton(onPressed: onMakeFirst, tooltip: 'انتخاب به‌عنوان گزینه اول', icon: const Icon(Icons.arrow_upward_rounded, size: 18), color: nf.textMuted),
        TextButton(onPressed: onRemove, style: TextButton.styleFrom(foregroundColor: nf.danger), child: const Text('حذف')),
      ]),
    );
  }
}
