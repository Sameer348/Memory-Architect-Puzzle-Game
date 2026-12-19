import 'object_model.dart';

class LevelRecord {
  const LevelRecord(this.stars, this.percent);
  final int stars;
  final int percent;
}

/// Everything the player has earned. Pure data, saved as JSON.
class PlayerProgress {
  static const maxHints = 99;
  static const total = 100;

  final Map<int, LevelRecord> records = {};
  int coins = 0;
  int hints = 3;
  final Set<String> boughtKinds = {};

  /// Daily challenge best percent by date key (yyyy-mm-dd).
  final Map<String, int> daily = {};

  PlayerProgress();

  bool isCompleted(int id) => records.containsKey(id);
  bool isUnlocked(int id) => id == 1 || isCompleted(id - 1);
  int get totalStars => records.values.fold(0, (a, r) => a + r.stars);
  int get completed => records.length;
  int get perfects => records.values.where((r) => r.percent == 100).length;

  int highestWorld(int perWorld) {
    var w = 1;
    for (var n = 2; n <= 5; n++) {
      if (isUnlocked((n - 1) * perWorld + 1)) w = n;
    }
    return w;
  }

  int worldStars(int w, int perWorld) => [for (var i = 1; i <= perWorld; i++) records[(w - 1) * perWorld + i]?.stars ?? 0].fold(0, (a, b) => a + b);

  int get nextLevel {
    for (var n = 1; n <= total; n++) {
      if (!isCompleted(n)) return n;
    }
    return total;
  }

  /// Keeps the best result. Returns true if a hint was earned (first 3★).
  bool recordLevel(int id, int stars, int percent, int coinsEarned) {
    if (stars <= 0) return false;
    final old = records[id];
    final firstThree = stars == 3 && (old == null || old.stars < 3);
    records[id] = LevelRecord(old == null || stars > old.stars ? stars : old.stars, old == null || percent > old.percent ? percent : old.percent);
    coins += coinsEarned;
    return firstThree;
  }

  /// Returns coins earned: 25 plus a hint for the first pass of the day.
  int recordDaily(String day, int percent, bool passed) {
    final old = daily[day];
    final first = passed && (old == null || old < 0);
    if (old == null || percent > old) daily[day] = passed ? percent : (old ?? -1);
    if (!first) return 0;
    coins += 25;
    hints = (hints + 1).clamp(0, maxHints);
    return 25;
  }

  /// Consecutive passed days ending today or yesterday.
  int dailyStreak(DateTime today) {
    var d = DateTime(today.year, today.month, today.day);
    if ((daily[dayKey(d)] ?? -1) < 0) d = d.subtract(const Duration(days: 1));
    var n = 0;
    while ((daily[dayKey(d)] ?? -1) >= 0) {
      n++;
      d = d.subtract(const Duration(days: 1));
    }
    return n;
  }

  static String dayKey(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Map<String, dynamic> toJson() => {
    'records': {
      for (final e in records.entries) '${e.key}': [e.value.stars, e.value.percent],
    },
    'coins': coins,
    'hints': hints,
    'bought': boughtKinds.toList(),
    'daily': daily,
  };

  factory PlayerProgress.fromJson(Map<String, dynamic> j) {
    final p = PlayerProgress();
    (j['records'] as Map<String, dynamic>? ?? {}).forEach((k, v) {
      final id = int.parse(k);
      final r = (v as List).cast<int>();
      if (id >= 1 && id <= total && r.length == 2) p.records[id] = LevelRecord(r[0].clamp(1, 3), r[1].clamp(0, 100));
    });
    p.coins = ((j['coins'] as int?) ?? 0).clamp(0, 1 << 30);
    p.hints = ((j['hints'] as int?) ?? 3).clamp(0, maxHints);
    final names = {for (final k in ObjKind.values) k.name};
    p.boughtKinds.addAll([for (final n in (j['bought'] as List? ?? const [])) n as String].where(names.contains));
    (j['daily'] as Map<String, dynamic>? ?? {}).forEach((k, v) => p.daily[k] = (v as int).clamp(-1, 100));
    return p;
  }
}

/// A saved Free Build design.
class Creation {
  Creation({required this.id, required this.name, required this.cols, required this.rows, required this.pieces, required this.world});
  final String id;
  final String name;
  final int cols, rows, world;
  final List<Piece> pieces;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'cols': cols,
    'rows': rows,
    'world': world,
    'pieces': [for (final p in pieces) p.toJson()],
  };

  factory Creation.fromJson(Map<String, dynamic> j) => Creation(
    id: j['id'] as String,
    name: j['name'] as String,
    cols: (j['cols'] as int).clamp(3, 10),
    rows: (j['rows'] as int).clamp(3, 10),
    world: ((j['world'] as int?) ?? 1).clamp(1, 5),
    pieces: [for (final p in j['pieces'] as List) Piece.fromJson(p as Map<String, dynamic>)],
  );
}

/// Milestones computed from progress, so nothing extra is stored.
class Achievement {
  const Achievement(this.title, this.detail, this.done, this.progress);
  final String title, detail;
  final bool done;
  final double progress;

  static List<Achievement> all(PlayerProgress p, int creations, DateTime today) {
    Achievement a(String t, String d, int have, int need) => Achievement(t, d, have >= need, (have / need).clamp(0, 1));
    return [
      a('First Blueprint', 'Complete your first level', p.completed, 1),
      a('Homemaker', 'Finish Miniature Homes', p.records.keys.where((k) => k <= 20).length, 20),
      a('City Planner', 'Finish Colorful City', p.records.keys.where((k) => k > 20 && k <= 40).length, 20),
      a('Island Dreamer', 'Finish Fantasy Islands', p.records.keys.where((k) => k > 40 && k <= 60).length, 20),
      a('Grand Designer', 'Finish Grand Architecture', p.records.keys.where((k) => k > 60 && k <= 80).length, 20),
      a('Master Architect', 'Finish all 100 levels', p.completed, 100),
      a('Photographic', 'Rebuild 10 levels at 100%', p.perfects, 10),
      a('Star Collector', 'Earn 150 stars', p.totalStars, 150),
      a('Daily Habit', 'Reach a 3-day daily streak', p.dailyStreak(today), 3),
      a('Creator', 'Save 3 Free Build designs', creations, 3),
    ];
  }
}
