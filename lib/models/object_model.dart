import 'package:flutter/material.dart';

enum ObjCategory { architecture, furniture, decoration, environment }

/// Every buildable object. Art is drawn in code by game/components/object_art.dart.
enum ObjKind {
  // Architecture
  wall('Wall', ObjCategory.architecture, Icons.view_agenda_rounded, 4, 1),
  door('Door', ObjCategory.architecture, Icons.door_front_door_rounded, 4, 1),
  window('Window', ObjCategory.architecture, Icons.window_rounded, 4, 1),
  roof('Roof', ObjCategory.architecture, Icons.roofing_rounded, 2, 1),
  stairs('Stairs', ObjCategory.architecture, Icons.stairs_rounded, 4, 4),
  floor('Floor', ObjCategory.architecture, Icons.grid_view_rounded, 1, 1),
  column('Column', ObjCategory.architecture, Icons.view_column_rounded, 1, 2),
  bridge('Bridge', ObjCategory.architecture, Icons.panorama_horizontal_rounded, 2, 3),
  balcony('Balcony', ObjCategory.architecture, Icons.balcony_rounded, 4, 4),
  // Furniture
  bed('Bed', ObjCategory.furniture, Icons.bed_rounded, 4, 1),
  sofa('Sofa', ObjCategory.furniture, Icons.weekend_rounded, 4, 1),
  chair('Chair', ObjCategory.furniture, Icons.chair_rounded, 4, 1),
  table('Table', ObjCategory.furniture, Icons.table_restaurant_rounded, 1, 1),
  cabinet('Cabinet', ObjCategory.furniture, Icons.kitchen_rounded, 4, 2),
  lamp('Lamp', ObjCategory.furniture, Icons.light_rounded, 1, 1),
  shelf('Shelf', ObjCategory.furniture, Icons.shelves, 4, 2),
  rug('Rug', ObjCategory.furniture, Icons.crop_square_rounded, 1, 1),
  // Decoration
  plant('Plant', ObjCategory.decoration, Icons.local_florist_rounded, 1, 1),
  flower('Flowers', ObjCategory.decoration, Icons.filter_vintage_rounded, 1, 2),
  painting('Painting', ObjCategory.decoration, Icons.image_rounded, 4, 2),
  clock('Clock', ObjCategory.decoration, Icons.schedule_rounded, 4, 2),
  vase('Vase', ObjCategory.decoration, Icons.emoji_food_beverage_rounded, 1, 3),
  fountain('Fountain', ObjCategory.decoration, Icons.water_drop_rounded, 1, 4),
  // Environment
  tree('Tree', ObjCategory.environment, Icons.park_rounded, 1, 2),
  bush('Bush', ObjCategory.environment, Icons.grass_rounded, 1, 2),
  rock('Rock', ObjCategory.environment, Icons.landscape_rounded, 1, 3),
  water('Water', ObjCategory.environment, Icons.waves_rounded, 1, 3),
  path('Path', ObjCategory.environment, Icons.route_rounded, 1, 2),
  fence('Fence', ObjCategory.environment, Icons.fence_rounded, 4, 2),
  cloud('Cloud', ObjCategory.environment, Icons.cloud_rounded, 1, 3);

  const ObjKind(this.label, this.category, this.icon, this.rotPeriod, this.world);
  final String label;
  final ObjCategory category;
  final IconData icon;

  /// Quarter turns after which the art looks the same: 1 = any side, 2 = half turn.
  final int rotPeriod;
  bool get rotatable => rotPeriod > 1;
  bool sameRot(int a, int b) => a % rotPeriod == b % rotPeriod;

  /// World in which this object first appears; unlocks for Free Build there.
  final int world;

  /// Coins to unlock early in Free Build.
  int get unlockCost => world * 40;

  static ObjKind byName(String n) => ObjKind.values.firstWhere((k) => k.name == n);
}

/// The seven paint colours. Index into this list is what levels store.
abstract final class Palette {
  static const colors = [
    Color(0xFFF6E7CB), // warm cream
    Color(0xFF8EC5FF), // soft blue
    Color(0xFFB9A3F0), // lavender
    Color(0xFFFF8F7A), // coral
    Color(0xFF8FE0B8), // mint
    Color(0xFFFFCF5C), // golden yellow
    Color(0xFF34407A), // deep navy
  ];
  static const names = ['Cream', 'Sky', 'Lavender', 'Coral', 'Mint', 'Gold', 'Navy'];
  static int get count => colors.length;
}

/// One object on the grid. [id] only tracks animations; equality ignores it.
@immutable
class Piece {
  const Piece({required this.x, required this.y, required this.kind, required this.color, this.rot = 0, this.stage = 0, this.id = 0, this.locked = false});

  final int x, y;
  final ObjKind kind;
  final int color;
  final int rot;

  /// Multi-stage levels reveal stage 0 first, then stage 1.
  final int stage;
  final int id;

  /// Pre-placed shape the player cannot move or delete (Color Memory, hints).
  final bool locked;

  Piece copyWith({int? x, int? y, ObjKind? kind, int? color, int? rot, int? id, bool? locked}) => Piece(
    x: x ?? this.x,
    y: y ?? this.y,
    kind: kind ?? this.kind,
    color: color ?? this.color,
    rot: rot ?? this.rot,
    stage: stage,
    id: id ?? this.id,
    locked: locked ?? this.locked,
  );

  Map<String, dynamic> toJson() => {'x': x, 'y': y, 'k': kind.name, 'c': color, if (rot != 0) 'r': rot, if (stage != 0) 's': stage};

  factory Piece.fromJson(Map<String, dynamic> j) => Piece(
    x: j['x'] as int,
    y: j['y'] as int,
    kind: ObjKind.byName(j['k'] as String),
    color: (j['c'] as int).clamp(0, Palette.count - 1),
    rot: ((j['r'] as int?) ?? 0) % 4,
    stage: (j['s'] as int?) ?? 0,
  );

  @override
  bool operator ==(Object other) => other is Piece && other.x == x && other.y == y && other.kind == kind && other.color == color && other.rot == rot;

  @override
  int get hashCode => Object.hash(x, y, kind, color, rot);
}
