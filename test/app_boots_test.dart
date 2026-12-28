import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:quishcheck/main.dart';
import 'package:quishcheck/platform/share_channel.dart';

import 'support/fake_share_channel.dart';

void main() {
  testWidgets('app boots and shows title', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [shareChannelProvider.overrideWithValue(FakeShareChannel())],
        child: const QuishCheckApp(),
      ),
    );
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.title, 'quishcheck');
    expect(find.text('quishcheck'), findsOneWidget);
  });
}
