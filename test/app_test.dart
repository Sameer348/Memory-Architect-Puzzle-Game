import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memory_architect/app/app.dart';
import 'package:memory_architect/models/object_model.dart';
import 'package:memory_architect/models/player_progress.dart';
import 'package:memory_architect/services/local_storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> boot(WidgetTester t) async {
  await t.pumpWidget(const MemoryArchitectApp(initAudio: false, splashTime: Duration(milliseconds: 10)));
  for (var i = 0; i < 30 && find.text('Daily Challenge').evaluate().isEmpty; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('play level 1 end to end: observe, build, evaluate, save', (t) async {
    await t.binding.setSurfaceSize(const Size(400, 860));
    await boot(t);
    expect(find.text('Memory Architect'), findsWidgets);
    await t.tap(find.textContaining('PLAY'));
    for (var i = 0; i < 20 && find.text('Start observing').evaluate().isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pump(const Duration(milliseconds: 100));
    }
    await t.tap(find.text('Start observing'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('OBSERVE'), findsOneWidget);
    await t.tap(find.text("I'm ready"));
    await t.pump(const Duration(milliseconds: 1300));
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('Pick, then tap'), findsOneWidget);
    // Choose the bed from the tray, then submit an incomplete build.
    await t.tap(find.text('Bed'));
    await t.pump(const Duration(milliseconds: 200));
    await t.tap(find.text('Done'));
    await t.pump(const Duration(milliseconds: 2500));
    expect(find.text('Not quite…'), findsOneWidget);
    expect(find.text('Your build'), findsOneWidget);
    await t.tap(find.text('Original'));
    await t.pump(const Duration(milliseconds: 300));
    expect(LocalStorageService.instance.progress.completed, 0);
  });

  testWidgets('hint sheet fits a small 360x640 phone', (t) async {
    await t.binding.setSurfaceSize(const Size(360, 640));
    await boot(t);
    await t.tap(find.textContaining('PLAY'));
    for (var i = 0; i < 20 && find.text('Start observing').evaluate().isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pump(const Duration(milliseconds: 100));
    }
    await t.tap(find.text('Start observing'));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.text("I'm ready"));
    await t.pump(const Duration(milliseconds: 1300));
    await t.tap(find.byTooltip('Hints'));
    await t.pump(const Duration(milliseconds: 600));
    // An overflow would already have failed the test; the last option must also be reachable.
    await t.ensureVisible(find.text('Reveal colours'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Reveal colours').hitTestable(), findsOneWidget);
  });

  testWidgets('every menu screen opens', (t) async {
    await t.binding.setSurfaceSize(const Size(400, 860));
    await boot(t);
    Future<void> visit(String label, String expectText) async {
      await t.tap(find.text(label).first);
      await t.pump(const Duration(milliseconds: 500));
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text(expectText), findsWidgets, reason: label);
      await t.tap(find.byTooltip('Back').first);
      await t.pump(const Duration(milliseconds: 500));
    }

    await visit('Worlds', 'Miniature Homes');
    await visit('Free Build', 'New design');
    await visit('Trophies', 'First Blueprint');
    await visit('Credits', 'Thank you for playing!');
    await t.pump(const Duration(milliseconds: 500));
    await t.tap(find.byTooltip('Settings'));
    await t.pump(const Duration(milliseconds: 600));
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text('Mute all sound'), findsOneWidget);
    expect(find.text('Reduce motion', skipOffstage: false), findsOneWidget);
  });

  test('progress survives a save/load round trip', () async {
    SharedPreferences.setMockInitialValues({});
    final s = LocalStorageService.instance;
    await s.load();
    await s.recordLevel(1, 3, 100, 40);
    await s.recordDaily('2026-12-19', 90, true);
    await s.saveCreation(
      Creation(
        id: 'a',
        name: 'Hut',
        cols: 5,
        rows: 5,
        world: 1,
        pieces: const [Piece(x: 1, y: 2, kind: ObjKind.tree, color: 4)],
      ),
    );
    await s.load();
    expect(s.progress.records[1]!.stars, 3);
    expect(s.progress.coins, 65);
    expect(s.progress.hints, 5);
    expect(s.creations.single.pieces.single.kind, ObjKind.tree);
    expect(s.progress.dailyStreak(DateTime(2026, 12, 19)), 1);
  });
}
