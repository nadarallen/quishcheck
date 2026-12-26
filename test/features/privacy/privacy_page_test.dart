import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quishcheck/features/privacy/privacy_page.dart';

void main() {
  testWidgets('privacy page mentions no network by default', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: PrivacyPage()));
    await tester.pumpAndSettle();

    expect(find.text('Privacy'), findsOneWidget);
    expect(find.textContaining('No network by default'), findsOneWidget);
    expect(
      find.textContaining('sends nothing over the network'),
      findsOneWidget,
    );
  });
}
