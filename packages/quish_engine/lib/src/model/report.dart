import 'dart:collection';

enum PayloadKind { url, upi, paymentDeepLink, sms, tel, email, wifi, text }

enum Severity {
  info(0),
  low(10),
  medium(25),
  high(45),
  critical(70);

  const Severity(this.defaultWeight);

  final int defaultWeight;
}

enum Verdict { noFlags, caution, dangerous }

final class UserLists {
  const UserLists({this.allow = const {}, this.deny = const {}});

  final Set<String> allow;
  final Set<String> deny;

  static const empty = UserLists();

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserLists &&
          _setEquals(allow, other.allow) &&
          _setEquals(deny, other.deny);

  @override
  int get hashCode => Object.hash(
    Object.hashAllUnordered(allow),
    Object.hashAllUnordered(deny),
  );
}

final class Finding {
  const Finding({
    required this.ruleId,
    required this.severity,
    required this.weight,
    required this.title,
    required this.explanation,
    this.evidence,
    required this.suppressible,
  });

  factory Finding.fromJson(Map<String, Object?> json) {
    final ruleId = _requireString(json, 'ruleId');
    final severity = _parseEnum(
      Severity.values,
      _requireString(json, 'severity'),
      'severity',
    );
    final weight = _requireInt(json, 'weight');
    final title = _requireString(json, 'title');
    final explanation = _requireString(json, 'explanation');
    final evidence = _optionalString(json, 'evidence');
    final suppressible = _requireBool(json, 'suppressible');
    return Finding(
      ruleId: ruleId,
      severity: severity,
      weight: weight,
      title: title,
      explanation: explanation,
      evidence: evidence,
      suppressible: suppressible,
    );
  }

  final String ruleId;
  final Severity severity;
  final int weight;
  final String title;
  final String explanation;
  final String? evidence;
  final bool suppressible;

  Map<String, Object?> toJson() => <String, Object?>{
    'ruleId': ruleId,
    'severity': severity.name,
    'weight': weight,
    'title': title,
    'explanation': explanation,
    'evidence': evidence,
    'suppressible': suppressible,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Finding &&
          ruleId == other.ruleId &&
          severity == other.severity &&
          weight == other.weight &&
          title == other.title &&
          explanation == other.explanation &&
          evidence == other.evidence &&
          suppressible == other.suppressible;

  @override
  int get hashCode => Object.hash(
    ruleId,
    severity,
    weight,
    title,
    explanation,
    evidence,
    suppressible,
  );
}

final class UpiPayment {
  const UpiPayment({
    this.payeeVpa,
    this.payeeName,
    this.amount,
    this.currency,
    this.note,
    this.merchantCode,
    this.txnRef,
    this.mode,
    this.handle,
    this.duplicateKeys = const [],
  });

  factory UpiPayment.fromJson(Map<String, Object?> json) {
    final rawDuplicates = json['duplicateKeys'];
    if (rawDuplicates is! List<Object?>) {
      throw const FormatException('Invalid duplicateKeys');
    }
    final duplicateKeys = <String>[];
    for (final item in rawDuplicates) {
      if (item is! String) {
        throw const FormatException('Invalid duplicateKeys element');
      }
      duplicateKeys.add(item);
    }
    return UpiPayment(
      payeeVpa: _optionalString(json, 'payeeVpa'),
      payeeName: _optionalString(json, 'payeeName'),
      amount: _optionalString(json, 'amount'),
      currency: _optionalString(json, 'currency'),
      note: _optionalString(json, 'note'),
      merchantCode: _optionalString(json, 'merchantCode'),
      txnRef: _optionalString(json, 'txnRef'),
      mode: _optionalString(json, 'mode'),
      handle: _optionalString(json, 'handle'),
      duplicateKeys: UnmodifiableListView(duplicateKeys),
    );
  }

  final String? payeeVpa;
  final String? payeeName;
  final String? amount;
  final String? currency;
  final String? note;
  final String? merchantCode;
  final String? txnRef;
  final String? mode;
  final String? handle;
  final List<String> duplicateKeys;

  Map<String, Object?> toJson() => <String, Object?>{
    'payeeVpa': payeeVpa,
    'payeeName': payeeName,
    'amount': amount,
    'currency': currency,
    'note': note,
    'merchantCode': merchantCode,
    'txnRef': txnRef,
    'mode': mode,
    'handle': handle,
    'duplicateKeys': duplicateKeys,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UpiPayment &&
          payeeVpa == other.payeeVpa &&
          payeeName == other.payeeName &&
          amount == other.amount &&
          currency == other.currency &&
          note == other.note &&
          merchantCode == other.merchantCode &&
          txnRef == other.txnRef &&
          mode == other.mode &&
          handle == other.handle &&
          _listEquals(duplicateKeys, other.duplicateKeys);

  @override
  int get hashCode => Object.hash(
    payeeVpa,
    payeeName,
    amount,
    currency,
    note,
    merchantCode,
    txnRef,
    mode,
    handle,
    Object.hashAll(duplicateKeys),
  );
}

final class CheckReport {
  const CheckReport({
    this.schema = 1,
    required this.input,
    required this.kind,
    this.displayTarget,
    this.registrableDomain,
    this.upi,
    required this.findings,
    required this.score,
    required this.verdict,
    required this.engineVersion,
    required this.rulesetVersion,
  });

  factory CheckReport.fromJson(Map<String, Object?> json) {
    final schema = json['schema'];
    if (schema != 1) {
      throw FormatException('Unsupported CheckReport schema: $schema');
    }
    final rawUpi = json['upi'];
    final UpiPayment? upi;
    if (rawUpi == null) {
      upi = null;
    } else if (rawUpi is Map<String, Object?>) {
      upi = UpiPayment.fromJson(rawUpi);
    } else {
      throw const FormatException('Invalid upi object');
    }

    final rawFindings = json['findings'];
    if (rawFindings is! List<Object?>) {
      throw const FormatException('Invalid findings list');
    }
    final findings = <Finding>[];
    for (final item in rawFindings) {
      if (item is! Map<String, Object?>) {
        throw const FormatException('Invalid finding item');
      }
      findings.add(Finding.fromJson(item));
    }

    return CheckReport(
      schema: 1,
      input: _requireString(json, 'input'),
      kind: _parseEnum(
        PayloadKind.values,
        _requireString(json, 'kind'),
        'kind',
      ),
      displayTarget: _optionalString(json, 'displayTarget'),
      registrableDomain: _optionalString(json, 'registrableDomain'),
      upi: upi,
      findings: UnmodifiableListView(findings),
      score: _requireInt(json, 'score'),
      verdict: _parseEnum(
        Verdict.values,
        _requireString(json, 'verdict'),
        'verdict',
      ),
      engineVersion: _requireString(json, 'engineVersion'),
      rulesetVersion: _requireString(json, 'rulesetVersion'),
    );
  }

  final int schema;
  final String input;
  final PayloadKind kind;
  final String? displayTarget;
  final String? registrableDomain;
  final UpiPayment? upi;
  final List<Finding> findings;
  final int score;
  final Verdict verdict;
  final String engineVersion;
  final String rulesetVersion;

  Map<String, Object?> toJson() => <String, Object?>{
    'schema': schema,
    'input': input,
    'kind': kind.name,
    'displayTarget': displayTarget,
    'registrableDomain': registrableDomain,
    'upi': upi?.toJson(),
    'findings': findings.map((f) => f.toJson()).toList(),
    'score': score,
    'verdict': verdict.name,
    'engineVersion': engineVersion,
    'rulesetVersion': rulesetVersion,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CheckReport &&
          schema == other.schema &&
          input == other.input &&
          kind == other.kind &&
          displayTarget == other.displayTarget &&
          registrableDomain == other.registrableDomain &&
          upi == other.upi &&
          _listEquals(findings, other.findings) &&
          score == other.score &&
          verdict == other.verdict &&
          engineVersion == other.engineVersion &&
          rulesetVersion == other.rulesetVersion;

  @override
  int get hashCode => Object.hash(
    schema,
    input,
    kind,
    displayTarget,
    registrableDomain,
    upi,
    Object.hashAll(findings),
    score,
    verdict,
    engineVersion,
    rulesetVersion,
  );
}

String _requireString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! String) {
    throw FormatException('Missing or invalid string for $key');
  }
  return value;
}

String? _optionalString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is! String) {
    throw FormatException('Invalid string for $key');
  }
  return value;
}

int _requireInt(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! int) {
    throw FormatException('Missing or invalid int for $key');
  }
  return value;
}

bool _requireBool(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! bool) {
    throw FormatException('Missing or invalid bool for $key');
  }
  return value;
}

T _parseEnum<T extends Enum>(List<T> values, String name, String field) {
  for (final value in values) {
    if (value.name == name) return value;
  }
  throw FormatException('Invalid $field: $name');
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

bool _setEquals<T>(Set<T> a, Set<T> b) =>
    a.length == b.length && a.containsAll(b);
