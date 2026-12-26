import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:quishcheck/main.dart';

void main() {
  testWidgets('app boots and shows title', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: QuishCheckApp()));
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.title, 'quishcheck');
    expect(find.text('quishcheck'), findsOneWidget);
  });
}
