import 'package:flutter_test/flutter_test.dart';
import '../lib/state/network_scope.dart';

void main() {
  test('runtime registry contains exactly the approved adapters', () {
    final registry = nashrinoRegistry();
    expect(registry.all.map((a) => a.id), unorderedEquals(nashrinoPlatformIds));
    expect(registry.byId('mastodon'), isNull);
    expect(registry.byId('reddit'), isNull);
  });
  test('approved new connection scope is exact', () {
    expect(nashrinoPlatformIds, unorderedEquals([
      'x', 'threads', 'facebook', 'linkedin', 'instagram', 'tiktok',
      'youtube_posts', 'pinterest', 'youtube', 'telegram', 'whatsapp', 'wordpress',
    ]));
    expect(isNashrinoPlatform('telegram'), isTrue);
    expect(isNashrinoPlatform('reddit'), isFalse);
    expect(isNashrinoPlatform('snapchat'), isFalse);
    expect(isNashrinoPlatform('rubika'), isFalse);
  });
}
