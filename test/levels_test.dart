import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:memory_architect/game/levels/level_generator.dart';
import 'package:memory_architect/game/systems/evaluation_system.dart';
import 'package:memory_architect/models/level_model.dart';

List<Level> all() => [
  for (var w = 1; w <= 5; w++)
    for (final j in jsonDecode(File('assets/levels/world$w.json').readAsStringSync()) as List) Level.fromJson(j as Map<String, dynamic>),
];

void main() {
  test('assets match the generator (run tool/generate_levels.dart after edits)', () {
    final levels = all();
    expect(levels.length, 100);
    for (final l in levels) {
      final g = generateLevel(l.world, (l.id - 1) % 20 + 1);
      expect(jsonEncode(l.toJson()), jsonEncode(g.toJson()), reason: 'level ${l.id}');
    }
  });

  test('every level is valid and solvable with its own tray', () {
    for (final l in all()) {
      final cells = <int>{};
      expect(l.pieces, isNotEmpty, reason: 'level ${l.id}');
      for (final p in l.pieces) {
        expect(p.x >= 0 && p.y >= 0 && p.x < l.cols && p.y < l.rows, isTrue, reason: 'bounds ${l.id}');
        expect(cells.add(p.y * l.cols + p.x), isTrue, reason: 'overlap ${l.id}');
        expect(l.tray, contains(p.kind), reason: 'tray ${l.id}');
      }
      if (l.mode == GameMode.room) expect(l.isRoom, isTrue);
      expect(l.preview, greaterThanOrEqualTo(4));
      // Rebuilding the reference exactly must earn three stars.
      final e = evaluate(l, l.pieces, wall: l.wall, floor: l.floor);
      expect(e.stars, 3, reason: 'level ${l.id}');
      expect(e.percent, 100);
    }
  });

  test('100 genuinely different layouts and unique names', () {
    final levels = all();
    final layouts = {for (final l in levels) l.pieces.map((p) => '${p.x},${p.y},${p.kind.name}').join('|')};
    expect(layouts.length, 100);
    expect({for (final l in levels) l.name}.length, 100);
  });

  test('difficulty grows: later worlds have more pieces', () {
    final levels = all();
    double avg(int w) => levels.where((l) => l.world == w).map((l) => l.pieces.length).reduce((a, b) => a + b) / 20;
    for (var w = 1; w < 5; w++) {
      expect(avg(w + 1), greaterThan(avg(w)));
    }
  });

  test('daily challenge is stable per date and differs across dates', () {
    final a = dailyLevel(DateTime(2026, 12, 19));
    expect(jsonEncode(a.toJson()), jsonEncode(dailyLevel(DateTime(2026, 12, 19)).toJson()));
    expect(jsonEncode(a.toJson()), isNot(jsonEncode(dailyLevel(DateTime(2026, 12, 20)).toJson())));
    expect(evaluate(a, a.pieces).stars, 3);
  });
}
