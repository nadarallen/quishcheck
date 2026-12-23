import '../model/report.dart';
import '../upi/upi_parser.dart';
import '../url/parsed_url.dart';

final class RuleContext {
  const RuleContext({
    required this.input,
    required this.kind,
    this.url,
    this.upi,
  });

  final String input;
  final PayloadKind kind;
  final ParsedUrl? url;
  final UpiParseResult? upi;
}

abstract interface class Rule {
  String get id;
  Iterable<Finding> evaluate(RuleContext context);
}
