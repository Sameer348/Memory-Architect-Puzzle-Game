import 'dart:convert';

import 'package:flutter/services.dart';

import '../../models/level_model.dart';

/// Loads the 100 campaign levels from assets/levels/*.json.
class LevelLoader {
  LevelLoader._();
  static final LevelLoader instance = LevelLoader._();

  static const perWorld = 20;
  static const worlds = 5;
  static const total = perWorld * worlds;

  final Map<int, List<Level>> _cache = {};

  Future<List<Level>> world(int w, {AssetBundle? bundle}) async {
    final hit = _cache[w];
    if (hit != null) return hit;
    // cache:false — rootBundle's own cache hangs repeated widget tests.
    final raw = await (bundle ?? rootBundle).loadString('assets/levels/world$w.json', cache: false);
    final list = [for (final j in jsonDecode(raw) as List) Level.fromJson(j as Map<String, dynamic>)];
    return _cache[w] = list;
  }

  Future<Level> level(int id) async {
    final w = (id - 1) ~/ perWorld + 1;
    return (await world(w))[(id - 1) % perWorld];
  }
}
