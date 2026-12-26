import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quish_engine/quish_engine.dart';
import 'package:quishcheck/features/check/check_controller.dart';

void main() {
  test('check controller returns engine report', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final report = container
        .read(checkControllerProvider.notifier)
        .check('https://example.com');

    expect(report, isA<CheckReport>());
    expect(report.kind, PayloadKind.url);
    expect(report.displayTarget, 'example.com');
    expect(container.read(checkControllerProvider), same(report));
  });
}
