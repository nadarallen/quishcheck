import 'dart:async';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quishcheck/data/db/app_database.dart';
import 'package:quishcheck/data/providers.dart';
import 'package:quishcheck/l10n/messages.dart';
import 'package:quishcheck/main.dart';
import 'package:quishcheck/platform/qr_decoder.dart';
import 'package:quishcheck/platform/share_channel.dart';

import '../../../support/fake_share_channel.dart';

class FakeQrDecoder implements QrDecoder {
  FakeQrDecoder({this.startError, this.startCompleter});

  final QrDecoderException? startError;
  Completer<void>? startCompleter;
  final _batchController = StreamController<List<String>>.broadcast();
  int startCalls = 0;
  int stopCalls = 0;
  bool disposed = false;

  @override
  Stream<List<String>> get detectionBatches => _batchController.stream;

  @override
  Future<List<String>> analyzeImage(String path) async => const [];

  @override
  Future<void> start() async {
    startCalls++;
    if (startCompleter != null) {
      await startCompleter!.future;
    }
    if (startError != null) {
      throw startError!;
    }
  }

  @override
  Future<void> stop() async {
    stopCalls++;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
    await _batchController.close();
  }

  @override
  Widget buildPreview({Key? key}) {
    return SizedBox(key: key, child: const Text('FakeCameraPreview'));
  }

  void emit(String value) {
    _batchController.add([value]);
  }

  void emitBatch(List<String> values) {
    _batchController.add(values);
  }

  void emitError(Object error) {
    _batchController.addError(error);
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

Future<void> _pumpUntil(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 100 && !done(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(done(), isTrue, reason: 'condition not reached');
}

Future<void> _transitionLifecycle(
  WidgetTester tester,
  List<AppLifecycleState> states,
) async {
  for (final state in states) {
    tester.binding.handleAppLifecycleStateChanged(state);
    await tester.pump();
  }
}

Future<void> _openScan(
  WidgetTester tester,
  AppDatabase db,
  FakeQrDecoder decoder,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        qrDecoderProvider.overrideWithValue(decoder),
        shareChannelProvider.overrideWithValue(FakeShareChannel()),
      ],
      child: const QuishCheckApp(),
    ),
  );
  await tester.pumpAndSettle();

  await tester.tap(find.widgetWithText(FilledButton, 'Scan QR'));
  await _pumpUntil(
    tester,
    () =>
        find.text('Camera access').evaluate().isNotEmpty ||
        find.text('FakeCameraPreview').evaluate().isNotEmpty ||
        find.text('Camera permission needed').evaluate().isNotEmpty,
  );
}

void main() {
  testWidgets('first detection navigates once', (tester) async {
    final db = _inMemoryDb();
    addTearDown(db.close);
    final decoder = FakeQrDecoder();

    await _openScan(tester, db, decoder);
    await tester.tap(find.text('Continue'));
    await _pumpUntil(
      tester,
      () => find.text('FakeCameraPreview').evaluate().isNotEmpty,
    );

    decoder.emit('https://example.com/first');
    decoder.emit('https://example.com/second');
    await _pumpUntil(tester, () => find.text('Verdict').evaluate().isNotEmpty);

    expect(find.text('Verdict'), findsOneWidget);
    expect(find.text('example.com'), findsOneWidget);
    expect(decoder.stopCalls, 1);
  });

  testWidgets('denied shows fallback', (tester) async {
    final db = _inMemoryDb();
    addTearDown(db.close);
    final decoder = FakeQrDecoder(
      startError: const QrDecoderException(QrDecoderErrorKind.permissionDenied),
    );

    await _openScan(tester, db, decoder);
    await tester.tap(find.text('Continue'));
    await _pumpUntil(
      tester,
      () => find.text('Camera permission needed').evaluate().isNotEmpty,
    );

    expect(find.text('Camera permission needed'), findsOneWidget);
    expect(
      find.text(AppMessages.textFor(AppMessages.eCameraDenied)),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (w) => w is Text && (w.data?.startsWith('E_') ?? false),
      ),
      findsNothing,
    );
    expect(find.text('Paste instead'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);

    await tester.tap(find.text('Paste instead'));
    await _pumpUntil(
      tester,
      () => find.text('Check text or link').evaluate().isNotEmpty,
    );
    expect(find.text('Check text or link'), findsOneWidget);
  });

  testWidgets('rationale shown only first time', (tester) async {
    final db = _inMemoryDb();
    addTearDown(db.close);
    final decoder = FakeQrDecoder();

    await _openScan(tester, db, decoder);
    expect(find.text('Camera access'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await _pumpUntil(
      tester,
      () => find.text('FakeCameraPreview').evaluate().isNotEmpty,
    );

    await tester.pageBack();
    await _pumpUntil(
      tester,
      () => find.text('Check text or link').evaluate().isNotEmpty,
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Scan QR'));
    await _pumpUntil(
      tester,
      () => find.text('FakeCameraPreview').evaluate().isNotEmpty,
    );
    expect(find.text('Camera access'), findsNothing);
  });

  testWidgets('Not now does not store the setting', (tester) async {
    final db = _inMemoryDb();
    addTearDown(db.close);
    final decoder = FakeQrDecoder();

    await _openScan(tester, db, decoder);
    expect(find.text('Camera access'), findsOneWidget);

    await tester.tap(find.text('Not now'));
    await _pumpUntil(
      tester,
      () => find.text('Check text or link').evaluate().isNotEmpty,
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Scan QR'));
    await _pumpUntil(
      tester,
      () => find.text('Camera access').evaluate().isNotEmpty,
    );
    expect(find.text('Camera access'), findsOneWidget);
    expect(decoder.startCalls, 0);
  });

  testWidgets('empty code is skipped', (tester) async {
    final db = _inMemoryDb();
    addTearDown(db.close);
    final decoder = FakeQrDecoder();

    await _openScan(tester, db, decoder);
    await tester.tap(find.text('Continue'));
    await _pumpUntil(
      tester,
      () => find.text('FakeCameraPreview').evaluate().isNotEmpty,
    );

    decoder.emit('');
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Verdict'), findsNothing);

    decoder.emit('https://example.com/valid');
    await _pumpUntil(tester, () => find.text('Verdict').evaluate().isNotEmpty);
    expect(find.text('Verdict'), findsOneWidget);
  });

  testWidgets('very long code is cut at 4096 characters', (tester) async {
    final db = _inMemoryDb();
    addTearDown(db.close);
    final decoder = FakeQrDecoder();

    await _openScan(tester, db, decoder);
    await tester.tap(find.text('Continue'));
    await _pumpUntil(
      tester,
      () => find.text('FakeCameraPreview').evaluate().isNotEmpty,
    );

    final longPayload = 'https://example.com/${'a' * 5000}';
    decoder.emit(longPayload);
    await _pumpUntil(tester, () => find.text('Verdict').evaluate().isNotEmpty);

    final entries = await tester.runAsync(() => db.select(db.checks).get());
    expect(entries, hasLength(1));
    expect(entries!.first.rawInput.length, 4096);
  });

  testWidgets('error in the stream shows the fallback', (tester) async {
    final db = _inMemoryDb();
    addTearDown(db.close);
    final decoder = FakeQrDecoder();

    await _openScan(tester, db, decoder);
    await tester.tap(find.text('Continue'));
    await _pumpUntil(
      tester,
      () => find.text('FakeCameraPreview').evaluate().isNotEmpty,
    );

    decoder.emitError(
      const QrDecoderException(QrDecoderErrorKind.permissionDenied),
    );
    await _pumpUntil(
      tester,
      () => find.text('Camera permission needed').evaluate().isNotEmpty,
    );

    expect(find.text('Camera permission needed'), findsOneWidget);
    expect(find.text('Paste instead'), findsOneWidget);
  });

  testWidgets(
    'camera stops when paused and does not start again after detection',
    (tester) async {
      final db = _inMemoryDb();
      addTearDown(db.close);
      final decoder = FakeQrDecoder();

      await _openScan(tester, db, decoder);
      await tester.tap(find.text('Continue'));
      await _pumpUntil(
        tester,
        () => find.text('FakeCameraPreview').evaluate().isNotEmpty,
      );
      expect(decoder.startCalls, 1);

      await _transitionLifecycle(tester, const [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]);
      expect(decoder.stopCalls, 1);

      await _transitionLifecycle(tester, const [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]);
      expect(decoder.startCalls, 2);

      decoder.emit('https://example.com/done');
      await _pumpUntil(
        tester,
        () => find.text('Verdict').evaluate().isNotEmpty,
      );

      await _transitionLifecycle(tester, const [
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]);
      expect(decoder.startCalls, 2);
    },
  );

  testWidgets('history entry has source scan and Back lands on home', (
    tester,
  ) async {
    final db = _inMemoryDb();
    addTearDown(db.close);
    final decoder = FakeQrDecoder();

    await _openScan(tester, db, decoder);
    await tester.tap(find.text('Continue'));
    await _pumpUntil(
      tester,
      () => find.text('FakeCameraPreview').evaluate().isNotEmpty,
    );

    decoder.emit('https://example.com/scanned');
    await _pumpUntil(tester, () => find.text('Verdict').evaluate().isNotEmpty);

    await _pumpUntil(
      tester,
      () => find.text('example.com').evaluate().isNotEmpty,
    );
    final entries = await tester.runAsync(() => db.select(db.checks).get());
    expect(entries, hasLength(1));
    expect(entries!.first.source, 'scan');

    await tester.pageBack();
    await _pumpUntil(
      tester,
      () => find.text('Check text or link').evaluate().isNotEmpty,
    );
    expect(find.text('Check text or link'), findsOneWidget);
    expect(find.text('FakeCameraPreview'), findsNothing);
  });

  testWidgets(
    'inactive then resumed while start is pending calls start once and shows preview',
    (tester) async {
      final db = _inMemoryDb();
      addTearDown(db.close);
      final completer = Completer<void>();
      final decoder = FakeQrDecoder(startCompleter: completer);

      await _openScan(tester, db, decoder);
      await tester.tap(find.text('Continue'));
      await _pumpUntil(tester, () => decoder.startCalls == 1);

      await _transitionLifecycle(tester, const [
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]);
      expect(decoder.startCalls, 1);

      completer.complete();
      await _pumpUntil(
        tester,
        () => find.text('FakeCameraPreview').evaluate().isNotEmpty,
      );
      expect(decoder.startCalls, 1);
      expect(find.text('Camera unavailable'), findsNothing);
    },
  );

  testWidgets(
    'paused while start is pending stops camera on complete and resumes on return',
    (tester) async {
      final db = _inMemoryDb();
      addTearDown(db.close);
      final completer = Completer<void>();
      final decoder = FakeQrDecoder(startCompleter: completer);

      await _openScan(tester, db, decoder);
      await tester.tap(find.text('Continue'));
      await _pumpUntil(tester, () => decoder.startCalls == 1);

      await _transitionLifecycle(tester, const [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]);

      decoder.startCompleter = null;
      completer.complete();
      await _pumpUntil(tester, () => decoder.stopCalls == 1);
      expect(decoder.stopCalls, 1);

      await _transitionLifecycle(tester, const [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]);
      expect(decoder.startCalls, 2);
    },
  );

  testWidgets('start fails with permissionDenied after inactive and resumed', (
    tester,
  ) async {
    final db = _inMemoryDb();
    addTearDown(db.close);
    final completer = Completer<void>();
    final decoder = FakeQrDecoder(startCompleter: completer);

    await _openScan(tester, db, decoder);
    await tester.tap(find.text('Continue'));
    await _pumpUntil(tester, () => decoder.startCalls == 1);

    await _transitionLifecycle(tester, const [
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]);
    expect(decoder.startCalls, 1);

    completer.completeError(
      const QrDecoderException(QrDecoderErrorKind.permissionDenied),
    );
    await _pumpUntil(
      tester,
      () => find.text('Camera permission needed').evaluate().isNotEmpty,
    );
    expect(decoder.startCalls, 1);
    expect(find.text('Camera permission needed'), findsOneWidget);
  });

  testWidgets(
    'two different codes open picker and choosing one opens verdict',
    (tester) async {
      final db = _inMemoryDb();
      addTearDown(db.close);
      final decoder = FakeQrDecoder();

      await _openScan(tester, db, decoder);
      await tester.tap(find.text('Continue'));
      await _pumpUntil(tester, () => decoder.startCalls == 1);

      decoder.emitBatch(const [
        'https://example.com/first',
        'https://example.com/second',
      ]);
      await _pumpUntil(
        tester,
        () => find.text('https://example.com/second').evaluate().isNotEmpty,
      );

      await tester.tap(find.text('https://example.com/second'));
      await _pumpUntil(
        tester,
        () => find.text('Verdict').evaluate().isNotEmpty,
      );

      final entries = await tester.runAsync(() => db.select(db.checks).get());
      expect(entries, hasLength(1));
      expect(entries!.single.rawInput, 'https://example.com/second');
      expect(entries.single.source, 'scan');
    },
  );

  testWidgets('leaving picker with Back checks nothing and restarts camera', (
    tester,
  ) async {
    final db = _inMemoryDb();
    addTearDown(db.close);
    final decoder = FakeQrDecoder();

    await _openScan(tester, db, decoder);
    await tester.tap(find.text('Continue'));
    await _pumpUntil(tester, () => decoder.startCalls == 1);

    decoder.emitBatch(const [
      'https://example.com/first',
      'https://example.com/second',
    ]);
    await _pumpUntil(
      tester,
      () => find.text('https://example.com/first').evaluate().isNotEmpty,
    );

    await tester.binding.handlePopRoute();
    await _pumpUntil(tester, () => decoder.startCalls == 2);

    expect(decoder.startCalls, 2);
    final entries = await tester.runAsync(() => db.select(db.checks).get());
    expect(entries, isEmpty);
  });
}
