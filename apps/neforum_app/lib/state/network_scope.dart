import 'package:neforum_core/neforum_core.dart';

/// Product allowlist for the runtime; other adapters remain in source only.
const nashrinoPlatformIds = <String>{
  'x', 'threads', 'facebook', 'linkedin', 'instagram', 'tiktok',
  'youtube_posts', 'pinterest', 'youtube', 'telegram', 'whatsapp', 'wordpress',
};

bool isNashrinoPlatform(String id) => nashrinoPlatformIds.contains(id);

/// The same restricted registry is used by foreground, demo and background services.
AdapterRegistry nashrinoRegistry() => AdapterRegistry(builtinAdapters().where((a) => isNashrinoPlatform(a.id)));
