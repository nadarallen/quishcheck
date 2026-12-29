import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quishcheck/data/db/app_database.dart';
import 'package:quishcheck/data/providers.dart';
import 'package:quishcheck/main.dart';

AppDatabase _inMemoryDb() {
  return AppDatabase(
    DatabaseConnection(
      NativeDatabase.memory(),
      closeStreamsSynchronously: true,
    ),
  );
}

void main() {
  testWidgets('root AnnotatedRegion sets system bar icons for light and dark', (
    tester,
  ) async {
    final db = _inMemoryDb();
    addTearDown(db.close);

    tester.binding.platformDispatcher.platformBrightnessTestValue =
        Brightness.light;
    addTearDown(
      tester.binding.platformDispatcher.clearPlatformBrightnessTestValue,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: const QuishCheckApp(),
      ),
    );
    await tester.pumpAndSettle();

    final lightRegion = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
      find.byType(AnnotatedRegion<SystemUiOverlayStyle>).first,
    );
    expect(lightRegion.value.statusBarIconBrightness, Brightness.dark);
    expect(
      lightRegion.value.systemNavigationBarIconBrightness,
      Brightness.dark,
    );
    expect(lightRegion.value.systemNavigationBarContrastEnforced, isFalse);

    tester.binding.platformDispatcher.platformBrightnessTestValue =
        Brightness.dark;
    await tester.pumpAndSettle();

    final darkRegion = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
      find.byType(AnnotatedRegion<SystemUiOverlayStyle>).first,
    );
    expect(darkRegion.value.statusBarIconBrightness, Brightness.light);
    expect(
      darkRegion.value.systemNavigationBarIconBrightness,
      Brightness.light,
    );
    expect(darkRegion.value.systemNavigationBarContrastEnforced, isFalse);
  });
}
