import 'dart:convert';
import 'dart:io';

import 'package:quish_engine/quish_engine.dart';

void main(List<String> args) {
  var jsonOutput = false;
  String? input;

  for (final arg in args) {
    if (arg == '--json') {
      jsonOutput = true;
    } else if (arg.startsWith('--') || input != null) {
      _usageError();
      return;
    } else {
      input = arg;
    }
  }

  if (input == null) {
    _usageError();
    return;
  }

  const engine = QuishEngine();
  final report = engine.analyze(input);

  if (jsonOutput) {
    stdout.writeln(jsonEncode(report.toJson()));
  } else {
    stdout.writeln(
      'verdict=${report.verdict.name} score=${report.score} kind=${report.kind.name}',
    );
    if (report.displayTarget != null) {
      stdout.writeln('target=${report.displayTarget}');
    }
    for (final f in report.findings) {
      final ev = f.evidence == null ? '' : ' (${f.evidence})';
      stdout.writeln('- [${f.severity.name}] ${f.ruleId}: ${f.title}$ev');
    }
  }

  exitCode = switch (report.verdict) {
    Verdict.noFlags => 0,
    Verdict.caution => 1,
    Verdict.dangerous => 2,
  };
}

void _usageError() {
  stderr.writeln('Usage: dart run quish_engine:check [--json] <text>');
  exitCode = 64;
}
