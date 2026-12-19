import 'dart:math';

import '../../models/level_model.dart';
import '../../models/object_model.dart';

// Palette indices, named for readability.
const _cream = 0, _blue = 1, _lav = 2, _coral = 3, _mint = 4, _gold = 5, _navy = 6;

/// Rotation that puts a wall panel on a cell's far edge (see object_art).
const _north = 0, _east = 1, _south = 2, _west = 3;

/// Places pieces on a grid, never two on one cell.
class _B {
  _B(this.cols, this.rows, this.r, this.colors);
  final int cols, rows;
  final Random r;

  /// The colours this level may use, most important first.
  final List<int> colors;
  final Map<int, Piece> cells = {};
  int stage = 0;

  bool free(int x, int y) => x >= 0 && y >= 0 && x < cols && y < rows && !cells.containsKey(y * cols + x);

  bool put(int x, int y, ObjKind k, int c, [int rot = 0]) {
    if (!free(x, y)) return false;
    cells[y * cols + x] = Piece(x: x, y: y, kind: k, color: c, rot: rot % 4, stage: stage);
    return true;
  }

  int pick() => colors[r.nextInt(colors.length)];
  T one<T>(List<T> l) => l[r.nextInt(l.length)];
  int get count => cells.length;

  List<(int, int)> freeCells({bool Function(int x, int y)? where}) => [
    for (var y = 0; y < rows; y++)
      for (var x = 0; x < cols; x++)
        if (free(x, y) && (where == null || where(x, y))) (x, y),
  ];

  /// Fills random free cells with [kinds] until [target] pieces exist.
  void fill(int target, List<ObjKind> kinds, {bool Function(int x, int y)? where, int? color}) {
    final spots = freeCells(where: where)..shuffle(r);
    for (final (x, y) in spots) {
      if (count >= target) return;
      final k = one(kinds);
      put(x, y, k, color ?? pick(), k.rotatable ? r.nextInt(4) : 0);
    }
  }
}

typedef _Recipe = void Function(_B b, int target);

// ---------------------------------------------------------------- recipes

/// Room with walls as pieces along the two far edges.
void _walledRoom(_B b, int target, List<ObjKind> furniture) {
  final wallC = b.colors[0];
  final len = min(b.cols, 2 + target ~/ 3);
  for (var x = 0; x < len; x++) {
    final k = x == 1 && target > 5 ? ObjKind.window : ObjKind.wall;
    b.put(x, 0, k, wallC, _north);
  }
  for (var y = 1; y < min(b.rows, 1 + target ~/ 4); y++) {
    b.put(0, y, y == 2 ? ObjKind.door : ObjKind.wall, y == 2 ? b.colors.last : wallC, _west);
  }
  b.fill(target, furniture, where: (x, y) => x > 0 && y > 0);
}

/// Room Designer layout: wall-hung items on the back row, furniture inside.
void _furnishedRoom(_B b, int target, List<ObjKind> wallItems, List<ObjKind> furniture) {
  final back = (target / 3).ceil().clamp(1, b.cols);
  final xs = [for (var x = 0; x < b.cols; x++) x]..shuffle(b.r);
  for (final x in xs.take(back)) {
    b.put(x, 0, b.one(wallItems), b.pick(), _north);
  }
  // A centre-piece first so every room has an anchor.
  b.put(b.cols ~/ 2, b.rows ~/ 2, b.one([ObjKind.rug, ObjKind.table]), b.pick());
  b.fill(target, furniture, where: (x, y) => y > 0);
}

void _bedroom(_B b, int t) {
  b.put(1, 1, ObjKind.bed, b.colors[0], _north);
  b.put(0, 1, ObjKind.lamp, b.pick());
  _walledRoom(b, t, [ObjKind.cabinet, ObjKind.plant, ObjKind.rug, ObjKind.chair, ObjKind.shelf]);
}

void _living(_B b, int t) {
  b.put(1, b.rows - 2, ObjKind.sofa, b.colors[0], _south);
  b.put(1, b.rows - 3, ObjKind.table, b.pick());
  _walledRoom(b, t, [ObjKind.lamp, ObjKind.plant, ObjKind.rug, ObjKind.chair, ObjKind.painting]);
}

void _kitchen(_B b, int t) {
  final cx = b.cols ~/ 2, cy = b.rows ~/ 2;
  b.put(cx, cy, ObjKind.table, b.colors[0]);
  b.put(cx - 1, cy, ObjKind.chair, b.pick(), _east);
  b.put(cx + 1, cy, ObjKind.chair, b.pick(), _west);
  b.put(cx, cy + 1, ObjKind.chair, b.pick(), _north);
  b.put(1, 0, ObjKind.cabinet, b.pick(), _south);
  _walledRoom(b, t, [ObjKind.cabinet, ObjKind.vase, ObjKind.plant, ObjKind.shelf]);
}

void _cottage(_B b, int t) {
  // A two-wall cutaway cottage with a garden in front.
  final w = min(3, b.cols - 1), h = min(3, b.rows - 1);
  final c = b.colors[0];
  for (var x = 0; x < w; x++) {
    b.put(x, 0, x == 1 ? ObjKind.window : ObjKind.wall, c, _north);
  }
  for (var y = 1; y < h; y++) {
    b.put(0, y, y == 1 ? ObjKind.door : ObjKind.wall, y == 1 ? b.colors.last : c, _west);
  }
  b.put(w, 0, ObjKind.roof, b.pick(), b.r.nextInt(2));
  b.fill(t, [ObjKind.flower, ObjKind.bush, ObjKind.fence, ObjKind.path, ObjKind.plant], where: (x, y) => x >= w - 1 || y >= h - 1);
}

void _yard(_B b, int t) {
  for (var x = 0; x < b.cols; x += 1 + b.r.nextInt(2)) {
    b.put(x, b.rows - 1, ObjKind.fence, b.colors[0], _south);
  }
  b.put(b.cols ~/ 2, 1, ObjKind.tree, b.colors[1 % b.colors.length]);
  b.fill(t, [ObjKind.flower, ObjKind.bush, ObjKind.path, ObjKind.chair, ObjKind.plant]);
}

void _street(_B b, int t) {
  // A path running through the block with buildings on one side.
  final py = b.rows ~/ 2;
  for (var x = 0; x < b.cols; x++) {
    b.put(x, py, ObjKind.path, _cream);
  }
  final c = b.colors[0];
  for (var x = 0; x < b.cols; x++) {
    b.put(x, py - 2, b.one([ObjKind.wall, ObjKind.window, ObjKind.window, ObjKind.door]), b.pick(), _south);
    if (x.isEven) b.put(x, py - 1, ObjKind.lamp, c);
  }
  b.fill(t, [ObjKind.tree, ObjKind.bush, ObjKind.fence, ObjKind.flower], where: (x, y) => y > py);
}

void _plaza(_B b, int t) {
  final cx = b.cols ~/ 2, cy = b.rows ~/ 2;
  b.put(cx, cy, ObjKind.fountain, b.colors[0]);
  for (final (dx, dy) in [(-1, 0), (1, 0), (0, -1), (0, 1)]) {
    b.put(cx + dx, cy + dy, ObjKind.path, _cream);
  }
  for (final (dx, dy) in [(-1, -1), (1, -1), (-1, 1), (1, 1)]) {
    b.put(cx + dx, cy + dy, ObjKind.bush, b.colors[1 % b.colors.length]);
  }
  b.fill(t, [ObjKind.lamp, ObjKind.tree, ObjKind.chair, ObjKind.flower]);
}

void _rooftops(_B b, int t) {
  // Rows of market stalls (roof canopies) with tables beneath the awnings.
  for (var x = 0; x < b.cols; x += 2) {
    b.put(x, 0, ObjKind.roof, b.pick(), 0);
    b.put(x, 1, ObjKind.table, b.colors[0]);
  }
  for (var y = 0; y < b.rows; y++) {
    b.put(b.cols - 1, y, ObjKind.path, _cream);
  }
  b.fill(t, [ObjKind.chair, ObjKind.vase, ObjKind.lamp, ObjKind.flower, ObjKind.roof]);
}

void _park(_B b, int t) {
  for (var y = 0; y < b.rows; y++) {
    b.put(y.clamp(0, b.cols - 1), y, ObjKind.path, _cream);
  }
  b.put(0, b.rows - 1, ObjKind.water, _blue);
  b.put(1, b.rows - 1, ObjKind.water, _blue);
  b.fill(t, [ObjKind.tree, ObjKind.tree, ObjKind.bush, ObjKind.chair, ObjKind.lamp, ObjKind.flower]);
}

void _crossroads(_B b, int t) {
  final cx = b.r.nextInt(b.cols - 2) + 1, cy = b.r.nextInt(b.rows - 2) + 1;
  for (var x = 0; x < b.cols; x++) {
    b.put(x, cy, ObjKind.path, _cream);
  }
  for (var y = 0; y < b.rows; y++) {
    b.put(cx, y, ObjKind.path, _cream);
  }
  b.fill(t, [ObjKind.lamp, ObjKind.tree, ObjKind.column, ObjKind.fence, ObjKind.bush]);
}

void _twinIsles(_B b, int t) {
  // A river splits the board; one bridge joins the halves.
  final rx = b.cols ~/ 2;
  final by = 1 + b.r.nextInt(b.rows - 2);
  for (var y = 0; y < b.rows; y++) {
    if (y == by) {
      b.put(rx, y, ObjKind.bridge, b.colors[0], 1);
    } else {
      b.put(rx, y, ObjKind.water, _blue);
    }
  }
  b.put(rx - 2, 1, ObjKind.tree, b.pick());
  b.put(rx + 1, b.rows - 2, ObjKind.roof, b.pick());
  b.fill(t, [ObjKind.rock, ObjKind.flower, ObjKind.tree, ObjKind.bush, ObjKind.cloud]);
}

void _lagoon(_B b, int t) {
  final cx = b.cols ~/ 2, cy = b.rows ~/ 2;
  for (final (dx, dy) in [(0, 0), (-1, 0), (0, -1), (-1, -1)]) {
    b.put(cx + dx, cy + dy, ObjKind.water, _blue);
  }
  b.put(cx + 1, cy - 1, ObjKind.bridge, b.colors[0], 0);
  b.put(cx - 2, cy, ObjKind.rock, b.pick());
  b.fill(t, [ObjKind.flower, ObjKind.tree, ObjKind.rock, ObjKind.bush, ObjKind.lamp]);
}

void _skyGarden(_B b, int t) {
  for (var x = 0; x < b.cols; x += 2) {
    b.put(x, 0, ObjKind.cloud, _cream);
  }
  b.put(b.cols ~/ 2, b.rows ~/ 2, ObjKind.fountain, b.colors[0]);
  b.fill(t, [ObjKind.flower, ObjKind.flower, ObjKind.tree, ObjKind.vase, ObjKind.cloud, ObjKind.path]);
}

void _tower(_B b, int t) {
  // Stairs climb to a column-ringed tower top.
  final x0 = b.cols - 3, y0 = 1;
  for (final (dx, dy) in [(0, 0), (2, 0), (0, 2), (2, 2)]) {
    b.put(x0 + dx, y0 + dy, ObjKind.column, b.colors[0]);
  }
  b.put(x0 + 1, y0 + 1, ObjKind.roof, b.pick(), 0);
  b.put(x0 - 1, y0 + 1, ObjKind.stairs, b.pick(), _east);
  b.fill(t, [ObjKind.rock, ObjKind.cloud, ObjKind.flower, ObjKind.tree, ObjKind.lamp]);
}

void _terraces(_B b, int t) {
  for (var y = 0; y < b.rows; y += 2) {
    for (var x = 0; x < b.cols; x++) {
      if ((x + y) % 3 == 0) b.put(x, y, ObjKind.stairs, b.colors[0], _south);
    }
  }
  b.put(0, b.rows - 1, ObjKind.water, _blue);
  b.fill(t, [ObjKind.water, ObjKind.flower, ObjKind.bush, ObjKind.rock, ObjKind.tree]);
}

void _multiRoom(_B b, int t) {
  // A dividing wall with a doorway splits two rooms.
  final dx = b.cols ~/ 2;
  final doorY = 1 + b.r.nextInt(b.rows - 2);
  for (var y = 0; y < b.rows; y++) {
    b.put(dx, y, y == doorY ? ObjKind.door : ObjKind.wall, y == doorY ? b.colors.last : b.colors[0], _west);
  }
  for (var x = 0; x < b.cols; x++) {
    if (x != dx) b.put(x, 0, x.isOdd ? ObjKind.window : ObjKind.wall, b.colors[0], _north);
  }
  b.put(1, 2, ObjKind.bed, b.pick(), _north);
  b.put(dx + 2, 2, ObjKind.sofa, b.pick(), _south);
  b.fill(t, [ObjKind.lamp, ObjKind.table, ObjKind.chair, ObjKind.shelf, ObjKind.plant, ObjKind.rug, ObjKind.clock]);
}

void _colonnade(_B b, int t) {
  for (var y = 0; y < b.rows; y += 2) {
    b.put(0, y, ObjKind.column, b.colors[0]);
    b.put(b.cols - 1, y, ObjKind.column, b.colors[0]);
  }
  for (var y = 0; y < b.rows; y++) {
    b.put(b.cols ~/ 2, y, ObjKind.rug, b.colors[1 % b.colors.length]);
  }
  b.fill(t, [ObjKind.vase, ObjKind.painting, ObjKind.lamp, ObjKind.plant, ObjKind.clock]);
}

void _formalGarden(_B b, int t) {
  final cx = b.cols ~/ 2, cy = b.rows ~/ 2;
  b.put(cx, cy, ObjKind.fountain, b.colors[0]);
  for (var i = 0; i < b.cols; i++) {
    b.put(i, cy, ObjKind.path, _cream);
  }
  for (var i = 0; i < b.rows; i++) {
    b.put(cx, i, ObjKind.path, _cream);
  }
  final hedge = b.colors[1 % b.colors.length];
  // Mirror-image hedges: memorable symmetry.
  for (final (x, y) in [(1, 1), (b.cols - 2, 1), (1, b.rows - 2), (b.cols - 2, b.rows - 2)]) {
    b.put(x, y, ObjKind.bush, hedge);
  }
  b.fill(t, [ObjKind.flower, ObjKind.tree, ObjKind.lamp, ObjKind.vase, ObjKind.fence]);
}

void _hall(_B b, int t) {
  for (var x = 0; x < b.cols; x++) {
    b.put(x, 0, x.isEven ? ObjKind.painting : ObjKind.window, b.pick(), _north);
  }
  for (var y = 1; y < b.rows; y++) {
    b.put(0, y, y.isOdd ? ObjKind.column : ObjKind.clock, b.colors[0], _east);
  }
  b.put(b.cols ~/ 2, b.rows ~/ 2, ObjKind.rug, b.pick());
  b.fill(t, [ObjKind.sofa, ObjKind.chair, ObjKind.table, ObjKind.lamp, ObjKind.vase, ObjKind.plant]);
}

void _library(_B b, int t) {
  for (var x = 0; x < b.cols; x++) {
    b.put(x, 0, ObjKind.shelf, b.colors[x % 2 == 0 ? 0 : 1 % b.colors.length], _south);
  }
  for (var y = 2; y < b.rows; y += 2) {
    b.put(2, y, ObjKind.table, b.pick());
    b.put(1, y, ObjKind.chair, b.pick(), _east);
    b.put(3, y, ObjKind.lamp, b.pick());
  }
  b.fill(t, [ObjKind.shelf, ObjKind.plant, ObjKind.rug, ObjKind.clock]);
}

void _terrace(_B b, int t) {
  for (var x = 0; x < b.cols; x++) {
    b.put(x, b.rows - 1, ObjKind.balcony, b.colors[0], _south);
  }
  b.put(0, 0, ObjKind.stairs, b.pick(), _east);
  b.put(b.cols - 1, 0, ObjKind.roof, b.pick(), 1);
  b.fill(t, [ObjKind.chair, ObjKind.table, ObjKind.plant, ObjKind.flower, ObjKind.lamp, ObjKind.vase]);
}

/// Indoor recipe used for Room Designer levels in each world.
_Recipe _roomFor(int world) => switch (world) {
  1 => (b, t) => _furnishedRoom(b, t, [ObjKind.window, ObjKind.painting], [ObjKind.bed, ObjKind.lamp, ObjKind.plant, ObjKind.chair]),
  2 => (b, t) => _furnishedRoom(
    b,
    t,
    [ObjKind.window, ObjKind.shelf, ObjKind.painting],
    [ObjKind.table, ObjKind.chair, ObjKind.chair, ObjKind.vase, ObjKind.lamp],
  ),
  3 => (b, t) => _furnishedRoom(
    b,
    t,
    [ObjKind.window, ObjKind.painting, ObjKind.clock],
    [ObjKind.bed, ObjKind.flower, ObjKind.vase, ObjKind.plant, ObjKind.lamp],
  ),
  4 => (b, t) => _furnishedRoom(
    b,
    t,
    [ObjKind.painting, ObjKind.window, ObjKind.clock, ObjKind.shelf],
    [ObjKind.sofa, ObjKind.table, ObjKind.chair, ObjKind.lamp, ObjKind.vase, ObjKind.cabinet],
  ),
  _ => (b, t) => _furnishedRoom(
    b,
    t,
    [ObjKind.painting, ObjKind.window, ObjKind.clock, ObjKind.shelf],
    [ObjKind.bed, ObjKind.sofa, ObjKind.table, ObjKind.chair, ObjKind.cabinet, ObjKind.lamp, ObjKind.plant, ObjKind.rug],
  ),
};

const Map<int, List<_Recipe>> _recipes = {
  1: [_bedroom, _living, _kitchen, _cottage, _yard],
  2: [_street, _plaza, _rooftops, _park, _crossroads],
  3: [_twinIsles, _lagoon, _skyGarden, _tower, _terraces],
  4: [_multiRoom, _colonnade, _formalGarden, _hall, _library, _terrace],
};

const _names = {
  1: [
    'Cosy Bedroom',
    'Sunny Lounge',
    'Breakfast Nook',
    'Rose Cottage',
    'Back Garden',
    'Nap Corner',
    'Tea Room',
    'Little Kitchen',
    'Ivy Cottage',
    'Picket Yard',
    'Lamp-lit Den',
    'Reading Room',
    'Family Table',
    'Daisy Cottage',
    'Herb Garden',
    'Attic Hideaway',
    'Pastel Parlour',
    'Pantry Corner',
    'Fern Cottage',
    'Lantern Lawn',
  ],
  2: [
    'Main Street',
    'Fountain Plaza',
    'Market Stalls',
    'Pocket Park',
    'Corner Junction',
    'Bakery Row',
    'Lantern Square',
    'Awning Alley',
    'Pond Park',
    'Four Ways',
    'Harbour Lane',
    'Clocktower Plaza',
    'Flower Market',
    'Willow Park',
    'Grid Avenue',
    'Café Street',
    'Civic Square',
    'Night Market',
    'Duck Pond',
    'Uptown Cross',
  ],
  3: [
    'Twin Isles',
    'Moon Lagoon',
    'Sky Garden',
    'Wizard Spire',
    'Cascade Steps',
    'River Crossing',
    'Coral Lagoon',
    'Cloud Meadow',
    'Star Tower',
    'Misty Terraces',
    'Ferry Isles',
    'Lily Lagoon',
    'Floating Orchard',
    'Beacon Spire',
    'Waterfall Rise',
    'Drift Isles',
    'Mirror Lagoon',
    'Aurora Garden',
    'Crystal Spire',
    'Hanging Terraces',
  ],
  4: [
    'Twin Chambers',
    'Grand Colonnade',
    'Royal Garden',
    'Gallery Hall',
    'Old Library',
    'Sun Terrace',
    'Guest Wing',
    'Marble Arcade',
    'Rose Parterre',
    'Portrait Hall',
    'Reading Vault',
    'Balcony Walk',
    'East Wing',
    'Pillared Court',
    'Maze Garden',
    'Ballroom',
    'Scholar’s Study',
    'Belvedere',
    'West Suite',
    'Temple Walk',
  ],
  5: [
    'First Masterwork',
    'Palace Gardens',
    'Island Manor',
    'City Hall',
    'Sky Citadel',
    'Grand Hotel',
    'Riverside Villa',
    'Royal Library',
    'Harbour Palace',
    'Cloud Castle',
    'Museum Wing',
    'Summer Palace',
    'Floating Abbey',
    'Opera House',
    'Garden Estate',
    'Observatory',
    'Lagoon Retreat',
    'Crown Pavilion',
    'Archive Tower',
    'The Grand Design',
  ],
};

/// Mode for level i (1..20) of a world. Tutorial levels are all Classic.
GameMode modeFor(int world, int i) {
  if (world == 1 && i <= 5) return GameMode.classic;
  const pattern = [
    GameMode.classic,
    GameMode.room,
    GameMode.color,
    GameMode.speed,
    GameMode.classic,
    GameMode.perfect,
    GameMode.room,
    GameMode.classic,
    GameMode.color,
    GameMode.speed,
    GameMode.classic,
    GameMode.room,
    GameMode.perfect,
    GameMode.color,
    GameMode.classic,
    GameMode.speed,
    GameMode.room,
    GameMode.color,
    GameMode.classic,
    GameMode.perfect,
  ];
  return pattern[i - 1];
}

(int, int) _size(int world, int i) => switch (world) {
  1 => i <= 5 ? (4, 4) : (i <= 13 ? (5, 5) : (6, 5)),
  2 => i <= 10 ? (5, 5) : (6, 6),
  3 => (6, 6),
  4 => i <= 10 ? (6, 6) : (7, 7),
  _ => i <= 10 ? (7, 7) : (8, 8),
};

int _target(int world, int i) {
  if (world == 1 && i <= 5) return const [3, 3, 3, 4, 5][i - 1];
  final d = (i - 1) / 19;
  final (lo, hi) = switch (world) {
    1 => (5, 9),
    2 => (7, 11),
    3 => (8, 13),
    4 => (10, 15),
    _ => (12, 19),
  };
  return (lo + (hi - lo) * d).round();
}

/// Hand-written tutorial layouts, one mechanic each.
List<Piece> _tutorial(int i) => switch (i) {
  1 => const [
    Piece(x: 1, y: 1, kind: ObjKind.bed, color: _coral),
    Piece(x: 2, y: 1, kind: ObjKind.lamp, color: _gold),
    Piece(x: 1, y: 2, kind: ObjKind.plant, color: _mint),
  ],
  2 => const [
    Piece(x: 1, y: 2, kind: ObjKind.sofa, color: _blue, rot: _south),
    Piece(x: 1, y: 1, kind: ObjKind.table, color: _cream),
    Piece(x: 2, y: 1, kind: ObjKind.rug, color: _lav),
  ],
  3 => const [
    Piece(x: 1, y: 1, kind: ObjKind.table, color: _cream),
    Piece(x: 0, y: 1, kind: ObjKind.chair, color: _coral, rot: _east),
    Piece(x: 2, y: 1, kind: ObjKind.chair, color: _coral, rot: _west),
  ],
  4 => const [
    Piece(x: 1, y: 1, kind: ObjKind.bed, color: _lav),
    Piece(x: 2, y: 2, kind: ObjKind.plant, color: _mint),
    Piece(x: 0, y: 0, kind: ObjKind.painting, color: _gold),
    Piece(x: 3, y: 3, kind: ObjKind.rug, color: _coral),
  ],
  _ => const [
    Piece(x: 0, y: 0, kind: ObjKind.wall, color: _cream),
    Piece(x: 1, y: 0, kind: ObjKind.window, color: _cream),
    Piece(x: 0, y: 1, kind: ObjKind.door, color: _coral, rot: _west),
    Piece(x: 2, y: 2, kind: ObjKind.flower, color: _gold),
    Piece(x: 3, y: 0, kind: ObjKind.roof, color: _blue),
  ],
};

List<int> _colorsFor(Random r, int world) {
  final all = [_cream, _blue, _lav, _coral, _mint, _gold, _navy]..shuffle(r);
  return all.take(min(7, world + 2)).toList();
}

/// Builds one campaign level. Pure and deterministic.
Level generateLevel(int world, int i) {
  final id = (world - 1) * 20 + i;
  final mode = modeFor(world, i);
  final (cols, rows) = _size(world, i);
  final target = _target(world, i);
  final r = Random(id * 7919 + 17);
  final b = _B(cols, rows, r, _colorsFor(r, world));
  int? wall, floor;
  if (world == 1 && i <= 5) {
    for (final p in _tutorial(i)) {
      b.cells[p.y * cols + p.x] = p;
    }
  } else if (mode == GameMode.room) {
    _roomFor(world)(b, target);
    wall = b.pick();
    floor = b.colors.firstWhere((c) => c != wall);
  } else if (world == 5) {
    // Master levels: the structure is shown first, the furnishing second.
    final pool = [..._recipes[3]!, ..._recipes[4]!, ..._recipes[2]!];
    pool[(i * 3) % pool.length](b, (target * 0.55).round());
    // Two-stage memory only where the mode keeps a single preview simple.
    if (mode != GameMode.color && mode != GameMode.speed) b.stage = 1;
    b.fill(target, [ObjKind.lamp, ObjKind.flower, ObjKind.vase, ObjKind.plant, ObjKind.chair, ObjKind.bush, ObjKind.clock, ObjKind.cloud]);
  } else {
    final list = _recipes[world]!;
    list[(i - 1) % list.length](b, target);
  }
  // Recipes lay their core first; trim the excess so difficulty climbs smoothly.
  // Swapping two random objects for two others keeps same-recipe levels distinct.
  final keys = b.cells.keys.toList();
  var swaps = world == 1 && i <= 5 ? 0 : 2;
  if (swaps > 0) b.fill(b.count + swaps, [ObjKind.plant, ObjKind.flower, ObjKind.lamp, ObjKind.bush, ObjKind.vase, ObjKind.rock]);
  while (b.cells.length > target + 2 || (swaps-- > 0 && keys.length > 3)) {
    b.cells.remove(keys.removeAt(3 + r.nextInt(keys.length - 3)));
  }
  var pieces = b.cells.values.toList();
  // A second stage with one or two objects is a non-event: fold it into the first.
  if (pieces.where((p) => p.stage == 1).length < 3) {
    pieces = [for (final p in pieces) Piece(x: p.x, y: p.y, kind: p.kind, color: p.color, rot: p.rot)];
  }
  pieces.sort((a, c) => (a.y * cols + a.x).compareTo(c.y * cols + c.x));
  final preview = switch (mode) {
    GameMode.speed => max(4, (3 + pieces.length * 0.7).round() - world ~/ 2),
    GameMode.perfect => min(20, (6 + pieces.length * 0.9).round()),
    _ => min(18, (4 + pieces.length * 0.85).round() - (world - 1) ~/ 2),
  };
  return Level(
    id: id,
    world: world,
    name: _names[world]![i - 1],
    mode: mode,
    cols: cols,
    rows: rows,
    preview: preview,
    time: mode == GameMode.speed ? 15 + pieces.length * 6 : 0,
    pieces: pieces,
    tray: _tray(pieces, world, r),
    wall: wall,
    floor: floor,
    tutorial: world == 1 && i <= 5 ? i - 1 : null,
  );
}

/// Objects needed plus a few same-category decoys to keep memory honest.
List<ObjKind> _tray(List<Piece> pieces, int world, Random r) {
  final need = {for (final p in pieces) p.kind};
  final decoys = ObjKind.values.where((k) => !need.contains(k) && k.world <= world + 1 && need.any((n) => n.category == k.category)).toList()..shuffle(r);
  final set = {...need, ...decoys.take(world == 1 ? 1 : world)};
  return ObjKind.values.where(set.contains).toList();
}

/// Offline daily challenge: the same puzzle for everyone on a given date.
Level dailyLevel(DateTime day) {
  final seed = day.year * 10000 + day.month * 100 + day.day;
  final r = Random(seed);
  final world = 2 + r.nextInt(4);
  final i = 1 + r.nextInt(20);
  final base = generateLevel(world, i);
  final mode = [GameMode.classic, GameMode.speed, GameMode.color, GameMode.perfect][seed % 4];
  // Re-colour so the daily never matches the campaign level it came from.
  final shift = 1 + r.nextInt(Palette.count - 1);
  final pieces = [for (final p in base.pieces) Piece(x: p.x, y: p.y, kind: p.kind, color: (p.color + shift) % Palette.count, rot: p.rot)];
  return Level(
    id: 0,
    world: world,
    name: 'Daily ${day.day}/${day.month}',
    mode: mode,
    cols: base.cols,
    rows: base.rows,
    preview: base.preview,
    time: mode == GameMode.speed ? 15 + pieces.length * 6 : 0,
    pieces: pieces,
    tray: base.tray,
  );
}
