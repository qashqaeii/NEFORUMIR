/// Product allowlist for new connections; legacy adapters remain available for saved data.
const nashrinoPlatformIds = <String>{
  'x', 'threads', 'facebook', 'linkedin', 'instagram', 'tiktok',
  'youtube_posts', 'pinterest', 'youtube', 'telegram', 'whatsapp', 'wordpress',
};

bool isNashrinoPlatform(String id) => nashrinoPlatformIds.contains(id);
