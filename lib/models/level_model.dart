import 'object_model.dart';

enum GameMode {
  classic('Classic Memory', 'Observe, then rebuild it from memory.'),
  speed('Speed Architect', 'Rebuild it before the timer runs out.'),
  perfect('Perfect Blueprint', 'Only a near-perfect copy earns stars.'),
  color('Color Memory', 'Shapes stay put. Remember every colour.'),
  room('Room Designer', 'Furniture, wall and floor colours all count.'),
  free('Free Build', 'Build anything. No timer, no score.');

  const GameMode(this.title, this.blurb);
  final String title;
  final String blurb;
}

/// One puzzle: a grid, the reference pieces and the rules for this level.
class Level {
  const Level({
    required this.id,
    required this.world,
    required this.name,
    required this.mode,
    required this.cols,
    required this.rows,
    required this.preview,
    required this.pieces,
    required this.tray,
    this.time = 0,
    this.wall,
    this.floor,
    this.tutorial,
  });

  /// 1..100 for campaign levels; 0 for the daily challenge.
  final int id;
  final int world;
  final String name;
  final GameMode mode;
  final int cols, rows;

  /// Seconds to observe each stage.
  final int preview;

  /// Build time limit in seconds, 0 for none.
  final int time;
  final List<Piece> pieces;

  /// Objects offered in Build Mode: every kind in [pieces] plus decoys.
  final List<ObjKind> tray;

  /// Room Designer: wall and floor paint (palette index).
  final int? wall, floor;

  /// Tutorial step shown on this level (levels 1-5).
  final int? tutorial;

  int get stages => pieces.isEmpty ? 1 : pieces.map((p) => p.stage).reduce((a, b) => a > b ? a : b) + 1;
  bool get isRoom => wall != null && floor != null;

  Map<String, dynamic> toJson() => {
    'id': id,
    'world': world,
    'name': name,
    'mode': mode.name,
    'cols': cols,
    'rows': rows,
    'preview': preview,
    if (time > 0) 'time': time,
    if (wall != null) 'wall': wall,
    if (floor != null) 'floor': floor,
    if (tutorial != null) 'tutorial': tutorial,
    'tray': [for (final k in tray) k.name],
    'pieces': [for (final p in pieces) p.toJson()],
  };

  factory Level.fromJson(Map<String, dynamic> j) => Level(
    id: j['id'] as int,
    world: j['world'] as int,
    name: j['name'] as String,
    mode: GameMode.values.byName(j['mode'] as String),
    cols: j['cols'] as int,
    rows: j['rows'] as int,
    preview: j['preview'] as int,
    time: (j['time'] as int?) ?? 0,
    wall: j['wall'] as int?,
    floor: j['floor'] as int?,
    tutorial: j['tutorial'] as int?,
    tray: [for (final n in j['tray'] as List) ObjKind.byName(n as String)],
    pieces: [for (final p in j['pieces'] as List) Piece.fromJson(p as Map<String, dynamic>)],
  );
}

class WorldInfo {
  const WorldInfo(this.number, this.name, this.tagline);
  final int number;
  final String name;
  final String tagline;

  static const all = [
    WorldInfo(1, 'Miniature Homes', 'Cosy rooms and tiny cottages'),
    WorldInfo(2, 'Colorful City', 'Streets, shops and rooftops'),
    WorldInfo(3, 'Fantasy Islands', 'Floating isles and bridges'),
    WorldInfo(4, 'Grand Architecture', 'Halls, gardens and colonnades'),
    WorldInfo(5, 'Master Architect', 'Multi-stage masterpieces'),
  ];
}
