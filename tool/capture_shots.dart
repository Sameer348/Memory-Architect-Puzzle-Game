// Captures the real app screens at store resolutions, with real fonts, into
// store/raw/<device>/. Captions are added by tool/make_store_art.py.
// Run: flutter test tool/capture_shots.dart
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flame/game.dart';
import 'package:memory_architect/app/app.dart';
import 'package:memory_architect/game/memory_architect_game.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// name, logical size, pixel ratio.
const devices = [
  ('iphone', Size(440, 956), 3.0),
  ('ipad', Size(1032, 1376), 2.0),
  ('android_phone', Size(360, 640), 3.0),
  ('android_tablet', Size(800, 1280), 2.0),
];

final _flutterRoot = File(Platform.resolvedExecutable).parent.parent.parent.parent.parent.parent.path;

Future<void> _fonts() async {
  final dir = '$_flutterRoot/bin/cache/artifacts/material_fonts';
  final roboto = FontLoader('Roboto');
  for (final w in ['Regular', 'Medium', 'Bold', 'Black']) {
    roboto.addFont(Future.value(ByteData.sublistView(File('$dir/Roboto-$w.ttf').readAsBytesSync())));
  }
  await roboto.load();
  final icons = FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(File('$dir/MaterialIcons-Regular.otf').readAsBytesSync())));
  await icons.load();
}

String _seed() {
  final rec = {for (var i = 1; i <= 45; i++) '$i': [i % 4 == 0 ? 2 : 3, i % 3 == 0 ? 100 : 88 + i % 10]};
  return jsonEncode({'records': rec, 'coins': 860, 'hints': 12, 'bought': <String>[], 'daily': {'2026-12-17': 92, '2026-12-18': 100}});
}

const _creation =
    '[{"id":"1","name":"Lakeside Cottage","cols":6,"rows":6,"world":3,"pieces":['
    '{"x":0,"y":0,"k":"wall","c":0},{"x":1,"y":0,"k":"window","c":0},{"x":2,"y":0,"k":"wall","c":0},'
    '{"x":0,"y":1,"k":"door","c":3,"r":3},{"x":0,"y":2,"k":"wall","c":0,"r":3},{"x":1,"y":1,"k":"bed","c":2},'
    '{"x":2,"y":1,"k":"lamp","c":5},{"x":1,"y":2,"k":"rug","c":3},{"x":3,"y":0,"k":"roof","c":1,"r":1},'
    '{"x":4,"y":0,"k":"tree","c":4},{"x":5,"y":1,"k":"tree","c":2},{"x":4,"y":3,"k":"water","c":1},'
    '{"x":5,"y":3,"k":"water","c":1},{"x":4,"y":4,"k":"water","c":1},{"x":5,"y":4,"k":"water","c":1},'
    '{"x":3,"y":3,"k":"bridge","c":3,"r":1},{"x":2,"y":4,"k":"flower","c":5},{"x":1,"y":5,"k":"bush","c":4},'
    '{"x":3,"y":5,"k":"rock","c":2},{"x":0,"y":4,"k":"fence","c":0,"r":2},{"x":5,"y":5,"k":"cloud","c":0},'
    '{"x":2,"y":2,"k":"chair","c":4,"r":2},{"x":3,"y":2,"k":"path","c":0},{"x":2,"y":3,"k":"path","c":0}]}]';

void main() {
  for (final (name, size, dpr) in devices) {
    testWidgets('capture $name', (t) async {
      await t.runAsync(_fonts);
      // ignore: invalid_use_of_visible_for_testing_member (this tool runs under flutter test)
      SharedPreferences.setMockInitialValues({'flutter.progress_v1': _seed(), 'flutter.creations_v1': _creation, 'flutter.muted': true});
      t.view.physicalSize = size * dpr;
      t.view.devicePixelRatio = dpr;
      addTearDown(t.view.reset);
      final key = GlobalKey();
      await t.pumpWidget(RepaintBoundary(key: key, child: const MemoryArchitectApp(initAudio: false, splashTime: Duration(milliseconds: 10))));
      Future<void> settle([int ms = 600]) async {
        for (var i = 0; i < ms ~/ 100; i++) {
          await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 15)));
          await t.pump(const Duration(milliseconds: 100));
        }
      }

      Future<void> shot(String file) async {
        final b = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await t.runAsync(() async {
          final img = await b.toImage(pixelRatio: dpr);
          final data = await img.toByteData(format: ui.ImageByteFormat.png);
          Directory('store/raw/$name').createSync(recursive: true);
          File('store/raw/$name/$file.png').writeAsBytesSync(data!.buffer.asUint8List());
        });
      }

      Future<void> tapText(String s) async {
        await t.tap(find.text(s).first);
        await settle();
      }

      await settle(1500);
      await shot('01_home');

      // Room Designer observe: world 1, level 12.
      await tapText('Worlds');
      await settle();
      await shot('06_worlds');
      await tapText('Miniature Homes');
      await settle();
      await shot('07_levels');
      await tapText('12');
      await tapText('Start observing');
      await settle(2500);
      await shot('03_room');
      await t.tap(find.byTooltip('Pause'));
      await settle();
      await tapText('Quit level');

      // Observe and build: world 3, level 46 (River Crossing).
      await t.tap(find.byTooltip('Back').first);
      await settle();
      await tapText('Fantasy Islands');
      await settle();
      await tapText('6');
      await tapText('Start observing');
      await settle(2500);
      await shot('02_observe');
      await tapText("I'm ready");
      await settle(1500);
      for (var i = 0; i < 4; i++) {
        await t.tap(find.byTooltip('Hints'));
        await settle(400);
        await tapText('Reveal an object');
        await settle(300);
      }
      await tapText('Bridge');
      final board = t.getRect(find.byType(GameWidget<MemoryArchitectGame>));
      await t.tapAt(board.center);
      await settle(900);
      await shot('04_build');
      await t.tap(find.byTooltip('Pause'));
      await settle();
      await tapText('Quit level');

      // A perfect result: level 1, rebuilt with free tutorial hints.
      await t.tap(find.byTooltip('Back').first);
      await settle();
      await tapText('Miniature Homes');
      await settle();
      await tapText('1');
      await tapText('Start observing');
      await tapText("I'm ready");
      await settle(1500);
      for (var i = 0; i < 3; i++) {
        await t.tap(find.byTooltip('Hints'));
        await settle(400);
        await tapText('Reveal an object');
        await settle(300);
      }
      await tapText('Done');
      await settle(1800);
      await shot('05_result');
      await t.tap(find.byTooltip('Close'));
      await settle();

      // Free Build with a saved design.
      await t.tap(find.byTooltip('Back').first);
      await settle();
      await t.tap(find.byTooltip('Back').first);
      await settle();
      await tapText('Free Build');
      await settle();
      await tapText('Lakeside Cottage');
      await settle(1200);
      await shot('08_free_build');
    });
  }
}
