import '../../models/level_model.dart';
import '../../models/object_model.dart';

enum Verdict { perfect, close, wrong, missing, extra }

/// How one reference piece (or one stray player piece) was judged.
class CellResult {
  const CellResult(this.x, this.y, this.verdict, this.credit);
  final int x, y;
  final Verdict verdict;
  final double credit;
}

class Evaluation {
  const Evaluation({
    required this.accuracy,
    required this.stars,
    required this.passed,
    required this.cells,
    required this.correctType,
    required this.correctColor,
    required this.correctRot,
    required this.total,
    required this.extras,
  });

  /// 0..1
  final double accuracy;
  final int stars;
  final bool passed;
  final List<CellResult> cells;
  final int correctType, correctColor, correctRot, total, extras;

  int get percent => (accuracy * 100).round();
}

/// Compares a player's build with the reference.
///
/// Forgiving on purpose: a right object one cell off still earns 60%, and
/// a stray extra object costs only half a piece.
Evaluation evaluate(Level level, List<Piece> built, {int? wall, int? floor}) {
  final ref = level.pieces;
  final colorOnly = level.mode == GameMode.color;
  final matched = <Piece>{};
  final results = <CellResult>[];
  var earned = 0.0, types = 0, colors = 0, rots = 0;

  double score(Piece r, Piece p) {
    final rotOk = r.kind.sameRot(r.rot, p.rot);
    final colorOk = r.color == p.color;
    if (colorOk) colors++;
    if (rotOk) rots++;
    if (colorOnly) return colorOk ? 1 : 0;
    final typeW = r.kind.rotatable ? 0.55 : 0.7;
    return typeW + (colorOk ? 0.3 : 0) + (rotOk && r.kind.rotatable ? 0.15 : 0);
  }

  Piece? at(int x, int y, bool Function(Piece) ok) {
    for (final p in built) {
      if (p.x == x && p.y == y && !matched.contains(p) && ok(p)) return p;
    }
    return null;
  }

  final pending = <Piece>[];
  for (final r in ref) {
    final p = at(r.x, r.y, (p) => p.kind == r.kind);
    if (p == null) {
      pending.add(r);
      continue;
    }
    matched.add(p);
    types++;
    final s = score(r, p);
    earned += s;
    results.add(CellResult(r.x, r.y, s >= 0.999 ? Verdict.perfect : Verdict.close, s));
  }
  final unmatched = <Piece>[];
  for (final r in pending) {
    Piece? near;
    for (final p in built) {
      if (!matched.contains(p) && p.kind == r.kind && (p.x - r.x).abs() <= 1 && (p.y - r.y).abs() <= 1) {
        near = p;
        break;
      }
    }
    if (near == null) {
      unmatched.add(r);
      continue;
    }
    matched.add(near);
    types++;
    final s = score(r, near) * 0.6;
    earned += s;
    results.add(CellResult(r.x, r.y, Verdict.close, s));
  }
  for (final r in unmatched) {
    // A wrong object on the right cell is an honest attempt, not an extra.
    final p = at(r.x, r.y, (_) => true);
    if (p != null) matched.add(p);
    results.add(CellResult(r.x, r.y, p == null ? Verdict.missing : Verdict.wrong, 0));
  }
  final extras = built.where((p) => !matched.contains(p)).toList();
  for (final p in extras) {
    results.add(CellResult(p.x, p.y, Verdict.extra, 0));
  }

  var total = ref.length.toDouble();
  if (level.isRoom) {
    total += 2;
    if (wall == level.wall) earned += 1;
    if (floor == level.floor) earned += 1;
  }
  final accuracy = total == 0 ? 0.0 : (earned / (total + extras.length * 0.5)).clamp(0.0, 1.0);
  final t = thresholds(level.mode);
  final stars = accuracy >= t[2]
      ? 3
      : accuracy >= t[1]
      ? 2
      : accuracy >= t[0]
      ? 1
      : 0;
  return Evaluation(
    accuracy: accuracy,
    stars: stars,
    passed: stars > 0,
    cells: results,
    correctType: types,
    correctColor: colors,
    correctRot: rots,
    total: ref.length,
    extras: extras.length,
  );
}

/// Accuracy needed for 1, 2 and 3 stars.
List<double> thresholds(GameMode m) => m == GameMode.perfect ? const [0.7, 0.88, 0.98] : const [0.5, 0.75, 0.92];

/// Coins for a result; replays pay only for stars gained.
int coinsFor(Evaluation e, int previousStars) {
  if (!e.passed) return 0;
  if (previousStars == 0) return e.stars * 10 + (e.accuracy * 10).round();
  return e.stars > previousStars ? (e.stars - previousStars) * 10 : 0;
}
