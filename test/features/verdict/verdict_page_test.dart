import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quish_engine/quish_engine.dart';
import 'package:quishcheck/data/db/app_database.dart';
import 'package:quishcheck/data/providers.dart';
import 'package:quishcheck/features/verdict/verdict_page.dart';
import 'package:quishcheck/platform/guarded_launcher.dart';

class _FakeGuardedLauncher implements GuardedLauncher {
  final List<Uri> opened = [];

  @override
  Future<bool> open(OpenConfirmation confirmation) async {
    opened.add(confirmation.uri);
    return true;
  }
}

AppDatabase _inMemoryDb() {
  return AppDatabase(
    DatabaseConnection(
      NativeDatabase.memory(),
      closeStreamsSynchronously: true,
    ),
  );
}

Widget _wrapVerdict(
  CheckReport report, {
  required AppDatabase db,
  GuardedLauncher? launcher,
}) {
  return ProviderScope(
    overrides: [
      appDatabaseProvider.overrideWithValue(db),
      if (launcher != null) guardedLauncherProvider.overrideWithValue(launcher),
    ],
    child: MaterialApp(home: VerdictPage(report: report)),
  );
}

CheckReport _urlReport({
  Verdict verdict = Verdict.caution,
  int score = 30,
  List<Finding> findings = const [],
}) {
  return CheckReport(
    input: 'https://login.example.com/verify',
    kind: PayloadKind.url,
    displayTarget: 'login.example.com',
    registrableDomain: 'example.com',
    findings: findings,
    score: score,
    verdict: verdict,
    engineVersion: '1.0.0',
    rulesetVersion: '1.0.0',
  );
}

void main() {
  testWidgets('open requires confirmation', (tester) async {
    final db = _inMemoryDb();
    addTearDown(db.close);
    final launcher = _FakeGuardedLauncher();

    await tester.pumpWidget(
      _wrapVerdict(_urlReport(), db: db, launcher: launcher),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open in browser'));
    await tester.pumpAndSettle();

    expect(find.text('Open in browser?'), findsOneWidget);
    expect(launcher.opened, isEmpty);

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(launcher.opened, [Uri.parse('https://login.example.com/verify')]);
  });

  testWidgets('dangerous requires checkbox', (tester) async {
    final db = _inMemoryDb();
    addTearDown(db.close);
    final launcher = _FakeGuardedLauncher();

    await tester.pumpWidget(
      _wrapVerdict(
        _urlReport(verdict: Verdict.dangerous, score: 85),
        db: db,
        launcher: launcher,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open in browser'));
    await tester.pumpAndSettle();

    final openButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Open'),
    );
    expect(openButton.onPressed, isNull);

    await tester.tap(find.text('I understand the risk'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(launcher.opened, [Uri.parse('https://login.example.com/verify')]);
  });

  testWidgets('no open button for upi verdict', (tester) async {
    final db = _inMemoryDb();
    addTearDown(db.close);

    const report = CheckReport(
      input: 'upi://pay?pa=merchant@bank&pn=Merchant',
      kind: PayloadKind.upi,
      displayTarget: 'merchant@bank',
      upi: UpiPayment(payeeVpa: 'merchant@bank', payeeName: 'Merchant'),
      findings: [],
      score: 0,
      verdict: Verdict.noFlags,
      engineVersion: '1.0.0',
      rulesetVersion: '1.0.0',
    );

    await tester.pumpWidget(_wrapVerdict(report, db: db));
    await tester.pumpAndSettle();

    expect(find.text('No warning signs found'), findsOneWidget);
    expect(find.text('Open in browser'), findsNothing);
    expect(find.text('Copy'), findsOneWidget);
  });

  testWidgets('findings sorted and show evidence', (tester) async {
    final db = _inMemoryDb();
    addTearDown(db.close);

    const lowFinding = Finding(
      ruleId: 'R-LOW',
      severity: Severity.low,
      weight: 10,
      title: 'Low finding',
      explanation: 'Low explanation',
      evidence: 'low-ev',
      suppressible: true,
    );
    const highFinding = Finding(
      ruleId: 'R-HIGH',
      severity: Severity.high,
      weight: 45,
      title: 'High finding',
      explanation: 'High explanation',
      evidence: 'high-ev',
      suppressible: true,
    );

    await tester.pumpWidget(
      _wrapVerdict(_urlReport(findings: [lowFinding, highFinding]), db: db),
    );
    await tester.pumpAndSettle();

    final highPos = tester.getTopLeft(find.text('High finding')).dy;
    final lowPos = tester.getTopLeft(find.text('Low finding')).dy;
    expect(highPos, lessThan(lowPos));

    await tester.tap(find.text('High finding'));
    await tester.pumpAndSettle();

    expect(find.text('High explanation'), findsOneWidget);
    expect(find.text('Evidence: high-ev'), findsOneWidget);
  });

  testWidgets('semantics labels on actions', (tester) async {
    final db = _inMemoryDb();
    addTearDown(db.close);

    await tester.pumpWidget(_wrapVerdict(_urlReport(), db: db));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Copy login.example.com'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Open login.example.com in browser'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Add example.com to allow list'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Add example.com to deny list'),
      findsOneWidget,
    );
  });

  testWidgets('200% text scale no overflow', (tester) async {
    final db = _inMemoryDb();
    addTearDown(db.close);

    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    tester.binding.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(
      tester.binding.platformDispatcher.clearTextScaleFactorTestValue,
    );

    await tester.pumpWidget(_wrapVerdict(_urlReport(), db: db));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('Remember section at 320 dp with 200% text has no overflow', (
    tester,
  ) async {
    final db = _inMemoryDb();
    addTearDown(db.close);

    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    tester.binding.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(
      tester.binding.platformDispatcher.clearTextScaleFactorTestValue,
    );

    await tester.pumpWidget(_wrapVerdict(_urlReport(), db: db));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Remember example.com'), findsOneWidget);
    final allowFinder = find.text('Always allow');
    final flagFinder = find.text('Always flag');
    expect(allowFinder, findsOneWidget);
    expect(flagFinder, findsOneWidget);
    expect(
      find.bySemanticsLabel('Add example.com to allow list'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Add example.com to deny list'),
      findsOneWidget,
    );
    final allowButton = find.ancestor(
      of: allowFinder,
      matching: find.byType(OutlinedButton),
    );
    final flagButton = find.ancestor(
      of: flagFinder,
      matching: find.byType(OutlinedButton),
    );
    expect(tester.getSize(allowButton).height, greaterThanOrEqualTo(48));
    expect(tester.getSize(flagButton).height, greaterThanOrEqualTo(48));
  });

  testWidgets('each action is one button for screen readers', (tester) async {
    final handle = tester.ensureSemantics();
    final db = _inMemoryDb();
    addTearDown(db.close);

    await tester.pumpWidget(_wrapVerdict(_urlReport(), db: db));
    await tester.pumpAndSettle();

    for (final label in [
      'Copy login.example.com',
      'Open login.example.com in browser',
      'Add example.com to allow list',
      'Add example.com to deny list',
    ]) {
      expect(
        tester.getSemantics(find.bySemanticsLabel(label)),
        isSemantics(label: label, isButton: true, hasTapAction: true),
      );
    }
    for (final label in ['Copy', 'Always allow', 'Always flag']) {
      expect(find.bySemanticsLabel(label), findsNothing);
    }
    handle.dispose();
  });

  testWidgets('Always allow and Always flag save to their own list', (
    tester,
  ) async {
    final db = _inMemoryDb();
    addTearDown(db.close);
    final report = const QuishEngine().analyze(
      'upi://pay?pa=abc@ybl&pn=Amazon',
    );
    expect(report.verdict, Verdict.caution);

    await tester.pumpWidget(_wrapVerdict(report, db: db));
    await tester.pumpAndSettle();
    expect(find.textContaining('drops minor'), findsNothing);
    expect(
      find.textContaining('hides most warnings for it, including some serious'),
      findsOneWidget,
    );

    Future<void> tapAndCheck(String button, String kind, String result) async {
      await tester.ensureVisible(find.text(button));
      await tester.tap(find.text(button));
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
      final rows = await tester.runAsync(() => db.select(db.listEntries).get());
      expect(
        [for (final r in rows!) '${r.kind} ${r.value}'],
        ['$kind abc@ybl'],
      );
      expect(find.text(result), findsOneWidget);
    }

    await tapAndCheck('Always allow', 'allow', 'No warning signs found');
    await tapAndCheck('Always flag', 'deny', 'Dangerous');
  });

  testWidgets('a cut input stays marked after Always allow', (tester) async {
    final db = _inMemoryDb();
    addTearDown(db.close);
    final report = const QuishEngine().analyze(
      'https://example.com/${'a' * 5000}',
    );
    final title = report.findings
        .firstWhere((f) => f.ruleId == 'INPUT-TOO-LONG')
        .title;

    await tester.pumpWidget(_wrapVerdict(report, db: db));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Always allow'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Always allow'));
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text(title, skipOffstage: false), findsOneWidget);
  });

  testWidgets('noFlags banner subtitle differs with and without low finding', (
    tester,
  ) async {
    final db = _inMemoryDb();
    addTearDown(db.close);

    await tester.pumpWidget(
      _wrapVerdict(_urlReport(verdict: Verdict.noFlags, score: 0), db: db),
    );
    await tester.pumpAndSettle();

    expect(find.text('No warning signs found'), findsOneWidget);
    expect(
      find.text('Still verify who sent this before trusting it.'),
      findsOneWidget,
    );

    final lowReport = _urlReport(
      verdict: Verdict.noFlags,
      score: 10,
      findings: const [
        Finding(
          ruleId: 'URL-LONG-HOST',
          severity: Severity.low,
          weight: 10,
          title: 'Long host',
          explanation: 'Host is long.',
          suppressible: true,
        ),
      ],
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_wrapVerdict(lowReport, db: db));
    await tester.pumpAndSettle();

    expect(find.text('No warning signs found'), findsOneWidget);
    expect(
      find.text(
        'Only minor points, listed below. Still verify who sent this before trusting it.',
      ),
      findsOneWidget,
    );
  });
}
