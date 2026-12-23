import '../model/report.dart';
import '../url/parsed_url.dart';

final class RuleContext {
  const RuleContext({required this.input, required this.kind, this.url});

  final String input;
  final PayloadKind kind;
  final ParsedUrl? url;
}

abstract interface class Rule {
  String get id;
  Iterable<Finding> evaluate(RuleContext context);
}
