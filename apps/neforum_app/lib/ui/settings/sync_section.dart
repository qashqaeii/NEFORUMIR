import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:neforum_core/neforum_core.dart' hide Visibility;

import '../../platform/env.dart';
import '../../platform/files_app_folder.dart';
import '../../platform/folder_access.dart';
import '../../state/cloud_sync.dart';
import '../../state/providers.dart';
import '../../state/settings.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../../widgets/layout.dart';
import '../../widgets/passphrase_input.dart';
import '../../widgets/surfaces.dart';
import '../accounts/guide_sheet.dart';
import 'setting_row.dart';

/// Settings > Sync: one encrypted file in the user's own storage that every
/// device reads and writes, KeePassXC style.
class SyncSection extends ConsumerWidget {
  const SyncSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(servicesProvider);
    final settings = ref.watch(settingsProvider);
    final available = !s.demo && !Env.isWeb;
    final provider = syncProviderById(settings.syncProviderId);
    return SettingsSection(
      title: 'Sync',
      icon: Icons.sync_rounded,
      subtitle: 'همگام‌سازی حساب‌ها، کلیدها، پست‌ها و تنظیمات بین دستگاه‌ها از طریق فضای ذخیره‌سازی شما.',
      children: [
        if (!settings.syncOn)
          SettingRow(
            title: 'همگام‌سازی بین دستگاه‌ها',
            description: available
                ? 'نشرینو یک فایل رمزگذاری‌شده در پوشه ابری، سرور WebDAV یا مخزن S3 نگهداری می‌کند. هر دستگاه آن را می‌خواند و به‌روزرسانی می‌کند؛ سرویس ذخیره‌سازی فقط فایل رمزگذاری‌شده را می‌بیند و سرور مرکزی نشرینو وجود ندارد.'
                : 'در فضای کاری آزمایشی در دسترس نیست.',
            trailing: Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
              FilledButton.icon(
                onPressed: available ? () => showDialog<void>(context: context, builder: (_) => const SyncSetupDialog()) : null,
                icon: const Icon(Icons.sync_rounded, size: 18),
                label: const Text('راه‌اندازی…'),
              ),
              TextButton(onPressed: () => showGuideSheet(context, 'sync', asset: 'sync.md'), child: const Text('راهنمای عملکرد')),
            ]),
            stackOnCompact: true,
          )
        else
          ValueListenableBuilder<CloudSyncStatus>(
            valueListenable: s.cloudSync.status,
            builder: (context, st, _) => _OnRows(settings: settings, provider: provider, status: st),
          ),
      ],
    );
  }
}

class _OnRows extends ConsumerWidget {
  const _OnRows({required this.settings, required this.provider, required this.status});
  final AppSettings settings;
  final SyncProvider? provider;
  final CloudSyncStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nf = context.nf;
    final s = ref.read(servicesProvider);
    final where = switch (provider?.kind) {
      SyncBackendKind.folder => settings.syncConfig['folder'] ?? '',
      SyncBackendKind.googleDrive => 'پوشه همگام‌سازی در گوگل درایو شما',
      SyncBackendKind.webdav => settings.syncConfig['url'] ?? '',
      SyncBackendKind.s3 => '${settings.syncConfig['bucket'] ?? ''} at ${Uri.tryParse(settings.syncConfig['endpoint'] ?? '')?.host ?? ''}',
      null => '',
    };
    final last = status.lastSyncAt == null ? null : DateFormat.jm().format(status.lastSyncAt!.toLocal());
    final line = switch (status.phase) {
      CloudSyncPhase.syncing => 'Syncing…',
      CloudSyncPhase.error => status.message ?? 'همگام‌سازی ناموفق بود.',
      CloudSyncPhase.ok => last == null ? 'فعال' : 'به‌روز (آخرین همگام‌سازی: $last).',
      CloudSyncPhase.off => 'Starting…',
    };
    Future<void> turnOff() async {
      final sure = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('همگام‌سازی روی این دستگاه غیرفعال شود؟'),
          content: const Text(
              'اطلاعات این دستگاه حفظ می‌شود و خواندن و نوشتن فایل همگام‌سازی متوقف خواهد شد. فایل و سایر دستگاه‌ها تغییر نمی‌کنند.'),
          actions: [
            TextButton(onPressed: () => Navigator.of(c).pop(false), child: const Text('انصراف')),
            FilledButton(onPressed: () => Navigator.of(c).pop(true), child: const Text('غیرفعال کردن')),
          ],
        ),
      );
      if (sure != true) return;
      s.cloudSync.detach();
      await s.secrets.delete(kSyncSecretsKey);
      // Only this device's sign-in: revoking it at Google would also end the
      // other devices' access to the files NEFORUM made.
      await s.secrets.delete(kSyncOAuthKey);
      await s.storage.writeJson('sync-state.json', const <String, dynamic>{});
      await ref.read(settingsProvider.notifier).update((x) => x.copyWith(clearSync: true));
      if (context.mounted) showToast(context, 'همگام‌سازی این دستگاه غیرفعال شد', icon: Icons.sync_disabled_rounded);
    }

    final others = status.devices.entries.where((e) => e.key != status.deviceId).toList()
      ..sort((a, b) => b.value.seenAt.compareTo(a.value.seenAt));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SettingRow(
        title: 'همگام‌سازی با ${provider?.name ?? 'فضای ذخیره‌سازی شما'}',
        description: '$line${where.isEmpty ? '' : '\n$where'}',
        trailing: Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
          OutlinedButton.icon(
            onPressed: status.phase == CloudSyncPhase.syncing ? null : () => s.cloudSync.syncNow(),
            icon: const Icon(Icons.sync_rounded, size: 18),
            label: const Text('همگام‌سازی اکنون'),
          ),
          TextButton(onPressed: () => showDialog<void>(context: context, builder: (_) => const SyncSetupDialog()), child: const Text('تغییر…')),
          TextButton(onPressed: turnOff, child: const Text('غیرفعال کردن')),
          TextButton(onPressed: () => showGuideSheet(context, 'sync', asset: 'sync.md'), child: const Text('راهنمای عملکرد')),
        ]),
        stackOnCompact: true,
      ),
      if (others.isNotEmpty)
        SettingRow(
          title: 'دستگاه‌های دیگر',
          below: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final d in others)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text(
                  '${d.value.label.isEmpty ? d.value.platform : d.value.label} · NEFORUM ${d.value.appVersion} · last seen ${DateFormat.yMMMd().add_jm().format(d.value.seenAt.toLocal())}',
                  style: context.text.bodySmall?.copyWith(color: nf.textMuted),
                ),
              ),
          ]),
        ),
    ]);
  }
}

/// 1.3.5: the answer to the dry run before a first sync.
enum SyncJoinChoice {
  /// Join with the setup the dry run showed.
  join,

  /// Show the dry run again with the other side's setup winning.
  swap,
}

/// 1.3.5: the dry run before this device's first sync with an existing
/// file: what it gets, what it gives, whose setup wins where both differ.
/// Pops a [SyncJoinChoice], or `null` when cancelled.
class SyncJoinDialog extends StatelessWidget {
  const SyncJoinDialog({super.key, required this.summary});
  final SyncJoinSummary summary;

  @override
  Widget build(BuildContext context) {
    final nf = context.nf;
    return AlertDialog(
      title: const Text('به فایل همگام‌سازی متصل شوید؟'),
      content: SizedBox(
        width: 480,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(summary.headline, style: context.text.bodyLarge),
          const SizedBox(height: Space.sm),
          for (final line in summary.details)
            Padding(
              padding: const EdgeInsets.only(top: Space.xs),
              child: Text(line, style: context.text.bodySmall?.copyWith(color: nf.textMuted)),
            ),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('انصراف')),
        TextButton(onPressed: () => Navigator.of(context).pop(SyncJoinChoice.swap), child: Text(summary.swapLabel)),
        FilledButton(onPressed: () => Navigator.of(context).pop(SyncJoinChoice.join), child: const Text('اتصال')),
      ],
    );
  }
}

/// Choose the storage, fill in where the file is, and the passphrase.
class SyncSetupDialog extends ConsumerStatefulWidget {
  /// [opened]: a sync file tapped in the Files app, already chosen.
  /// [only]: 1.4.4, the first-start shortcuts. Only that kind of storage is
  /// listed, and when this device has just one of it (Google Drive,
  /// directly) its form opens straight away. "Other storage" lists them all.
  const SyncSetupDialog({super.key, this.opened, this.only});
  final PickedLocation? opened;
  final SyncBackendKind? only;

  @override
  ConsumerState<SyncSetupDialog> createState() => _SyncSetupDialogState();
}

class _SyncSetupDialogState extends ConsumerState<SyncSetupDialog> {
  SyncProvider? _provider;

  /// The kind of storage the list is narrowed to (see [SyncSetupDialog.only]).
  SyncBackendKind? _only;
  final _fields = <String, TextEditingController>{};
  final _passphrase = TextEditingController();
  final _passphraseFormat = PassphraseInputFormatter();
  String? _folder;

  /// The picked location's bookmark (phones and tablets), and whether it is
  /// the sync file itself rather than its folder.
  String? _bookmark;
  bool _isFile = false;

  /// This device's Google Drive sign-in, when it has one (see kSyncOAuthKey),
  /// and the Client ID it belongs to.
  Map<String, String>? _oauth;
  String? _oauthClientId;
  bool _hidden = true, _saved = false, _busy = false;
  String? _error;
  String? _progress;

  TextEditingController _c(String key) => _fields.putIfAbsent(key, TextEditingController.new);

  @override
  void initState() {
    super.initState();
    final settings = ref.read(settingsProvider);
    final current = syncProviderById(settings.syncProviderId);
    if (current != null) {
      _pick(current);
      for (final e in settings.syncConfig.entries) {
        if (e.key == 'folder' && current.kind == SyncBackendKind.folder) {
          _folder = e.value;
        } else if (e.key == 'bookmark') {
          _bookmark = e.value;
        } else if (e.key == 'target') {
          _isFile = e.value == 'file';
        } else {
          _c(e.key).text = e.value;
        }
      }
      () async {
        final store = ref.read(servicesProvider).secrets;
        final secret = await store.read(kSyncSecretsKey) ?? const {};
        final oauth = await store.read(kSyncOAuthKey);
        if (!mounted) return;
        setState(() {
          _passphrase.text = secret['passphrase'] ?? '';
          _c('password').text = secret['password'] ?? '';
          _c('secretAccessKey').text = secret['secretAccessKey'] ?? '';
          _c('clientSecret').text = secret['clientSecret'] ?? '';
          _saved = _passphrase.text.isNotEmpty;
          if (oauth != null && current.kind == SyncBackendKind.googleDrive) {
            _oauth = Map.of(oauth);
            _oauthClientId = settings.syncConfig['clientId'];
          }
        });
      }();
    }
    final opened = widget.opened;
    if (opened != null) {
      final keep = current != null && current.kind == SyncBackendKind.folder;
      _pick(keep ? current : syncProviderById('folder')!);
      _folder = opened.name;
      _bookmark = opened.bookmark;
      _isFile = opened.isFile;
    }
    final only = widget.only;
    if (only != null && opened == null && current == null) {
      _only = only;
      final choices = _available(only);
      if (choices.length == 1) _pick(choices.single);
    }
  }

  /// The storage of [kind] this device can use, in the catalog's order.
  List<SyncProvider> _available(SyncBackendKind kind) =>
      [for (final x in syncProviders) if (x.kind == kind && x.availableOn(ios: Env.isIOS, android: Env.isAndroid)) x];

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    _passphrase.dispose();
    super.dispose();
  }

  void _pick(SyncProvider p) {
    setState(() {
      _provider = p;
      _error = null;
      if (p.kind == SyncBackendKind.webdav && _c('url').text.isEmpty) _c('url').text = p.urlTemplate ?? '';
      if (p.kind == SyncBackendKind.s3) {
        if (_c('endpoint').text.isEmpty) _c('endpoint').text = p.urlTemplate ?? '';
        if (_c('region').text.isEmpty && p.region != null) _c('region').text = p.region!;
        if (_c('folder').text.isEmpty) _c('folder').text = 'neforum';
      }
    });
  }

  Future<void> _chooseFolder([PickMode mode = PickMode.folder]) async {
    if (Env.isMobile) {
      try {
        final picked = await FilesAppFolder.pick(mode);
        if (picked == null || !mounted) return;
        // A copy the cloud app made when two devices collided: the other
        // devices keep using the real sync file.
        if (picked.isFile && isSyncConflictCopyName(picked.name)) {
          setState(() => _error = 'That is a copy a cloud app made (${picked.name}). Pick NEFORUM.neforumsync instead.');
          return;
        }
        setState(() {
          _folder = picked.name;
          _bookmark = picked.bookmark;
          _isFile = picked.isFile;
          _error = null;
        });
      } on PlatformException catch (e) {
        if (mounted) setState(() => _error = e.message ?? 'باز کردن انتخابگر فایل ناموفق بود.');
      } on MissingPluginException {
        if (mounted) setState(() => _error = 'انتخابگر فایل در این دستگاه در دسترس نیست؛ از WebDAV یا فضای سازگار با S3 استفاده کنید.');
      }
      return;
    }
    final path = await FilePicker.getDirectoryPath(dialogTitle: 'Choose the folder ${_provider?.name ?? 'your cloud app'} syncs');
    if (path != null && mounted) setState(() => _folder = path);
  }

  Map<String, String> get _config {
    final p = _provider!;
    String t(String k) => _c(k).text.trim();
    return switch (p.kind) {
      SyncBackendKind.folder => {
          'folder': ?_folder,
          if (Env.isMobile) 'bookmark': ?_bookmark,
          if (Env.isMobile && _isFile) 'target': 'file',
        },
      SyncBackendKind.googleDrive => {'clientId': t('clientId')},
      SyncBackendKind.webdav => {'url': t('url'), 'username': t('username')},
      SyncBackendKind.s3 => {
          'endpoint': t('endpoint'),
          if (t('region').isNotEmpty) 'region': t('region'),
          'bucket': t('bucket'),
          if (t('folder').isNotEmpty) 'folder': t('folder'),
          'accessKeyId': t('accessKeyId'),
          if (t('addressing').isNotEmpty) 'addressing': t('addressing'),
        },
    };
  }

  Map<String, String> get _secrets => {
        'passphrase': _passphrase.text,
        if (_provider?.kind == SyncBackendKind.webdav) 'password': _c('password').text,
        if (_provider?.kind == SyncBackendKind.s3) 'secretAccessKey': _c('secretAccessKey').text.trim(),
        if (_provider?.kind == SyncBackendKind.googleDrive) 'clientSecret': _c('clientSecret').text.trim(),
      };

  String? _missing() {
    final p = _provider;
    if (p == null) return 'محل ذخیره فایل همگام‌سازی را انتخاب کنید.';
    final c = _config;
    switch (p.kind) {
      case SyncBackendKind.folder:
        if (c['folder'] == null || (Env.isMobile && c['bookmark'] == null)) return Env.isMobile ? 'پوشه یا فایل همگام‌سازی را انتخاب کنید.' : 'پوشه را انتخاب کنید.';
      case SyncBackendKind.googleDrive:
        final id = c['clientId'] ?? '';
        if (id.isEmpty || _c('clientSecret').text.trim().isEmpty) return 'شناسه و رمز کلاینت نوع Desktop app گوگل کلاد را وارد کنید.';
        if (!id.endsWith('.apps.googleusercontent.com')) return 'شناسه کلاینت گوگل معتبر نیست؛ باید به .apps.googleusercontent.com ختم شود.';
      case SyncBackendKind.webdav:
        final u = Uri.tryParse(c['url'] ?? '');
        if (u == null || !u.hasScheme || u.host.isEmpty || (c['url'] ?? '').contains('<')) return 'آدرس کامل WebDAV را وارد کنید.';
        if ((c['username'] ?? '').isEmpty || _c('password').text.isEmpty) return 'نام کاربری و رمز عبور را وارد کنید.';
      case SyncBackendKind.s3:
        final u = Uri.tryParse(c['endpoint'] ?? '');
        if (u == null || !u.hasScheme || u.host.isEmpty || (c['endpoint'] ?? '').contains('<')) return 'آدرس کامل نقطه اتصال را وارد کنید.';
        if ((c['bucket'] ?? '').isEmpty || (c['accessKeyId'] ?? '').isEmpty || _c('secretAccessKey').text.trim().isEmpty) {
          return 'نام مخزن، کلید دسترسی و رمز آن را وارد کنید.';
        }
    }
    if (passphraseStrength(_passphrase.text) == PassphraseStrength.tooShort) return 'عبارت عبور باید حداقل ۱۰ کاراکتر داشته باشد.';
    if (!_saved) return 'تأیید کنید عبارت عبور را یادداشت کرده‌اید.';
    return null;
  }

  Future<void> _connect() async {
    final missing = _missing();
    if (missing != null) {
      setState(() => _error = missing);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _progress = 'در حال بررسی فضای ذخیره‌سازی…';
    });
    final s = ref.read(servicesProvider);
    final p = _provider!;
    final config = _config;
    var secrets = _secrets;
    // 1.4.3: the field writes codes in capitals with dashes, but a file
    // locked before that may hold the exact text the user typed.
    final attempts = passphraseAttempts(_passphrase.text, _passphraseFormat.typedFor(_passphrase.text));
    // Whether this attempt reuses this device's stored Google sign-in: when
    // that sign-in turns out dead, the next tap signs in again.
    final reused = p.kind == SyncBackendKind.googleDrive && _oauth != null && _oauthClientId == config['clientId'];
    try {
      Map<String, String>? oauth;
      if (p.kind == SyncBackendKind.googleDrive) {
        oauth = reused ? _oauth : null;
        if (oauth == null) {
          setState(() => _progress = 'در حال ورود به گوگل در مرورگر…');
          oauth = await _signInWithGoogle(config['clientId']!, secrets['clientSecret']!);
          _oauth = oauth;
          _oauthClientId = config['clientId'];
          if (mounted) setState(() => _progress = 'در حال بررسی گوگل درایو…');
        }
      }
      final trial = ref.read(settingsProvider).copyWith(syncProviderId: p.id, syncConfig: config);
      final backend = buildSyncBackend(trial, secrets, s.http, oauth: oauth, saveOAuth: (m) async => _oauth = oauth = m);
      if (backend == null) throw const SyncBackendException('برخی اطلاعات لازم وارد نشده‌اند.');
      await backend.check();
      setState(() => _progress = 'در حال یافتن فایل همگام‌سازی…');
      final blob = await backend.read();
      final before = ref.read(settingsProvider);
      final changedStorage = syncStorageIdentity(before.syncProviderId, before.syncConfig, filesApp: Env.isMobile) !=
          syncStorageIdentity(p.id, config, filesApp: Env.isMobile);
      if (blob != null && (!changedStorage || attempts.length > 1)) {
        // The same file: no dry run, but the passphrase must still open it,
        // or every sync after this one would fail. A new one with two ways
        // to read the passphrase: find the one that opens it. What opens
        // the file is what this device keeps.
        setState(() => _progress = 'در حال رمزگشایی فایل همگام‌سازی…');
        final (used, _) = await openWithPassphraseAttempts(attempts, (p) => openSyncFileOffThread(p, blob.bytes));
        secrets = {...secrets, 'passphrase': used};
      }
      // Joining an existing file: the dry run shows what this device gets
      // and gives, and whose setup wins where both differ; the user
      // confirms, or picks the other side's setup. The confirmed choice is
      // what the first sync then uses.
      SyncSeed? seed;
      if (blob != null && changedStorage) {
        setState(() => _progress = 'در حال رمزگشایی فایل همگام‌سازی…');
        final planner = await s.cloudSync.joinPlanner(backend, secrets['passphrase']!);
        try {
          SyncSeed? chosen;
          while (true) {
            final preview = await planner.preview(seed: chosen);
            if (!mounted) return;
            final answer = await showDialog<SyncJoinChoice>(
              context: context,
              builder: (_) => SyncJoinDialog(summary: describeJoinPreview(preview, chosen: chosen != null)),
            );
            if (answer == null) {
              if (mounted) {
                setState(() {
                  _busy = false;
                  _progress = null;
                });
              }
              return;
            }
            if (answer == SyncJoinChoice.join) {
              seed = preview.seed;
              break;
            }
            chosen = preview.seed == SyncSeed.thisDevice ? SyncSeed.file : SyncSeed.thisDevice;
            if (mounted) setState(() => _progress = 'در حال بررسی تغییرات…');
          }
        } finally {
          planner.dispose();
        }
      }
      var stored = config;
      if (p.kind == SyncBackendKind.folder && Env.isMacOS) {
        final bookmark = await FolderAccess.remember(config['folder']!);
        if (bookmark != null) stored = {...config, 'bookmark': bookmark};
      }
      // No sync still running in the old engine may save over what follows.
      s.cloudSync.detach();
      await s.secrets.write(kSyncSecretsKey, secrets);
      final signedIn = oauth;
      if (signedIn != null) {
        await s.secrets.write(kSyncOAuthKey, signedIn);
      } else {
        await s.secrets.delete(kSyncOAuthKey);
      }
      if (changedStorage) await s.storage.writeJson('sync-state.json', SyncEngine.joinState(seed));
      await ref.read(settingsProvider.notifier).update((x) => x.copyWith(syncProviderId: p.id, syncConfig: stored));
      if (!mounted) return;
      Navigator.of(context).pop();
      showToast(context, blob == null ? 'همگام‌سازی فعال شد؛ فایل ایجاد شد' : 'همگام‌سازی فعال شد؛ دستگاه متصل شد', icon: Icons.sync_rounded);
    } on Object catch (e) {
      final dead = (e is SyncBackendException && !e.temporary) || e is OAuthException;
      if (mounted) {
        setState(() {
          if (reused && dead) {
            _oauth = null;
            _oauthClientId = null;
          }
          _busy = false;
          _progress = null;
          _error = describeSyncError(e);
        });
      }
    }
  }

  /// "Create the sync file" is only for the first device: a second one
  /// would start a separate file next to the real one.
  Future<void> _confirmCreate() async {
    final go = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('فایل همگام‌سازی جدید ساخته شود؟'),
        content: const Text(
            'Only do this on your first device. If NEFORUM.neforumsync is already in that place, cancel and use Choose the sync file instead. '
            'If the picker asks whether to replace a file, do not replace it.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(c).pop(false), child: const Text('انصراف')),
          FilledButton(onPressed: () => Navigator.of(c).pop(true), child: const Text('ایجاد فایل')),
        ],
      ),
    );
    if (go == true) await _chooseFolder(PickMode.create);
  }

  /// Google's sign-in in the browser (the OS sign-in sheet on phones and
  /// Macs), with the user's own "Desktop app" client: Google sends the
  /// browser back to http://127.0.0.1, which NEFORUM listens on.
  Future<Map<String, String>> _signInWithGoogle(String clientId, String clientSecret) async {
    final s = ref.read(servicesProvider);
    final redirect = s.broker.chooseRedirectUri(loopbackOk: true, customSchemeOk: false);
    if (redirect.scheme != 'http') throw const SyncBackendException('ورود گوگل در این دستگاه در دسترس نیست.');
    final client = OAuthTokenSource.googleDriveClient(clientId: clientId, clientSecret: clientSecret);
    final tokens = await client.authorize(s.http, s.broker, redirectUri: redirect);
    if (tokens.refreshToken == null || tokens.refreshToken!.isEmpty) {
      throw const SyncBackendException('گوگل مجوز ورود پایدار ارائه نکرد؛ دوباره تلاش کنید.');
    }
    final granted = tokens.scope;
    if (granted != null && !granted.split(' ').contains(googleDriveScope)) {
      throw const SyncBackendException('مجوز گوگل درایو صادر نشد؛ دوباره وارد شوید و دسترسی به فایل‌های ایجادشده توسط برنامه را تأیید کنید.');
    }
    return tokens.toSecrets();
  }

  @override
  Widget build(BuildContext context) {
    final nf = context.nf;
    final p = _provider;
    return AlertDialog(
      title: Text(p == null ? (_only != null ? 'فایل همگام‌سازی کجاست؟' : 'فایل همگام‌سازی کجا ذخیره شود؟') : 'همگام‌سازی با ${p.name}'),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            if (p == null) ..._providerList(context) else ..._form(context, p),
            if (_error != null) ...[
              const SizedBox(height: Space.sm),
              Text(_error!, style: context.text.bodySmall?.copyWith(color: nf.danger)),
            ],
            if (_progress != null) ...[
              const SizedBox(height: Space.md),
              const LinearProgressIndicator(),
              const SizedBox(height: Space.xs),
              Text(_progress!, style: context.text.bodySmall),
            ],
          ]),
        ),
      ),
      actions: [
        if (p != null)
          TextButton(
            onPressed: _busy
                ? null
                : () => setState(() {
                      _provider = null;
                      // A list of one is no choice: back to every kind.
                      if (_only != null && _available(_only!).length < 2) _only = null;
                    }),
            child: const Text('بازگشت'),
          ),
        TextButton(onPressed: _busy ? null : () => Navigator.of(context).pop(), child: const Text('انصراف')),
        if (p != null) FilledButton(onPressed: _busy ? null : _connect, child: Text(_busy ? 'در حال اتصال…' : 'فعال‌سازی همگام‌سازی')),
      ],
    );
  }

  List<Widget> _providerList(BuildContext context) {
    final nf = context.nf;
    Widget group(String title, String sub, SyncBackendKind kind) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: Space.md),
          Text(title, style: context.text.titleSmall),
          Text(sub, style: context.text.bodySmall?.copyWith(color: nf.textMuted)),
          const SizedBox(height: Space.xs),
          Wrap(spacing: Space.xs, runSpacing: Space.xs, children: [
            for (final x in _available(kind)) ActionChip(label: Text(x.name), onPressed: () => _pick(x)),
          ]),
        ]);
    final only = _only;
    if (only != null) {
      return [
        Text('فضای ذخیره‌سازی دستگاه‌های دیگر را انتخاب کنید.', style: context.text.bodyMedium),
        switch (only) {
          SyncBackendKind.googleDrive => group('اتصال مستقیم به گوگل درایو', 'اتصال مستقیم با کلید گوگل کلاد شما.', only),
          SyncBackendKind.folder => group(
              Env.isIOS ? 'آی‌کلاد یا فضای ابری' : (Env.isAndroid ? 'فضای ابری یا پوشه همگام‌شده' : 'برنامه ابری این رایانه'),
              Env.isMobile ? 'فایل یا پوشه همگام‌سازی را در برنامه فایل‌ها انتخاب کنید.' : 'پوشه حاوی فایل همگام‌سازی را انتخاب کنید.',
              only),
          SyncBackendKind.webdav => group('WebDAV', 'اتصال مستقیم نشرینو به سرور.', only),
          SyncBackendKind.s3 => group('فضای سازگار با S3', 'اتصال مستقیم به مخزن.', only),
        },
        const SizedBox(height: Space.sm),
        TextButton(onPressed: () => setState(() => _only = null), child: const Text('سایر فضاهای ذخیره‌سازی')),
      ];
    }
    return [
      Text('فضای ذخیره‌سازی فعلی خود را انتخاب کنید؛ در همه دستگاه‌ها از همان استفاده کنید.', style: context.text.bodyMedium),
      group('اتصال مستقیم به گوگل درایو', 'با کلید اختصاصی گوگل کلاد در تمام دستگاه‌ها متصل شوید.',
          SyncBackendKind.googleDrive),
      if (Env.isDesktop)
        group('برنامه ابری این رایانه', 'نشرینو فایل را در پوشه می‌نویسد و برنامه ابری آن را همگام می‌کند.', SyncBackendKind.folder),
      if (Env.isIOS)
        group('آی‌کلاد یا فضای ابری', 'فایل یا پوشه را انتخاب کنید؛ آی‌کلاد یا برنامه ابری همگام‌سازی را انجام می‌دهد.',
            SyncBackendKind.folder),
      if (Env.isAndroid)
        group('فضای ابری یا پوشه همگام‌شده', 'فایل همگام‌سازی یا پوشه مشترک گوشی را انتخاب کنید.',
            SyncBackendKind.folder),
      group('WebDAV', 'اتصال مستقیم به سرور، با پشتیبانی از گوشی.', SyncBackendKind.webdav),
      group('فضای سازگار با S3', 'اتصال مستقیم به مخزن، با پشتیبانی از گوشی.', SyncBackendKind.s3),
    ];
  }

  List<Widget> _form(BuildContext context, SyncProvider p) {
    final nf = context.nf;
    Widget field(String key, String label, {String? hint, bool secret = false, bool optional = false}) => Padding(
          padding: const EdgeInsets.only(bottom: Space.sm),
          child: TextField(
            controller: _c(key),
            enabled: !_busy,
            obscureText: secret,
            autocorrect: false,
            decoration: InputDecoration(labelText: optional ? '$label (optional)' : label, helperText: hint),
          ),
        );
    return [
      Text(p.hintFor(ios: Env.isIOS, android: Env.isAndroid), style: context.text.bodySmall?.copyWith(color: nf.textMuted)),
      const SizedBox(height: Space.md),
      if (p.kind == SyncBackendKind.folder && Env.isMobile) ...[
        NfWell(
          padding: const EdgeInsets.all(Space.md),
          child: Text(
            _folder == null ? 'هنوز انتخاب نشده' : (_isFile ? 'فایل همگام‌سازی: $_folder' : 'پوشه: $_folder'),
            style: monoStyle(context, size: 12, color: _folder == null ? nf.textMuted : nf.text),
          ),
        ),
        const SizedBox(height: Space.sm),
        Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _chooseFolder(PickMode.folder),
            icon: const Icon(Icons.folder_open_rounded, size: 18),
            label: const Text('انتخاب پوشه…'),
          ),
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _chooseFolder(PickMode.file),
            icon: const Icon(Icons.insert_drive_file_outlined, size: 18),
            label: const Text('انتخاب فایل همگام‌سازی…'),
          ),
          OutlinedButton.icon(
            onPressed: _busy ? null : _confirmCreate,
            icon: const Icon(Icons.note_add_outlined, size: 18),
            label: const Text('ایجاد فایل همگام‌سازی…'),
          ),
        ]),
        const SizedBox(height: Space.xs),
        Text(
          'Grayed out when choosing a folder? That app does not let other apps pick its folders. Choose the sync file there '
          '(NEFORUM.neforumsync, which your computer makes), or create it there if this is your first device.',
          style: context.text.bodySmall?.copyWith(color: nf.textMuted),
        ),
      ],
      if (p.kind == SyncBackendKind.folder && !Env.isMobile)
        NfWell(
          padding: const EdgeInsets.fromLTRB(Space.md, Space.xs, Space.xs, Space.xs),
          child: Row(children: [
            Expanded(child: Text(_folder ?? 'پوشه انتخاب نشده', style: monoStyle(context, size: 12, color: _folder == null ? nf.textMuted : nf.text))),
            TextButton(onPressed: _busy ? null : _chooseFolder, child: const Text('انتخاب پوشه…')),
          ]),
        ),
      if (p.kind == SyncBackendKind.googleDrive) ...[
        field('clientId', 'شناسه کلاینت', hint: 'از بخش Clients پروژه گوگل کلاد، کلاینت نوع Desktop app را انتخاب کنید؛ در همه دستگاه‌ها یکسان باشد.'),
        field('clientSecret', 'رمز کلاینت', secret: true),
        Text(
          _oauth != null && _oauthClientId == _c('clientId').text.trim()
              ? 'این دستگاه به گوگل درایو متصل است.'
              : 'با فعال‌سازی همگام‌سازی، گوگل درخواست ورود و مجوز دسترسی به فایل‌های ایجادشده را نمایش می‌دهد.',
          style: context.text.bodySmall?.copyWith(color: nf.textMuted),
        ),
        if (_oauth != null && _oauthClientId == _c('clientId').text.trim())
          TextButton(
            onPressed: _busy
                ? null
                : () => setState(() {
                      _oauth = null;
                      _oauthClientId = null;
                    }),
            child: const Text('ورود مجدد یا استفاده از حساب گوگل دیگر'),
          ),
        TextButton.icon(
          onPressed: () => showGuideSheet(context, 'sync', asset: 'sync.md'),
          icon: const Icon(Icons.help_outline_rounded, size: 18),
          label: const Text('راهنمای ساخت شناسه کلاینت'),
        ),
      ],
      if (p.kind == SyncBackendKind.webdav) ...[
        field('url', 'آدرس پوشه WebDAV', hint: 'فایل NEFORUM.neforumsync در این پوشه قرار می‌گیرد و در صورت نبودن ایجاد می‌شود.'),
        field('username', 'Username'),
        field('password', 'رمز اختصاصی برنامه', secret: true, hint: 'در صورت پشتیبانی سرویس، از رمز اختصاصی برنامه استفاده کنید، نه رمز اصلی.'),
      ],
      if (p.kind == SyncBackendKind.s3) ...[
        field('endpoint', 'Endpoint'),
        field('region', 'منطقه', optional: true, hint: 'برای تشخیص خودکار از آدرس اتصال، خالی بگذارید.'),
        field('bucket', 'مخزن', hint: 'مخزن خصوصی؛ فایل نیازی به دسترسی عمومی ندارد.'),
        field('folder', 'پوشه داخل مخزن', optional: true),
        field('accessKeyId', 'شناسه کلید دسترسی'),
        field('secretAccessKey', 'رمز کلید دسترسی', secret: true),
      ],
      const SizedBox(height: Space.md),
      Text('عبارت عبور همگام‌سازی', style: context.text.titleSmall),
      const SizedBox(height: Space.xs),
      TextField(
        controller: _passphrase,
        enabled: !_busy,
        obscureText: _hidden,
        // Codes are written in shape as they are typed. No forced capitals
        // on phone keyboards: a custom passphrase ("my cat Biscuit") must
        // come out exactly as the user types it.
        inputFormatters: [_passphraseFormat],
        keyboardType: passphraseKeyboardType,
        autocorrect: false,
        enableSuggestions: false,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          labelText: 'Passphrase',
          helperText: 'در همه دستگاه‌ها یکسان باشد. در دستگاه اول آن را انتخاب یا تولید کنید و در دستگاه‌های بعدی همان را وارد کنید.',
          helperMaxLines: 3,
          suffixIcon: Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(
              tooltip: 'Generate',
              icon: const Icon(Icons.casino_outlined, size: 18),
              onPressed: _busy
                  ? null
                  : () => setState(() {
                        _passphrase.text = generatePassphrase();
                        _hidden = false;
                      }),
            ),
            IconButton(
              tooltip: 'Copy',
              icon: const Icon(Icons.copy_rounded, size: 18),
              onPressed: () => Clipboard.setData(ClipboardData(text: _passphrase.text)),
            ),
            IconButton(
              tooltip: _hidden ? 'Show' : 'Hide',
              icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 18),
              onPressed: () => setState(() => _hidden = !_hidden),
            ),
          ]),
        ),
      ),
      if (showsPassphraseCodeNote(_passphrase.text))
        Padding(
          padding: const EdgeInsets.only(top: Space.xs),
          child: Text(kPassphraseCodeNote, style: context.text.bodySmall?.copyWith(color: nf.textMuted)),
        ),
      CheckboxListTile(
        dense: true,
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        value: _saved,
        onChanged: _busy ? null : (v) => setState(() => _saved = v ?? false),
        title: const Text('عبارت عبور را یادداشت کرده‌ام'),
        subtitle: Text('بدون عبارت عبور، فایل قابل رمزگشایی نیست و راه بازیابی وجود ندارد.',
            style: context.text.bodySmall?.copyWith(color: nf.textMuted)),
      ),
    ];
  }
}
