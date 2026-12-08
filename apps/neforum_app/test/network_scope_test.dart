import 'package:flutter_test/flutter_test.dart';
import '../lib/state/network_scope.dart';

void main() {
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
