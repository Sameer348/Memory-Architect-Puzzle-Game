// Writes assets/levels/world1..5.json from the level generator.
// Run: flutter test tool/generate_levels.dart  (needs Flutter: models use dart:ui)
import 'dart:convert';
import 'dart:io';

import 'package:memory_architect/game/levels/level_generator.dart';

void main() {
  const enc = JsonEncoder.withIndent(' ');
  for (var w = 1; w <= 5; w++) {
    final levels = [for (var i = 1; i <= 20; i++) generateLevel(w, i).toJson()];
    File('assets/levels/world$w.json').writeAsStringSync(enc.convert(levels));
  }
  stdout.writeln('Wrote 100 levels.');
}
