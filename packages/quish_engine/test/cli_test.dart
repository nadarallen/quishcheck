import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

void main() {
  final packageRoot = Directory('bin').existsSync()
      ? '.'
      : 'packages/quish_engine';

  Future<ProcessResult> runCli(List<String> args) => Process.run(
    Platform.resolvedExecutable,
    ['run', 'bin/check.dart', ...args],
    workingDirectory: packageRoot,
  );

  test('exit code 2 for dangerous', () async {
    final result = await runCli(['https://sbi.co.in@evil.example/']);
    expect(result.exitCode, 2, reason: '${result.stderr}');
    final out = result.stdout as String;
    expect(out, contains('verdict=dangerous'));
    expect(out, contains('score='));
    expect(out, contains('URL-USERINFO'));
  });

  test('exit code 1 for caution and 0 for noFlags', () async {
    final caution = await runCli(['https://bit.ly/example-path']);
    expect(caution.exitCode, 1, reason: '${caution.stderr}');
    expect(caution.stdout as String, contains('verdict=caution'));

    final clean = await runCli(['https://example.com/']);
    expect(clean.exitCode, 0, reason: '${clean.stderr}');
    expect(clean.stdout as String, contains('verdict=noFlags'));
  });

  test('--json is valid json with schema 1', () async {
    final result = await runCli(['--json', 'https://example.com/']);
    expect(result.exitCode, 0, reason: '${result.stderr}');
    final decoded = jsonDecode(result.stdout as String) as Map<String, Object?>;
    expect(decoded['schema'], 1);
    expect(decoded['kind'], 'url');
    expect(decoded['verdict'], 'noFlags');
    expect(decoded['displayTarget'], 'example.com');
  });

  test('no args exits 64', () async {
    final result = await runCli([]);
    expect(result.exitCode, 64);
    expect(result.stderr as String, contains('Usage:'));
  });
}
