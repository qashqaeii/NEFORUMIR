import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/theme/app_theme.dart';
import '../lib/theme/tokens.dart';
import '../lib/widgets/char_ring.dart';

void main() {
  testWidgets('character budget uses Persian digits and labels', (tester) async {
    Future<void> show(CharRing ring) async {
      await tester.pumpWidget(MaterialApp(
        theme: buildTheme(Brightness.light, AccentChoice.values.first),
        home: Directionality(textDirection: TextDirection.rtl, child: Center(child: ring)),
      ));
      await tester.pumpAndSettle();
    }

    await show(const CharRing(used: 12, max: null));
    expect(find.text('۱۲'), findsOneWidget);
    await show(const CharRing(used: 80, max: 100));
    expect(find.text('۲۰'), findsOneWidget);
    expect(find.byTooltip('۸۰ از ۱۰۰ کاراکتر'), findsOneWidget);
    await show(const CharRing(used: 105, max: 100));
    expect(find.text('-۵'), findsOneWidget);
    await show(const CharRing(used: 205, max: 100, parts: 3));
    expect(find.text('۳ بخش'), findsOneWidget);
    expect(find.byTooltip('۲۰۵ کاراکتر؛ رشته‌پست ۳ بخشی'), findsOneWidget);
  });
}
