import 'dart:io';

import 'package:quish_engine/quish_engine.dart';
import 'package:test/test.dart';

void main() {
  test('bench: p95 under budget', () {
    const engine = QuishEngine();
    final longSub = List.filled(10, 'sublabel').join('.');
    final prefix =
        'https://sbi@xn--bcher-kva.$longSub.kyc-check.icu:8443/hdfc/verify/kyc/update.apk?';
    final padding = 'q=${'a' * (4096 - prefix.length - 2)}';
    final input = '$prefix$padding';
    expect(input.length, lessThanOrEqualTo(4096));

    // Warm up JIT and lazy static caches before sampling.
    for (var i = 0; i < 10; i++) {
      engine.analyze(input);
    }

    final samplesUs = <int>[];
    final sw = Stopwatch();
    for (var i = 0; i < 200; i++) {
      sw
        ..reset()
        ..start();
      engine.analyze(input);
      sw.stop();
      samplesUs.add(sw.elapsedMicroseconds);
    }

    samplesUs.sort();
    final p95Index = (samplesUs.length * 0.95).ceil() - 1;
    final p95Ms = samplesUs[p95Index] / 1000.0;
    stdout.writeln('bench 4KB 200 runs p95: ${p95Ms.toStringAsFixed(3)} ms');
    expect(p95Ms, lessThan(50.0));
  });
}
