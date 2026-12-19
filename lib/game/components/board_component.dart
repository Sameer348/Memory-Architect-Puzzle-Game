import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flutter/animation.dart' show Curves;

import '../../app/theme.dart';
import '../../models/object_model.dart';
import '../systems/building_system.dart';
import '../systems/evaluation_system.dart';
import 'object_art.dart';

enum BoardView { preview, build, compare }

class _Anim {
  _Anim(this.angle, this.color);
  double age = 0;
  double angle;
  Color color;
  (double, double)? from;
  double snap = 1;
}

/// The floating island, its grid and every object on it.
class BoardComponent extends PositionComponent with TapCallbacks, DragCallbacks {
  BoardComponent({required this.cols, required this.rows, required this.theme});

  final int cols, rows;
  final WorldTheme theme;

  BoardView view = BoardView.preview;
  List<Piece> reference = const [];
  BuildSession? session;

  /// Room Designer paint shown in preview / compare-original.
  int? refWall, refFloor;
  bool roomMode = false;

  /// Compare view: show the original instead of the player's build.
  bool showOriginal = false;
  List<CellResult> verdicts = const [];

  /// Hint: cells pulsing for a few seconds.
  Set<(int, int)> highlights = {};
  double _highlightLeft = 0;

  /// Hint: show colour dots of the reference.
  double colorPeekLeft = 0;

  /// Hint: show the original instead of the build for a moment.
  double peekLeft = 0;
  bool reducedMotion = false;

  /// Fired when the player drops something on a full cell.
  void Function()? onBlocked;

  final _anims = <int, _Anim>{};
  final _cache = ArtCache();
  double _time = 0, _previewAge = 0, _zoom = 1, _zoomTarget = 1;
  int? _dragId;
  Offset? _dragScreen;
  (int, int)? _lastPaintCell;
  late Iso iso;

  void showPreview(List<Piece> pieces, {int? wall, int? floor}) {
    reference = pieces;
    refWall = wall;
    refFloor = floor;
    view = BoardView.preview;
    _previewAge = 0;
    _zoom = reducedMotion ? 1 : 0.86;
    _zoomTarget = 1;
  }

  void showBuild(BuildSession s) {
    session = s;
    view = BoardView.build;
    _zoom = reducedMotion ? 1 : 1.04;
    _zoomTarget = 1;
  }

  void showCompare(List<CellResult> results) {
    verdicts = results;
    view = BoardView.compare;
    showOriginal = false;
  }

  void highlight(Set<(int, int)> cells) {
    highlights = cells;
    _highlightLeft = 3.2;
  }

  /// True once every preview piece has landed.
  bool get assembled => _previewAge > 0.4 + reference.length * 0.07;

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    this.size = size;
  }

  void _layout() {
    final span = (cols + rows) / 2;
    // Height budget: grid diamond + tallest object + island underside.
    // Small grids are drawn as if span were 5 so tiles never get oversized.
    final fit = max(span, 5.0);
    final tw = min(size.x * 0.94 / fit, size.y * 0.86 / (fit / 2 + 0.62 * 1.4 + 0.62 * 1.1)) * _zoom;
    final w = span * tw, h = span * tw / 2;
    final ox = size.x / 2 + (rows - cols) * tw / 4;
    final top = (size.y - h) / 2 - tw * 0.62 * 0.2;
    iso = Iso(tw, Offset(ox, top));
    assert(w > 0);
  }

  (int, int)? _cellAt(Offset local) {
    final (gx, gy) = iso.unproject(local);
    final x = gx.floor(), y = gy.floor();
    return x >= 0 && y >= 0 && x < cols && y < rows ? (x, y) : null;
  }

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
    _previewAge += dt;
    _zoom += (_zoomTarget - _zoom) * (1 - exp(-dt * 3.2));
    if (_highlightLeft > 0) _highlightLeft -= dt;
    if (colorPeekLeft > 0) colorPeekLeft -= dt;
    if (peekLeft > 0) peekLeft -= dt;
    final s = session;
    if (s == null) return;
    final live = <int>{};
    for (final p in s.pieces) {
      live.add(p.id);
      final target = paintColor(p.color);
      final a = _anims.putIfAbsent(p.id, () => _Anim(p.rot.toDouble(), target));
      a.age += dt;
      // Turn the short way round to the new quarter.
      var d = p.rot - a.angle;
      d = (d + 2) % 4 - 2;
      a.angle = d.abs() < 0.01 ? p.rot.toDouble() : a.angle + d * (1 - exp(-dt * 14));
      a.color = Color.lerp(a.color, target, 1 - exp(-dt * 12))!;
      if (a.snap < 1) a.snap = min(1, a.snap + dt * 6);
    }
    _anims.removeWhere((id, _) => !live.contains(id));
  }

  @override
  void render(Canvas canvas) {
    _layout();
    _drawIsland(canvas);
    final s = session;
    final inBuild = view == BoardView.build;
    final room = roomMode;
    final wall = view == BoardView.build || (view == BoardView.compare && !showOriginal) ? s?.wall : refWall;
    final floor = view == BoardView.build || (view == BoardView.compare && !showOriginal) ? s?.floor : refFloor;
    _drawTiles(canvas, room ? floor : null, room, inBuild);
    if (room) _drawRoomWalls(canvas, wall);
    _drawMarkers(canvas);

    final showRef = view == BoardView.preview || (view == BoardView.compare && showOriginal) || (view == BoardView.build && peekLeft > 0);
    if (showRef) {
      _drawReference(canvas);
    } else if (s != null) {
      _drawBuild(canvas, s);
    }
    if (colorPeekLeft > 0 && view == BoardView.build) _drawColorPeek(canvas);
  }

  void _drawIsland(Canvas canvas) {
    final c = cols.toDouble(), r = rows.toDouble();
    const depth = 0.42;
    final pt = Paint();
    // Underside: a rocky cone so the board reads as a floating island.
    // The tip must sit below the front corner: that needs |z| > depth + (c + r) * 0.2 - 0.48.
    final tip = iso.p(c / 2 + 0.6, r / 2 + 0.6, -depth - (c + r) * 0.2 - 0.3);
    final under = Path()
      ..moveTo(iso.p(0, r, -depth).dx, iso.p(0, r, -depth).dy)
      ..lineTo(iso.p(c, r, -depth).dx, iso.p(c, r, -depth).dy)
      ..lineTo(iso.p(c, 0, -depth).dx, iso.p(c, 0, -depth).dy)
      ..lineTo(tip.dx, tip.dy)
      ..close();
    pt.shader = Gradient.linear(iso.p(c, r, -depth), tip, [Color.lerp(theme.side, AppColors.ink, 0.25)!, Color.lerp(theme.side, AppColors.ink, 0.55)!]);
    canvas.drawPath(under, pt);
    pt.shader = null;
    // Dangling rocks.
    final rng = Random(cols * 31 + rows);
    for (var i = 0; i < 3; i++) {
      final t = 0.25 + i * 0.25;
      final p = Offset.lerp(iso.p(c * t, r, -depth), tip, 0.55 + rng.nextDouble() * 0.3)!;
      final bob = reducedMotion ? 0.0 : sin(_time * 1.2 + i) * iso.tw * 0.04;
      canvas.drawCircle(
        p.translate((i - 1) * iso.tw * 1.2, iso.tw * 0.5 + bob),
        iso.tw * (0.12 + i * 0.03),
        pt..color = Color.lerp(theme.side, AppColors.ink, 0.4)!,
      );
    }
    void quad(Offset a, Offset b, Offset cc, Offset d, Color col) => canvas.drawPath(
      Path()
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy)
        ..lineTo(cc.dx, cc.dy)
        ..lineTo(d.dx, d.dy)
        ..close(),
      pt..color = col,
    );
    // Earth sides (south and east faces are the visible ones).
    quad(iso.p(0, r), iso.p(c, r), iso.p(c, r, -depth), iso.p(0, r, -depth), Color.lerp(theme.side, AppColors.ink, 0.12)!);
    quad(iso.p(c, 0), iso.p(c, r), iso.p(c, r, -depth), iso.p(c, 0, -depth), theme.side);
    // Grass/stone lip.
    quad(iso.p(0, r), iso.p(c, r), iso.p(c, r, -0.07), iso.p(0, r, -0.07), Color.lerp(theme.top, AppColors.ink, 0.12)!);
    quad(iso.p(c, 0), iso.p(c, r), iso.p(c, r, -0.07), iso.p(c, 0, -0.07), Color.lerp(theme.top, AppColors.ink, 0.05)!);
  }

  Path _diamond(int x, int y, [double inset = 0]) {
    final a = iso.p(x + inset, y + inset), b = iso.p(x + 1 - inset, y + inset);
    final cc = iso.p(x + 1 - inset, y + 1 - inset), d = iso.p(x + inset, y + 1 - inset);
    return Path()
      ..moveTo(a.dx, a.dy)
      ..lineTo(b.dx, b.dy)
      ..lineTo(cc.dx, cc.dy)
      ..lineTo(d.dx, d.dy)
      ..close();
  }

  void _drawTiles(Canvas canvas, int? floor, bool room, bool grid) {
    final p = Paint();
    final base = room ? (floor == null ? const Color(0xFFE6E2EE) : Color.lerp(Palette.colors[floor], const Color(0xFFFFFFFF), 0.25)!) : theme.top;
    final alt = room ? Color.lerp(base, AppColors.ink, 0.06)! : theme.top2;
    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < cols; x++) {
        canvas.drawPath(_diamond(x, y), p..color = (x + y).isEven ? base : alt);
      }
    }
    if (!grid) return;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.7);
    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < cols; x++) {
        canvas.drawPath(_diamond(x, y, 0.04), line);
      }
    }
  }

  void _drawRoomWalls(Canvas canvas, int? wall) {
    final c = wall == null ? const Color(0xFFDAD6E4) : Palette.colors[wall];
    const h = 1.35;
    final p = Paint();
    void quad(List<Offset> pts, Color col) {
      final path = Path()..moveTo(pts[0].dx, pts[0].dy);
      for (final o in pts.skip(1)) {
        path.lineTo(o.dx, o.dy);
      }
      canvas.drawPath(path..close(), p..color = col);
    }

    final cc = cols.toDouble(), r = rows.toDouble();
    quad([iso.p(0, 0), iso.p(cc, 0), iso.p(cc, 0, h), iso.p(0, 0, h)], Color.lerp(c, AppColors.ink, 0.06)!);
    quad([iso.p(0, 0), iso.p(0, r), iso.p(0, r, h), iso.p(0, 0, h)], Color.lerp(c, AppColors.ink, 0.16)!);
    // Skirting boards.
    quad([iso.p(0, 0), iso.p(cc, 0), iso.p(cc, 0, 0.08), iso.p(0, 0, 0.08)], const Color(0xFFFFFBF3));
    quad([iso.p(0, 0), iso.p(0, r), iso.p(0, r, 0.08), iso.p(0, 0, 0.08)], const Color(0xFFEDE8DD));
  }

  void _drawMarkers(Canvas canvas) {
    final pulse = reducedMotion ? 0.6 : 0.5 + 0.5 * sin(_time * 5);
    final fill = Paint();
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(2, iso.tw / 22)
      ..strokeJoin = StrokeJoin.round;
    if (_highlightLeft > 0) {
      for (final (x, y) in highlights) {
        canvas.drawPath(_diamond(x, y, 0.06), fill..color = AppColors.mint.withValues(alpha: 0.35 + 0.35 * pulse));
        canvas.drawPath(_diamond(x, y, 0.06), stroke..color = const Color(0xFF3FBF86));
      }
    }
    final sel = session?.selected;
    if (view == BoardView.build && sel != null && _dragId == null) {
      canvas.drawPath(_diamond(sel.x, sel.y, 0.03), fill..color = AppColors.gold.withValues(alpha: 0.25 + 0.2 * pulse));
      canvas.drawPath(_diamond(sel.x, sel.y, 0.03), stroke..color = const Color(0xFFF2A93B));
    }
    if (_dragId != null && _dragScreen != null) {
      final cell = _cellAt(_dragScreen!);
      if (cell != null) {
        final ok = session?.at(cell.$1, cell.$2) == null || session?.at(cell.$1, cell.$2)?.id == _dragId;
        canvas.drawPath(_diamond(cell.$1, cell.$2, 0.05), fill..color = (ok ? AppColors.mint : AppColors.coral).withValues(alpha: 0.55));
      }
    }
    if (view == BoardView.compare && !showOriginal) {
      for (final v in verdicts) {
        final col = switch (v.verdict) {
          Verdict.perfect => AppColors.mint,
          Verdict.close => AppColors.gold,
          _ => AppColors.coral,
        };
        canvas.drawPath(_diamond(v.x, v.y, 0.08), fill..color = col.withValues(alpha: 0.55));
      }
    }
  }

  void _drawReference(Canvas canvas) {
    final sorted = [...reference]..sort((a, b) => (a.x + a.y).compareTo(b.x + b.y));
    final animate = view == BoardView.preview && !reducedMotion;
    for (final (rank, p) in sorted.indexed) {
      final t = animate ? ((_previewAge - rank * 0.07) / 0.45).clamp(0.0, 1.0) : 1.0;
      if (t <= 0) continue;
      final col = paintColor(p.color);
      if (t >= 1) {
        _cache.draw(canvas, iso, p.kind, col, p.x, p.y, p.rot);
      } else {
        final e = Curves.easeOutBack.transform(t);
        drawObject(canvas, iso, p.kind, col, p.x.toDouble(), p.y.toDouble(), angle: p.rot.toDouble(), lift: (1 - e) * 2.2, opacity: min(1, t * 2.5));
      }
    }
  }

  void _drawBuild(Canvas canvas, BuildSession s) {
    final ghosts = view == BoardView.compare
        ? [
            for (final v in verdicts)
              if (v.verdict == Verdict.missing) reference.firstWhere((r) => r.x == v.x && r.y == v.y),
          ]
        : const <Piece>[];
    final items = [...s.pieces, ...ghosts]..sort((a, b) => (a.x + a.y).compareTo(b.x + b.y));
    Piece? dragged;
    for (final p in items) {
      if (ghosts.contains(p) && !s.pieces.contains(p)) {
        drawObject(canvas, iso, p.kind, paintColor(p.color), p.x.toDouble(), p.y.toDouble(), angle: p.rot.toDouble(), opacity: 0.32, shadow: false);
        continue;
      }
      if (p.id == _dragId) {
        dragged = p;
        continue;
      }
      final a = _anims[p.id];
      final pop = a == null || reducedMotion ? 1.0 : Curves.elasticOut.transform((a.age / 0.5).clamp(0.0, 1.0));
      final resting = a == null || (pop >= 1 && a.snap >= 1 && a.angle == p.rot && a.color == paintColor(p.color));
      if (resting) {
        _cache.draw(canvas, iso, p.kind, paintColor(p.color), p.x, p.y, p.rot);
        continue;
      }
      var gx = p.x.toDouble(), gy = p.y.toDouble();
      final from = a.from;
      if (from != null && a.snap < 1) {
        final e = Curves.easeOutCubic.transform(a.snap);
        gx = from.$1 + (gx - from.$1) * e;
        gy = from.$2 + (gy - from.$2) * e;
      }
      drawObject(canvas, iso, p.kind, a.color, gx, gy, angle: a.angle, scale: max(0.05, pop));
    }
    for (final p in s.pieces.where((p) => p.locked && view == BoardView.build)) {
      _lockBadge(canvas, p);
    }
    if (dragged != null && _dragScreen != null) {
      final (gx, gy) = iso.unproject(_dragScreen!);
      drawObject(canvas, iso, dragged.kind, paintColor(dragged.color), gx - 0.5, gy - 0.5, angle: dragged.rot.toDouble(), lift: 0.35);
    }
  }

  void _lockBadge(Canvas canvas, Piece p) {
    final o = iso.p(p.x + 0.85, p.y + 0.85);
    canvas.drawCircle(o, iso.tw * 0.09, Paint()..color = const Color(0xFF3FBF86));
    canvas.drawCircle(o, iso.tw * 0.04, Paint()..color = const Color(0xFFFFFFFF));
  }

  void _drawColorPeek(Canvas canvas) {
    final a = (colorPeekLeft / 0.4).clamp(0.0, 1.0);
    for (final r in reference) {
      final o = iso.p(r.x + 0.5, r.y + 0.5);
      canvas.drawCircle(o.translate(0, -iso.tw * 0.55), iso.tw * 0.13, Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: a));
      canvas.drawCircle(o.translate(0, -iso.tw * 0.55), iso.tw * 0.1, Paint()..color = Palette.colors[r.color].withValues(alpha: a));
    }
  }

  // ---------------------------------------------------------------- input

  @override
  bool containsLocalPoint(Vector2 point) => true;

  @override
  void onTapUp(TapUpEvent event) {
    if (view != BoardView.build) return;
    final cell = _cellAt(event.localPosition.toOffset());
    if (cell != null) session?.tapCell(cell.$1, cell.$2);
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    final s = session;
    if (view != BoardView.build || s == null) return;
    final pos = event.localPosition.toOffset();
    final cell = _cellAt(pos);
    if (cell == null) return;
    final hit = s.at(cell.$1, cell.$2);
    if (hit != null && !hit.locked) {
      _dragId = hit.id;
      _dragScreen = pos;
      s.selectedId = hit.id;
    } else if (hit == null && s.trayKind != null) {
      // Drag across empty cells with an object chosen: lay a row of it.
      _lastPaintCell = cell;
      s.tapCell(cell.$1, cell.$2);
    }
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    final s = session;
    if (s == null) return;
    if (_dragId != null && _dragScreen != null) {
      _dragScreen = _dragScreen! + event.localDelta.toOffset();
      return;
    }
    if (_lastPaintCell != null) {
      final cell = _cellAt(event.localEndPosition.toOffset());
      if (cell != null && cell != _lastPaintCell && s.at(cell.$1, cell.$2) == null) {
        _lastPaintCell = cell;
        s.tapCell(cell.$1, cell.$2);
      }
    }
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    _finishDrag();
  }

  @override
  void onDragCancel(DragCancelEvent event) {
    super.onDragCancel(event);
    _finishDrag();
  }

  void _finishDrag() {
    _lastPaintCell = null;
    final id = _dragId, screen = _dragScreen, s = session;
    _dragId = null;
    _dragScreen = null;
    if (id == null || screen == null || s == null) return;
    final (gx, gy) = iso.unproject(screen);
    final cell = _cellAt(screen);
    final a = _anims[id];
    if (a != null) {
      a.from = (gx - 0.5, gy - 0.5);
      a.snap = 0;
    }
    if (cell == null || !s.move(id, cell.$1, cell.$2)) onBlocked?.call();
  }

  @override
  void onRemove() {
    _cache.clear();
    super.onRemove();
  }
}
