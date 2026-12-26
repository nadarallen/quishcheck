import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quishcheck/main.dart';

void main() {
  testWidgets('paste flow navigates to verdict', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: QuishCheckApp()));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), 'https://example.com');
    await tester.tap(find.text('Check text or link'));
    await tester.pumpAndSettle();

    expect(find.text('Verdict'), findsOneWidget);
    expect(find.text('example.com'), findsOneWidget);
  });

  testWidgets('empty paste shows validation message', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: QuishCheckApp()));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), '   ');
    await tester.tap(find.text('Check text or link'));
    await tester.pump();

    expect(find.text('Enter a link, UPI ID, or text to check'), findsOneWidget);
    expect(find.text('Verdict'), findsNothing);
  });
}
