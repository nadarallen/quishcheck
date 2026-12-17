import 'dart:io';

/// Aggregated LCOV line coverage totals.
final class CoverageResult {
  const CoverageResult({
    required this.found,
    required this.hit,
    required this.percent,
  });

  final int found;
  final int hit;
  final double percent;
}

/// Sums LF/LH across LCOV records whose SF path does not contain any entry in [excludes].
CoverageResult computeCoverage(String lcov, List<String> excludes) {
  var found = 0;
  var hit = 0;
  var excluded = false;

  for (final rawLine in lcov.split('\n')) {
    final line = rawLine.trim();
    if (line.startsWith('SF:')) {
      final path = line.substring(3);
      excluded = excludes.any(path.contains);
    } else if (line == 'end_of_record') {
      excluded = false;
    } else if (!excluded && line.startsWith('LF:')) {
      found += int.parse(line.substring(3));
    } else if (!excluded && line.startsWith('LH:')) {
      hit += int.parse(line.substring(3));
    }
  }

  final percent = found == 0 ? 0.0 : (hit * 100.0) / found;
  return CoverageResult(found: found, hit: hit, percent: percent);
}

void main(List<String> args) {
  String? lcovPath;
  String? minStr;
  final excludes = <String>[];

  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (arg == '--exclude') {
      if (i + 1 >= args.length) {
        stderr.writeln('Missing value for --exclude');
        exit(2);
      }
      excludes.add(args[++i]);
    } else if (arg.startsWith('--exclude=')) {
      excludes.add(arg.substring('--exclude='.length));
    } else if (arg.startsWith('-')) {
      stderr.writeln('Unknown option: $arg');
      exit(2);
    } else if (lcovPath == null) {
      lcovPath = arg;
    } else if (minStr == null) {
      minStr = arg;
    } else {
      stderr.writeln('Unexpected argument: $arg');
      exit(2);
    }
  }

  if (lcovPath == null || minStr == null) {
    stderr.writeln(
      'Usage: coverage_gate.dart <lcov> <minPercent> [--exclude <substr>]...',
    );
    exit(2);
  }

  final minPercent = double.tryParse(minStr);
  if (minPercent == null ||
      minPercent.isNaN ||
      minPercent < 0 ||
      minPercent > 100) {
    stderr.writeln('Invalid minPercent: $minStr');
    exit(2);
  }

  final file = File(lcovPath);
  if (!file.existsSync()) {
    stderr.writeln('File not found: $lcovPath');
    exit(2);
  }

  final result = computeCoverage(file.readAsStringSync(), excludes);
  final minLabel = minPercent == minPercent.roundToDouble()
      ? minPercent.toInt().toString()
      : minPercent.toString();
  stdout.writeln(
    'coverage: ${result.percent.toStringAsFixed(2)}% (min $minLabel)',
  );

  if (result.percent < minPercent) {
    exit(1);
  }
}
