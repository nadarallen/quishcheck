import 'dart:async';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quish_engine/quish_engine.dart';
import 'package:quishcheck/app/router.dart';
import 'package:quishcheck/data/db/app_database.dart';
import 'package:quishcheck/data/providers.dart';
import 'package:quishcheck/features/check/check_controller.dart';
import 'package:quishcheck/features/input/picker/qr_picker_page.dart';
import 'package:quishcheck/features/input/share/share_listener.dart';
import 'package:quishcheck/l10n/messages.dart';
import 'package:quishcheck/platform/qr_decoder.dart';
import 'package:quishcheck/platform/share_channel.dart';

import '../../../support/fake_share_channel.dart';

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

class _FakeQrDecoder implements QrDecoder {
  _FakeQrDecoder({this.codes = const [], this.throwOnAnalyze = false});

  final List<String> codes;
  final bool throwOnAnalyze;

  @override
  Stream<List<String>> get detectionBatches => const Stream.empty();

  @override
  Future<List<String>> analyzeImage(String path) async {
    if (throwOnAnalyze) {
      throw StateError('decode failed');
    }
    return codes;
  }

  @override
  Future<void> start() async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {}

  @override
  Widget buildPreview({Key? key}) => SizedBox(key: key);
}

class _ThrowingCheckController extends CheckController {
  @override
  Future<CheckReport> check(String input) async {
    throw StateError('check failed');
  }
}

Widget _buildTestApp({
  required AppDatabase db,
  required FakeShareChannel channel,
  required _FakeQrDecoder decoder,
  required GlobalKey<ScaffoldMessengerState> messengerKey,
  bool throwOnCheck = false,
}) {
  return ProviderScope(
    overrides: [
      appDatabaseProvider.overrideWithValue(db),
      shareChannelProvider.overrideWithValue(channel),
      qrDecoderProvider.overrideWithValue(decoder),
      if (throwOnCheck)
        checkControllerProvider.overrideWith(_ThrowingCheckController.new),
    ],
    child: Consumer(
      builder: (context, ref, _) {
        final router = ref.watch(routerProvider);
        return ShareListener(
          scaffoldMessengerKey: messengerKey,
          child: MaterialApp.router(
            scaffoldMessengerKey: messengerKey,
            routerConfig: router,
          ),
        );
      },
    ),
  );
}

void main() {
  late AppDatabase db;

  setUp(() {
    db = _inMemoryDb();
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets('zero codes shows E_NO_QR and discards file', (tester) async {
    final channel = FakeShareChannel(
      initialShare: const ShareImage(
        path: '/cache/share/a.png',
        mime: 'image/png',
      ),
    );
    addTearDown(channel.dispose);
    final decoder = _FakeQrDecoder(codes: const []);
    final messengerKey = GlobalKey<ScaffoldMessengerState>();

    await tester.pumpWidget(
      _buildTestApp(
        db: db,
        channel: channel,
        decoder: decoder,
        messengerKey: messengerKey,
      ),
    );
    await _pumpUntil(
      tester,
      () => find
          .text(AppMessages.textFor(AppMessages.eNoQr))
          .evaluate()
          .isNotEmpty,
    );

    expect(find.text(AppMessages.textFor(AppMessages.eNoQr)), findsOneWidget);
    expect(channel.discardedPaths, ['/cache/share/a.png']);
  });

  testWidgets('two codes show picker and file discarded after decode', (
    tester,
  ) async {
    final channel = FakeShareChannel(
      initialShare: const ShareImage(
        path: '/cache/share/b.png',
        mime: 'image/png',
      ),
    );
    addTearDown(channel.dispose);
    final decoder = _FakeQrDecoder(
      codes: const ['https://example.test/one', 'https://example.test/two'],
    );
    final messengerKey = GlobalKey<ScaffoldMessengerState>();

    await tester.pumpWidget(
      _buildTestApp(
        db: db,
        channel: channel,
        decoder: decoder,
        messengerKey: messengerKey,
      ),
    );
    await _pumpUntil(
      tester,
      () => find.byType(QrPickerPage).evaluate().isNotEmpty,
    );

    expect(find.byType(QrPickerPage), findsOneWidget);
    expect(find.text('https://example.test/one'), findsOneWidget);
    expect(find.text('https://example.test/two'), findsOneWidget);
    expect(channel.discardedPaths, ['/cache/share/b.png']);
  });

  testWidgets('decoding throws and file is still discarded', (tester) async {
    final channel = FakeShareChannel(
      initialShare: const ShareImage(
        path: '/cache/share/c.png',
        mime: 'image/png',
      ),
    );
    addTearDown(channel.dispose);
    final decoder = _FakeQrDecoder(throwOnAnalyze: true);
    final messengerKey = GlobalKey<ScaffoldMessengerState>();

    await tester.pumpWidget(
      _buildTestApp(
        db: db,
        channel: channel,
        decoder: decoder,
        messengerKey: messengerKey,
      ),
    );
    await _pumpUntil(
      tester,
      () => find
          .text(AppMessages.textFor(AppMessages.eShareUnreadable))
          .evaluate()
          .isNotEmpty,
    );

    expect(
      find.text(AppMessages.textFor(AppMessages.eShareUnreadable)),
      findsOneWidget,
    );
    expect(channel.discardedPaths, ['/cache/share/c.png']);
  });

  test('duplicates count once in dedupeQrCandidates', () {
    final deduped = dedupeQrCandidates([
      'https://example.test/a',
      'https://example.test/a',
      'https://example.test/b',
    ]);
    expect(deduped, ['https://example.test/a', 'https://example.test/b']);
  });

  test('sanitizeQrPreviewText strips control, bidi, and zero-width chars', () {
    final raw = 'a\u061Cb\u200Bc\u200Cd\u200De\u2060f\uFEFFg\u202Eh\x00i';
    expect(sanitizeQrPreviewText(raw), 'a b c d e f g h i');
  });

  testWidgets('check throws shows snackbar without crashing', (tester) async {
    final channel = FakeShareChannel(
      initialShare: const ShareText(
        text: 'https://example.test/fail',
        truncated: false,
      ),
    );
    addTearDown(channel.dispose);
    final decoder = _FakeQrDecoder();
    final messengerKey = GlobalKey<ScaffoldMessengerState>();

    await tester.pumpWidget(
      _buildTestApp(
        db: db,
        channel: channel,
        decoder: decoder,
        messengerKey: messengerKey,
        throwOnCheck: true,
      ),
    );
    await _pumpUntil(
      tester,
      () => find
          .text(AppMessages.textFor(AppMessages.eShareCheckFailed))
          .evaluate()
          .isNotEmpty,
    );

    expect(
      find.text(AppMessages.textFor(AppMessages.eShareCheckFailed)),
      findsOneWidget,
    );
  });

  testWidgets('stream delivered before getInitialShare ignores initial', (
    tester,
  ) async {
    final completer = Completer<SharePayload?>();
    final channel = FakeShareChannel(initialCompleter: completer);
    addTearDown(channel.dispose);
    final decoder = _FakeQrDecoder();
    final messengerKey = GlobalKey<ScaffoldMessengerState>();

    await tester.pumpWidget(
      _buildTestApp(
        db: db,
        channel: channel,
        decoder: decoder,
        messengerKey: messengerKey,
      ),
    );
    await tester.pump();

    channel.emit(const ShareError(ShareErrorCode.tooLarge));
    await tester.pump();

    completer.complete(const ShareError(ShareErrorCode.unsupportedMime));
    await _pumpUntil(
      tester,
      () => find
          .text(AppMessages.textFor(AppMessages.eShareTooLarge))
          .evaluate()
          .isNotEmpty,
    );

    expect(
      find.text(AppMessages.textFor(AppMessages.eShareTooLarge)),
      findsOneWidget,
    );
    expect(
      find.text(AppMessages.textFor(AppMessages.eShareUnsupportedMime)),
      findsNothing,
    );
  });

  testWidgets('one code goes straight to verdict with share_image source', (
    tester,
  ) async {
    final channel = FakeShareChannel(
      initialShare: const ShareImage(
        path: '/tmp/cache/share/one.png',
        mime: 'image/png',
      ),
    );
    addTearDown(channel.dispose);
    final decoder = _FakeQrDecoder(codes: ['https://example.com/one']);
    final messengerKey = GlobalKey<ScaffoldMessengerState>();

    await tester.pumpWidget(
      _buildTestApp(
        db: db,
        channel: channel,
        decoder: decoder,
        messengerKey: messengerKey,
      ),
    );
    await _pumpUntil(tester, () => find.text('Verdict').evaluate().isNotEmpty);

    expect(find.byType(QrPickerPage), findsNothing);
    final entries = await tester.runAsync(() => db.select(db.checks).get());
    expect(entries, hasLength(1));
    expect(entries!.single.source, 'share_image');
    expect(channel.discardedPaths, ['/tmp/cache/share/one.png']);
  });

  testWidgets('5000 char code shows truncated sentence on verdict page', (
    tester,
  ) async {
    final longCode = 'https://example.com/${'a' * 5000}';
    final channel = FakeShareChannel(
      initialShare: const ShareImage(
        path: '/tmp/cache/share/long.png',
        mime: 'image/png',
      ),
    );
    addTearDown(channel.dispose);
    final decoder = _FakeQrDecoder(codes: [longCode]);
    final messengerKey = GlobalKey<ScaffoldMessengerState>();

    await tester.pumpWidget(
      _buildTestApp(
        db: db,
        channel: channel,
        decoder: decoder,
        messengerKey: messengerKey,
      ),
    );
    await _pumpUntil(
      tester,
      () => find.textContaining('truncated').evaluate().isNotEmpty,
    );

    expect(find.textContaining('truncated'), findsOneWidget);
    expect(channel.discardedPaths, ['/tmp/cache/share/long.png']);
  });
}
