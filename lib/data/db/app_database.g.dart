// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $ChecksTable extends Checks with TableInfo<$ChecksTable, Check> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ChecksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _createdAtMsMeta = const VerificationMeta(
    'createdAtMs',
  );
  @override
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
    'created_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rawInputMeta = const VerificationMeta(
    'rawInput',
  );
  @override
  late final GeneratedColumn<String> rawInput = GeneratedColumn<String>(
    'raw_input',
    aliasedName,
    false,
    check: () => ComparableExpr(rawInput.length).isSmallerOrEqualValue(4096),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadKindMeta = const VerificationMeta(
    'payloadKind',
  );
  @override
  late final GeneratedColumn<String> payloadKind = GeneratedColumn<String>(
    'payload_kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _displayTargetMeta = const VerificationMeta(
    'displayTarget',
  );
  @override
  late final GeneratedColumn<String> displayTarget = GeneratedColumn<String>(
    'display_target',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _scoreMeta = const VerificationMeta('score');
  @override
  late final GeneratedColumn<int> score = GeneratedColumn<int>(
    'score',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _verdictMeta = const VerificationMeta(
    'verdict',
  );
  @override
  late final GeneratedColumn<String> verdict = GeneratedColumn<String>(
    'verdict',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _findingsJsonMeta = const VerificationMeta(
    'findingsJson',
  );
  @override
  late final GeneratedColumn<String> findingsJson = GeneratedColumn<String>(
    'findings_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _engineVersionMeta = const VerificationMeta(
    'engineVersion',
  );
  @override
  late final GeneratedColumn<String> engineVersion = GeneratedColumn<String>(
    'engine_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rulesetVersionMeta = const VerificationMeta(
    'rulesetVersion',
  );
  @override
  late final GeneratedColumn<String> rulesetVersion = GeneratedColumn<String>(
    'ruleset_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _expansionJsonMeta = const VerificationMeta(
    'expansionJson',
  );
  @override
  late final GeneratedColumn<String> expansionJson = GeneratedColumn<String>(
    'expansion_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    createdAtMs,
    source,
    rawInput,
    payloadKind,
    displayTarget,
    score,
    verdict,
    findingsJson,
    engineVersion,
    rulesetVersion,
    expansionJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'checks';
  @override
  VerificationContext validateIntegrity(
    Insertable<Check> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
        _createdAtMsMeta,
        createdAtMs.isAcceptableOrUnknown(
          data['created_at_ms']!,
          _createdAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('raw_input')) {
      context.handle(
        _rawInputMeta,
        rawInput.isAcceptableOrUnknown(data['raw_input']!, _rawInputMeta),
      );
    } else if (isInserting) {
      context.missing(_rawInputMeta);
    }
    if (data.containsKey('payload_kind')) {
      context.handle(
        _payloadKindMeta,
        payloadKind.isAcceptableOrUnknown(
          data['payload_kind']!,
          _payloadKindMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadKindMeta);
    }
    if (data.containsKey('display_target')) {
      context.handle(
        _displayTargetMeta,
        displayTarget.isAcceptableOrUnknown(
          data['display_target']!,
          _displayTargetMeta,
        ),
      );
    }
    if (data.containsKey('score')) {
      context.handle(
        _scoreMeta,
        score.isAcceptableOrUnknown(data['score']!, _scoreMeta),
      );
    } else if (isInserting) {
      context.missing(_scoreMeta);
    }
    if (data.containsKey('verdict')) {
      context.handle(
        _verdictMeta,
        verdict.isAcceptableOrUnknown(data['verdict']!, _verdictMeta),
      );
    } else if (isInserting) {
      context.missing(_verdictMeta);
    }
    if (data.containsKey('findings_json')) {
      context.handle(
        _findingsJsonMeta,
        findingsJson.isAcceptableOrUnknown(
          data['findings_json']!,
          _findingsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_findingsJsonMeta);
    }
    if (data.containsKey('engine_version')) {
      context.handle(
        _engineVersionMeta,
        engineVersion.isAcceptableOrUnknown(
          data['engine_version']!,
          _engineVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_engineVersionMeta);
    }
    if (data.containsKey('ruleset_version')) {
      context.handle(
        _rulesetVersionMeta,
        rulesetVersion.isAcceptableOrUnknown(
          data['ruleset_version']!,
          _rulesetVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_rulesetVersionMeta);
    }
    if (data.containsKey('expansion_json')) {
      context.handle(
        _expansionJsonMeta,
        expansionJson.isAcceptableOrUnknown(
          data['expansion_json']!,
          _expansionJsonMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Check map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Check(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      createdAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_ms'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      rawInput: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}raw_input'],
      )!,
      payloadKind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_kind'],
      )!,
      displayTarget: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_target'],
      ),
      score: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}score'],
      )!,
      verdict: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}verdict'],
      )!,
      findingsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}findings_json'],
      )!,
      engineVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}engine_version'],
      )!,
      rulesetVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ruleset_version'],
      )!,
      expansionJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}expansion_json'],
      ),
    );
  }

  @override
  $ChecksTable createAlias(String alias) {
    return $ChecksTable(attachedDatabase, alias);
  }
}

class Check extends DataClass implements Insertable<Check> {
  final int id;
  final int createdAtMs;
  final String source;
  final String rawInput;
  final String payloadKind;
  final String? displayTarget;
  final int score;
  final String verdict;
  final String findingsJson;
  final String engineVersion;
  final String rulesetVersion;
  final String? expansionJson;
  const Check({
    required this.id,
    required this.createdAtMs,
    required this.source,
    required this.rawInput,
    required this.payloadKind,
    this.displayTarget,
    required this.score,
    required this.verdict,
    required this.findingsJson,
    required this.engineVersion,
    required this.rulesetVersion,
    this.expansionJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['created_at_ms'] = Variable<int>(createdAtMs);
    map['source'] = Variable<String>(source);
    map['raw_input'] = Variable<String>(rawInput);
    map['payload_kind'] = Variable<String>(payloadKind);
    if (!nullToAbsent || displayTarget != null) {
      map['display_target'] = Variable<String>(displayTarget);
    }
    map['score'] = Variable<int>(score);
    map['verdict'] = Variable<String>(verdict);
    map['findings_json'] = Variable<String>(findingsJson);
    map['engine_version'] = Variable<String>(engineVersion);
    map['ruleset_version'] = Variable<String>(rulesetVersion);
    if (!nullToAbsent || expansionJson != null) {
      map['expansion_json'] = Variable<String>(expansionJson);
    }
    return map;
  }

  ChecksCompanion toCompanion(bool nullToAbsent) {
    return ChecksCompanion(
      id: Value(id),
      createdAtMs: Value(createdAtMs),
      source: Value(source),
      rawInput: Value(rawInput),
      payloadKind: Value(payloadKind),
      displayTarget: displayTarget == null && nullToAbsent
          ? const Value.absent()
          : Value(displayTarget),
      score: Value(score),
      verdict: Value(verdict),
      findingsJson: Value(findingsJson),
      engineVersion: Value(engineVersion),
      rulesetVersion: Value(rulesetVersion),
      expansionJson: expansionJson == null && nullToAbsent
          ? const Value.absent()
          : Value(expansionJson),
    );
  }

  factory Check.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Check(
      id: serializer.fromJson<int>(json['id']),
      createdAtMs: serializer.fromJson<int>(json['createdAtMs']),
      source: serializer.fromJson<String>(json['source']),
      rawInput: serializer.fromJson<String>(json['rawInput']),
      payloadKind: serializer.fromJson<String>(json['payloadKind']),
      displayTarget: serializer.fromJson<String?>(json['displayTarget']),
      score: serializer.fromJson<int>(json['score']),
      verdict: serializer.fromJson<String>(json['verdict']),
      findingsJson: serializer.fromJson<String>(json['findingsJson']),
      engineVersion: serializer.fromJson<String>(json['engineVersion']),
      rulesetVersion: serializer.fromJson<String>(json['rulesetVersion']),
      expansionJson: serializer.fromJson<String?>(json['expansionJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'createdAtMs': serializer.toJson<int>(createdAtMs),
      'source': serializer.toJson<String>(source),
      'rawInput': serializer.toJson<String>(rawInput),
      'payloadKind': serializer.toJson<String>(payloadKind),
      'displayTarget': serializer.toJson<String?>(displayTarget),
      'score': serializer.toJson<int>(score),
      'verdict': serializer.toJson<String>(verdict),
      'findingsJson': serializer.toJson<String>(findingsJson),
      'engineVersion': serializer.toJson<String>(engineVersion),
      'rulesetVersion': serializer.toJson<String>(rulesetVersion),
      'expansionJson': serializer.toJson<String?>(expansionJson),
    };
  }

  Check copyWith({
    int? id,
    int? createdAtMs,
    String? source,
    String? rawInput,
    String? payloadKind,
    Value<String?> displayTarget = const Value.absent(),
    int? score,
    String? verdict,
    String? findingsJson,
    String? engineVersion,
    String? rulesetVersion,
    Value<String?> expansionJson = const Value.absent(),
  }) => Check(
    id: id ?? this.id,
    createdAtMs: createdAtMs ?? this.createdAtMs,
    source: source ?? this.source,
    rawInput: rawInput ?? this.rawInput,
    payloadKind: payloadKind ?? this.payloadKind,
    displayTarget: displayTarget.present
        ? displayTarget.value
        : this.displayTarget,
    score: score ?? this.score,
    verdict: verdict ?? this.verdict,
    findingsJson: findingsJson ?? this.findingsJson,
    engineVersion: engineVersion ?? this.engineVersion,
    rulesetVersion: rulesetVersion ?? this.rulesetVersion,
    expansionJson: expansionJson.present
        ? expansionJson.value
        : this.expansionJson,
  );
  Check copyWithCompanion(ChecksCompanion data) {
    return Check(
      id: data.id.present ? data.id.value : this.id,
      createdAtMs: data.createdAtMs.present
          ? data.createdAtMs.value
          : this.createdAtMs,
      source: data.source.present ? data.source.value : this.source,
      rawInput: data.rawInput.present ? data.rawInput.value : this.rawInput,
      payloadKind: data.payloadKind.present
          ? data.payloadKind.value
          : this.payloadKind,
      displayTarget: data.displayTarget.present
          ? data.displayTarget.value
          : this.displayTarget,
      score: data.score.present ? data.score.value : this.score,
      verdict: data.verdict.present ? data.verdict.value : this.verdict,
      findingsJson: data.findingsJson.present
          ? data.findingsJson.value
          : this.findingsJson,
      engineVersion: data.engineVersion.present
          ? data.engineVersion.value
          : this.engineVersion,
      rulesetVersion: data.rulesetVersion.present
          ? data.rulesetVersion.value
          : this.rulesetVersion,
      expansionJson: data.expansionJson.present
          ? data.expansionJson.value
          : this.expansionJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Check(')
          ..write('id: $id, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('source: $source, ')
          ..write('rawInput: $rawInput, ')
          ..write('payloadKind: $payloadKind, ')
          ..write('displayTarget: $displayTarget, ')
          ..write('score: $score, ')
          ..write('verdict: $verdict, ')
          ..write('findingsJson: $findingsJson, ')
          ..write('engineVersion: $engineVersion, ')
          ..write('rulesetVersion: $rulesetVersion, ')
          ..write('expansionJson: $expansionJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    createdAtMs,
    source,
    rawInput,
    payloadKind,
    displayTarget,
    score,
    verdict,
    findingsJson,
    engineVersion,
    rulesetVersion,
    expansionJson,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Check &&
          other.id == this.id &&
          other.createdAtMs == this.createdAtMs &&
          other.source == this.source &&
          other.rawInput == this.rawInput &&
          other.payloadKind == this.payloadKind &&
          other.displayTarget == this.displayTarget &&
          other.score == this.score &&
          other.verdict == this.verdict &&
          other.findingsJson == this.findingsJson &&
          other.engineVersion == this.engineVersion &&
          other.rulesetVersion == this.rulesetVersion &&
          other.expansionJson == this.expansionJson);
}

class ChecksCompanion extends UpdateCompanion<Check> {
  final Value<int> id;
  final Value<int> createdAtMs;
  final Value<String> source;
  final Value<String> rawInput;
  final Value<String> payloadKind;
  final Value<String?> displayTarget;
  final Value<int> score;
  final Value<String> verdict;
  final Value<String> findingsJson;
  final Value<String> engineVersion;
  final Value<String> rulesetVersion;
  final Value<String?> expansionJson;
  const ChecksCompanion({
    this.id = const Value.absent(),
    this.createdAtMs = const Value.absent(),
    this.source = const Value.absent(),
    this.rawInput = const Value.absent(),
    this.payloadKind = const Value.absent(),
    this.displayTarget = const Value.absent(),
    this.score = const Value.absent(),
    this.verdict = const Value.absent(),
    this.findingsJson = const Value.absent(),
    this.engineVersion = const Value.absent(),
    this.rulesetVersion = const Value.absent(),
    this.expansionJson = const Value.absent(),
  });
  ChecksCompanion.insert({
    this.id = const Value.absent(),
    required int createdAtMs,
    required String source,
    required String rawInput,
    required String payloadKind,
    this.displayTarget = const Value.absent(),
    required int score,
    required String verdict,
    required String findingsJson,
    required String engineVersion,
    required String rulesetVersion,
    this.expansionJson = const Value.absent(),
  }) : createdAtMs = Value(createdAtMs),
       source = Value(source),
       rawInput = Value(rawInput),
       payloadKind = Value(payloadKind),
       score = Value(score),
       verdict = Value(verdict),
       findingsJson = Value(findingsJson),
       engineVersion = Value(engineVersion),
       rulesetVersion = Value(rulesetVersion);
  static Insertable<Check> custom({
    Expression<int>? id,
    Expression<int>? createdAtMs,
    Expression<String>? source,
    Expression<String>? rawInput,
    Expression<String>? payloadKind,
    Expression<String>? displayTarget,
    Expression<int>? score,
    Expression<String>? verdict,
    Expression<String>? findingsJson,
    Expression<String>? engineVersion,
    Expression<String>? rulesetVersion,
    Expression<String>? expansionJson,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
      if (source != null) 'source': source,
      if (rawInput != null) 'raw_input': rawInput,
      if (payloadKind != null) 'payload_kind': payloadKind,
      if (displayTarget != null) 'display_target': displayTarget,
      if (score != null) 'score': score,
      if (verdict != null) 'verdict': verdict,
      if (findingsJson != null) 'findings_json': findingsJson,
      if (engineVersion != null) 'engine_version': engineVersion,
      if (rulesetVersion != null) 'ruleset_version': rulesetVersion,
      if (expansionJson != null) 'expansion_json': expansionJson,
    });
  }

  ChecksCompanion copyWith({
    Value<int>? id,
    Value<int>? createdAtMs,
    Value<String>? source,
    Value<String>? rawInput,
    Value<String>? payloadKind,
    Value<String?>? displayTarget,
    Value<int>? score,
    Value<String>? verdict,
    Value<String>? findingsJson,
    Value<String>? engineVersion,
    Value<String>? rulesetVersion,
    Value<String?>? expansionJson,
  }) {
    return ChecksCompanion(
      id: id ?? this.id,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      source: source ?? this.source,
      rawInput: rawInput ?? this.rawInput,
      payloadKind: payloadKind ?? this.payloadKind,
      displayTarget: displayTarget ?? this.displayTarget,
      score: score ?? this.score,
      verdict: verdict ?? this.verdict,
      findingsJson: findingsJson ?? this.findingsJson,
      engineVersion: engineVersion ?? this.engineVersion,
      rulesetVersion: rulesetVersion ?? this.rulesetVersion,
      expansionJson: expansionJson ?? this.expansionJson,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (rawInput.present) {
      map['raw_input'] = Variable<String>(rawInput.value);
    }
    if (payloadKind.present) {
      map['payload_kind'] = Variable<String>(payloadKind.value);
    }
    if (displayTarget.present) {
      map['display_target'] = Variable<String>(displayTarget.value);
    }
    if (score.present) {
      map['score'] = Variable<int>(score.value);
    }
    if (verdict.present) {
      map['verdict'] = Variable<String>(verdict.value);
    }
    if (findingsJson.present) {
      map['findings_json'] = Variable<String>(findingsJson.value);
    }
    if (engineVersion.present) {
      map['engine_version'] = Variable<String>(engineVersion.value);
    }
    if (rulesetVersion.present) {
      map['ruleset_version'] = Variable<String>(rulesetVersion.value);
    }
    if (expansionJson.present) {
      map['expansion_json'] = Variable<String>(expansionJson.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ChecksCompanion(')
          ..write('id: $id, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('source: $source, ')
          ..write('rawInput: $rawInput, ')
          ..write('payloadKind: $payloadKind, ')
          ..write('displayTarget: $displayTarget, ')
          ..write('score: $score, ')
          ..write('verdict: $verdict, ')
          ..write('findingsJson: $findingsJson, ')
          ..write('engineVersion: $engineVersion, ')
          ..write('rulesetVersion: $rulesetVersion, ')
          ..write('expansionJson: $expansionJson')
          ..write(')'))
        .toString();
  }
}

class $ListEntriesTable extends ListEntries
    with TableInfo<$ListEntriesTable, ListEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ListEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMsMeta = const VerificationMeta(
    'createdAtMs',
  );
  @override
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
    'created_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, kind, value, createdAtMs];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'list_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<ListEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
        _createdAtMsMeta,
        createdAtMs.isAcceptableOrUnknown(
          data['created_at_ms']!,
          _createdAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {kind, value},
  ];
  @override
  ListEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ListEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
      createdAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_ms'],
      )!,
    );
  }

  @override
  $ListEntriesTable createAlias(String alias) {
    return $ListEntriesTable(attachedDatabase, alias);
  }
}

class ListEntry extends DataClass implements Insertable<ListEntry> {
  final int id;
  final String kind;
  final String value;
  final int createdAtMs;
  const ListEntry({
    required this.id,
    required this.kind,
    required this.value,
    required this.createdAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['kind'] = Variable<String>(kind);
    map['value'] = Variable<String>(value);
    map['created_at_ms'] = Variable<int>(createdAtMs);
    return map;
  }

  ListEntriesCompanion toCompanion(bool nullToAbsent) {
    return ListEntriesCompanion(
      id: Value(id),
      kind: Value(kind),
      value: Value(value),
      createdAtMs: Value(createdAtMs),
    );
  }

  factory ListEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ListEntry(
      id: serializer.fromJson<int>(json['id']),
      kind: serializer.fromJson<String>(json['kind']),
      value: serializer.fromJson<String>(json['value']),
      createdAtMs: serializer.fromJson<int>(json['createdAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'kind': serializer.toJson<String>(kind),
      'value': serializer.toJson<String>(value),
      'createdAtMs': serializer.toJson<int>(createdAtMs),
    };
  }

  ListEntry copyWith({
    int? id,
    String? kind,
    String? value,
    int? createdAtMs,
  }) => ListEntry(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    value: value ?? this.value,
    createdAtMs: createdAtMs ?? this.createdAtMs,
  );
  ListEntry copyWithCompanion(ListEntriesCompanion data) {
    return ListEntry(
      id: data.id.present ? data.id.value : this.id,
      kind: data.kind.present ? data.kind.value : this.kind,
      value: data.value.present ? data.value.value : this.value,
      createdAtMs: data.createdAtMs.present
          ? data.createdAtMs.value
          : this.createdAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ListEntry(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('value: $value, ')
          ..write('createdAtMs: $createdAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, kind, value, createdAtMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ListEntry &&
          other.id == this.id &&
          other.kind == this.kind &&
          other.value == this.value &&
          other.createdAtMs == this.createdAtMs);
}

class ListEntriesCompanion extends UpdateCompanion<ListEntry> {
  final Value<int> id;
  final Value<String> kind;
  final Value<String> value;
  final Value<int> createdAtMs;
  const ListEntriesCompanion({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    this.value = const Value.absent(),
    this.createdAtMs = const Value.absent(),
  });
  ListEntriesCompanion.insert({
    this.id = const Value.absent(),
    required String kind,
    required String value,
    required int createdAtMs,
  }) : kind = Value(kind),
       value = Value(value),
       createdAtMs = Value(createdAtMs);
  static Insertable<ListEntry> custom({
    Expression<int>? id,
    Expression<String>? kind,
    Expression<String>? value,
    Expression<int>? createdAtMs,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kind != null) 'kind': kind,
      if (value != null) 'value': value,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
    });
  }

  ListEntriesCompanion copyWith({
    Value<int>? id,
    Value<String>? kind,
    Value<String>? value,
    Value<int>? createdAtMs,
  }) {
    return ListEntriesCompanion(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      value: value ?? this.value,
      createdAtMs: createdAtMs ?? this.createdAtMs,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ListEntriesCompanion(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('value: $value, ')
          ..write('createdAtMs: $createdAtMs')
          ..write(')'))
        .toString();
  }
}

class $SettingsTable extends Settings with TableInfo<$SettingsTable, Setting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<Setting> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  Setting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Setting(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $SettingsTable createAlias(String alias) {
    return $SettingsTable(attachedDatabase, alias);
  }
}

class Setting extends DataClass implements Insertable<Setting> {
  final String key;
  final String value;
  const Setting({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SettingsCompanion toCompanion(bool nullToAbsent) {
    return SettingsCompanion(key: Value(key), value: Value(value));
  }

  factory Setting.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Setting(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  Setting copyWith({String? key, String? value}) =>
      Setting(key: key ?? this.key, value: value ?? this.value);
  Setting copyWithCompanion(SettingsCompanion data) {
    return Setting(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Setting(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Setting && other.key == this.key && other.value == this.value);
}

class SettingsCompanion extends UpdateCompanion<Setting> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettingsCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<Setting> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SettingsCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return SettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $ChecksTable checks = $ChecksTable(this);
  late final $ListEntriesTable listEntries = $ListEntriesTable(this);
  late final $SettingsTable settings = $SettingsTable(this);
  late final Index idxChecksCreatedAtMs = Index(
    'idx_checks_created_at_ms',
    'CREATE INDEX idx_checks_created_at_ms ON checks (created_at_ms DESC)',
  );
  late final Index idxChecksDisplayTarget = Index(
    'idx_checks_display_target',
    'CREATE INDEX idx_checks_display_target ON checks (display_target)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    checks,
    listEntries,
    settings,
    idxChecksCreatedAtMs,
    idxChecksDisplayTarget,
  ];
}

typedef $$ChecksTableCreateCompanionBuilder = ChecksCompanion Function({
  Value<int> id,
  required int createdAtMs,
  required String source,
  required String rawInput,
  required String payloadKind,
  Value<String?> displayTarget,
  required int score,
  required String verdict,
  required String findingsJson,
  required String engineVersion,
  required String rulesetVersion,
  Value<String?> expansionJson,
});
typedef $$ChecksTableUpdateCompanionBuilder = ChecksCompanion Function({
  Value<int> id,
  Value<int> createdAtMs,
  Value<String> source,
  Value<String> rawInput,
  Value<String> payloadKind,
  Value<String?> displayTarget,
  Value<int> score,
  Value<String> verdict,
  Value<String> findingsJson,
  Value<String> engineVersion,
  Value<String> rulesetVersion,
  Value<String?> expansionJson,
});

class $$ChecksTableFilterComposer
    extends Composer<_$AppDatabase, $ChecksTable> {
  $$ChecksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rawInput => $composableBuilder(
    column: $table.rawInput,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadKind => $composableBuilder(
    column: $table.payloadKind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayTarget => $composableBuilder(
    column: $table.displayTarget,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get score => $composableBuilder(
    column: $table.score,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get verdict => $composableBuilder(
    column: $table.verdict,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get findingsJson => $composableBuilder(
    column: $table.findingsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get engineVersion => $composableBuilder(
    column: $table.engineVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rulesetVersion => $composableBuilder(
    column: $table.rulesetVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get expansionJson => $composableBuilder(
    column: $table.expansionJson,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ChecksTableOrderingComposer
    extends Composer<_$AppDatabase, $ChecksTable> {
  $$ChecksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rawInput => $composableBuilder(
    column: $table.rawInput,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadKind => $composableBuilder(
    column: $table.payloadKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayTarget => $composableBuilder(
    column: $table.displayTarget,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get score => $composableBuilder(
    column: $table.score,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get verdict => $composableBuilder(
    column: $table.verdict,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get findingsJson => $composableBuilder(
    column: $table.findingsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get engineVersion => $composableBuilder(
    column: $table.engineVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rulesetVersion => $composableBuilder(
    column: $table.rulesetVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get expansionJson => $composableBuilder(
    column: $table.expansionJson,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ChecksTableAnnotationComposer
    extends Composer<_$AppDatabase, $ChecksTable> {
  $$ChecksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get rawInput =>
      $composableBuilder(column: $table.rawInput, builder: (column) => column);

  GeneratedColumn<String> get payloadKind => $composableBuilder(
    column: $table.payloadKind,
    builder: (column) => column,
  );

  GeneratedColumn<String> get displayTarget => $composableBuilder(
    column: $table.displayTarget,
    builder: (column) => column,
  );

  GeneratedColumn<int> get score =>
      $composableBuilder(column: $table.score, builder: (column) => column);

  GeneratedColumn<String> get verdict =>
      $composableBuilder(column: $table.verdict, builder: (column) => column);

  GeneratedColumn<String> get findingsJson => $composableBuilder(
    column: $table.findingsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get engineVersion => $composableBuilder(
    column: $table.engineVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get rulesetVersion => $composableBuilder(
    column: $table.rulesetVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get expansionJson => $composableBuilder(
    column: $table.expansionJson,
    builder: (column) => column,
  );
}

class $$ChecksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ChecksTable,
          Check,
          $$ChecksTableFilterComposer,
          $$ChecksTableOrderingComposer,
          $$ChecksTableAnnotationComposer,
          $$ChecksTableCreateCompanionBuilder,
          $$ChecksTableUpdateCompanionBuilder,
          (Check, BaseReferences<_$AppDatabase, $ChecksTable, Check>),
          Check,
          PrefetchHooks Function()
        > {
  $$ChecksTableTableManager(_$AppDatabase db, $ChecksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ChecksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ChecksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ChecksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> createdAtMs = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String> rawInput = const Value.absent(),
                Value<String> payloadKind = const Value.absent(),
                Value<String?> displayTarget = const Value.absent(),
                Value<int> score = const Value.absent(),
                Value<String> verdict = const Value.absent(),
                Value<String> findingsJson = const Value.absent(),
                Value<String> engineVersion = const Value.absent(),
                Value<String> rulesetVersion = const Value.absent(),
                Value<String?> expansionJson = const Value.absent(),
              }) => ChecksCompanion(
                id: id,
                createdAtMs: createdAtMs,
                source: source,
                rawInput: rawInput,
                payloadKind: payloadKind,
                displayTarget: displayTarget,
                score: score,
                verdict: verdict,
                findingsJson: findingsJson,
                engineVersion: engineVersion,
                rulesetVersion: rulesetVersion,
                expansionJson: expansionJson,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int createdAtMs,
                required String source,
                required String rawInput,
                required String payloadKind,
                Value<String?> displayTarget = const Value.absent(),
                required int score,
                required String verdict,
                required String findingsJson,
                required String engineVersion,
                required String rulesetVersion,
                Value<String?> expansionJson = const Value.absent(),
              }) => ChecksCompanion.insert(
                id: id,
                createdAtMs: createdAtMs,
                source: source,
                rawInput: rawInput,
                payloadKind: payloadKind,
                displayTarget: displayTarget,
                score: score,
                verdict: verdict,
                findingsJson: findingsJson,
                engineVersion: engineVersion,
                rulesetVersion: rulesetVersion,
                expansionJson: expansionJson,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ChecksTable, Check>(table),
                  BaseReferences<_$AppDatabase, $ChecksTable, Check>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ChecksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ChecksTable,
      Check,
      $$ChecksTableFilterComposer,
      $$ChecksTableOrderingComposer,
      $$ChecksTableAnnotationComposer,
      $$ChecksTableCreateCompanionBuilder,
      $$ChecksTableUpdateCompanionBuilder,
      (Check, BaseReferences<_$AppDatabase, $ChecksTable, Check>),
      Check,
      PrefetchHooks Function()
    >;
typedef $$ListEntriesTableCreateCompanionBuilder =
    ListEntriesCompanion Function({
      Value<int> id,
      required String kind,
      required String value,
      required int createdAtMs,
    });
typedef $$ListEntriesTableUpdateCompanionBuilder =
    ListEntriesCompanion Function({
      Value<int> id,
      Value<String> kind,
      Value<String> value,
      Value<int> createdAtMs,
    });

class $$ListEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $ListEntriesTable> {
  $$ListEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ListEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $ListEntriesTable> {
  $$ListEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ListEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ListEntriesTable> {
  $$ListEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => column,
  );
}

class $$ListEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ListEntriesTable,
          ListEntry,
          $$ListEntriesTableFilterComposer,
          $$ListEntriesTableOrderingComposer,
          $$ListEntriesTableAnnotationComposer,
          $$ListEntriesTableCreateCompanionBuilder,
          $$ListEntriesTableUpdateCompanionBuilder,
          (
            ListEntry,
            BaseReferences<_$AppDatabase, $ListEntriesTable, ListEntry>,
          ),
          ListEntry,
          PrefetchHooks Function()
        > {
  $$ListEntriesTableTableManager(_$AppDatabase db, $ListEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ListEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ListEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ListEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<int> createdAtMs = const Value.absent(),
              }) => ListEntriesCompanion(
                id: id,
                kind: kind,
                value: value,
                createdAtMs: createdAtMs,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String kind,
                required String value,
                required int createdAtMs,
              }) => ListEntriesCompanion.insert(
                id: id,
                kind: kind,
                value: value,
                createdAtMs: createdAtMs,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ListEntriesTable, ListEntry>(table),
                  BaseReferences<_$AppDatabase, $ListEntriesTable, ListEntry>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ListEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ListEntriesTable,
      ListEntry,
      $$ListEntriesTableFilterComposer,
      $$ListEntriesTableOrderingComposer,
      $$ListEntriesTableAnnotationComposer,
      $$ListEntriesTableCreateCompanionBuilder,
      $$ListEntriesTableUpdateCompanionBuilder,
      (ListEntry, BaseReferences<_$AppDatabase, $ListEntriesTable, ListEntry>),
      ListEntry,
      PrefetchHooks Function()
    >;
typedef $$SettingsTableCreateCompanionBuilder = SettingsCompanion Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $$SettingsTableUpdateCompanionBuilder = SettingsCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $$SettingsTableFilterComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$SettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SettingsTable,
          Setting,
          $$SettingsTableFilterComposer,
          $$SettingsTableOrderingComposer,
          $$SettingsTableAnnotationComposer,
          $$SettingsTableCreateCompanionBuilder,
          $$SettingsTableUpdateCompanionBuilder,
          (Setting, BaseReferences<_$AppDatabase, $SettingsTable, Setting>),
          Setting,
          PrefetchHooks Function()
        > {
  $$SettingsTableTableManager(_$AppDatabase db, $SettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SettingsCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) => SettingsCompanion.insert(key: key, value: value, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SettingsTable, Setting>(table),
                  BaseReferences<_$AppDatabase, $SettingsTable, Setting>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SettingsTable,
      Setting,
      $$SettingsTableFilterComposer,
      $$SettingsTableOrderingComposer,
      $$SettingsTableAnnotationComposer,
      $$SettingsTableCreateCompanionBuilder,
      $$SettingsTableUpdateCompanionBuilder,
      (Setting, BaseReferences<_$AppDatabase, $SettingsTable, Setting>),
      Setting,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$ChecksTableTableManager get checks =>
      $$ChecksTableTableManager(_db, _db.checks);
  $$ListEntriesTableTableManager get listEntries =>
      $$ListEntriesTableTableManager(_db, _db.listEntries);
  $$SettingsTableTableManager get settings =>
      $$SettingsTableTableManager(_db, _db.settings);
}
