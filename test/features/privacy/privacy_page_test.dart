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

  testWidgets('privacy page explains link expansion disclosure', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: PrivacyPage()));
    await tester.pumpAndSettle();

    final titleFinder = find.text('Link expansion');
    await tester.scrollUntilVisible(titleFinder, 100);
    expect(titleFinder, findsOneWidget);

    final offByDefaultFinder = find.textContaining('off by default');
    await tester.scrollUntilVisible(offByDefaultFinder, 100);
    expect(offByDefaultFinder, findsOneWidget);

    final ipAddressFinder = find.textContaining('IP address');
    await tester.scrollUntilVisible(ipAddressFinder, 100);
    expect(ipAddressFinder, findsOneWidget);
  });
}
