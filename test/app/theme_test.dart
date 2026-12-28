import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quishcheck/main.dart';
import 'package:quishcheck/platform/share_channel.dart';

import '../support/fake_share_channel.dart';

void main() {
  testWidgets('dark theme applies', (WidgetTester tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [shareChannelProvider.overrideWithValue(FakeShareChannel())],
        child: const QuishCheckApp(),
      ),
    );
    await tester.pumpAndSettle();

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    final theme = Theme.of(tester.element(find.byWidget(scaffold)));
    expect(theme.brightness, Brightness.dark);
  });
}
