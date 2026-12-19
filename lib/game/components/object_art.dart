import 'dart:math';
import 'dart:ui';

import '../../models/object_model.dart';

/// Grid → screen projection. Grid x runs down-right, y down-left, z up.
class Iso {
  Iso(this.tw, this.origin);
  final double tw;
  final Offset origin;
  double get zh => tw * 0.62;

  Offset p(double x, double y, [double z = 0]) => Offset(origin.dx + (x - y) * tw / 2, origin.dy + (x + y) * tw / 4 - z * zh);

  /// Screen → grid (on the z = 0 plane).
  (double, double) unproject(Offset s) {
    final u = (s.dx - origin.dx) / (tw / 2), v = (s.dy - origin.dy) / (tw / 4);
    return ((u + v) / 2, (v - u) / 2);
  }
}

typedef V3 = (double, double, double);

/// A convex solid (list of faces) or a shaded ball, in cell-local coordinates.
class _Prim {
  _Prim.solid(this.faces, this.colors, {this.smooth = false}) : ball = null, radius = 0, ballColor = null;
  _Prim.ball(V3 this.ball, this.radius, Color this.ballColor) : faces = const [], colors = const [], smooth = true;
  final List<List<V3>> faces;
  final List<Color> colors;
  final V3? ball;
  final double radius;
  final Color? ballColor;

  /// Round solids: no outline, so cylinders do not look faceted.
  final bool smooth;

  late final V3 centre = ball ?? _centroid(faces.expand((f) => f).toList());
}

V3 _centroid(List<V3> pts) {
  var x = 0.0, y = 0.0, z = 0.0;
  for (final p in pts) {
    x += p.$1;
    y += p.$2;
    z += p.$3;
  }
  return (x / pts.length, y / pts.length, z / pts.length);
}

/// Builds the primitives for one object.
class _Art {
  final prims = <_Prim>[];

  void prism(List<(double, double)> base, double z0, double z1, Color c, {bool smooth = false}) {
    final n = base.length;
    final faces = <List<V3>>[
      [for (final b in base) (b.$1, b.$2, z1)],
      for (var i = 0; i < n; i++)
        [
          (base[i].$1, base[i].$2, z0),
          (base[(i + 1) % n].$1, base[(i + 1) % n].$2, z0),
          (base[(i + 1) % n].$1, base[(i + 1) % n].$2, z1),
          (base[i].$1, base[i].$2, z1),
        ],
    ];
    prims.add(_Prim.solid(faces, List.filled(faces.length, c), smooth: smooth));
  }

  void box(double x0, double y0, double x1, double y1, double z0, double z1, Color c) => prism([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], z0, z1, c);

  void cyl(double cx, double cy, double r, double z0, double z1, Color c, [int seg = 12]) =>
      prism([for (var i = 0; i < seg; i++) (cx + r * cos(i * 2 * pi / seg), cy + r * sin(i * 2 * pi / seg))], z0, z1, c, smooth: true);

  void ball(double x, double y, double z, double r, Color c) => prims.add(_Prim.ball((x, y, z), r, c));

  /// Gable roof over [x0..x1]×[y0..y1] with its ridge along x.
  void gable(double x0, double y0, double x1, double y1, double z0, double h, Color c) {
    final ym = (y0 + y1) / 2;
    final faces = <List<V3>>[
      [(x0, y0, z0), (x1, y0, z0), (x1, ym, z0 + h), (x0, ym, z0 + h)],
      [(x0, y1, z0), (x1, y1, z0), (x1, ym, z0 + h), (x0, ym, z0 + h)],
      [(x0, y0, z0), (x0, y1, z0), (x0, ym, z0 + h)],
      [(x1, y0, z0), (x1, y1, z0), (x1, ym, z0 + h)],
    ];
    final gableEnd = _mix(c, const Color(0xFFFFF8EC), 0.55);
    prims.add(_Prim.solid(faces, [c, c, gableEnd, gableEnd]));
  }
}

Color _mix(Color a, Color b, double t) => Color.lerp(a, b, t)!;

const _wood = Color(0xFFC99A6B);
const _darkWood = Color(0xFF8C6246);
const _white = Color(0xFFFFFBF3);
const _glass = Color(0xFFBFE7FF);
const _leaf = Color(0xFF6CC48A);
const _gold = Color(0xFFFFCF5C);
const _stone = Color(0xFFB9B4C7);
const _unpainted = Color(0xFFD9D6E2);
const shadowTint = Color(0xFF2B2E5E);

Color paintColor(int c) => c < 0 ? _unpainted : Palette.colors[c];

/// rot 0 = panel on the cell's north (y = 0) edge; rotations turn clockwise.
_Art _build(ObjKind k, Color c) {
  final a = _Art();
  final light = _mix(c, _white, 0.35);
  final dark = _mix(c, shadowTint, 0.25);
  switch (k) {
    case ObjKind.wall:
      a.box(0, 0, 1, 0.12, 0, 1.05, c);
      a.box(0, 0, 1, 0.14, 1.05, 1.1, _white);
      a.box(0, 0.12, 1, 0.15, 0, 0.08, _white);
    case ObjKind.door:
      a.box(0, 0, 0.26, 0.12, 0, 1.05, _white);
      a.box(0.74, 0, 1, 0.12, 0, 1.05, _white);
      a.box(0.26, 0, 0.74, 0.12, 0.8, 1.05, _white);
      a.box(0.29, 0.02, 0.71, 0.1, 0, 0.8, c);
      a.box(0.33, 0.1, 0.48, 0.11, 0.42, 0.72, light);
      a.box(0.52, 0.1, 0.67, 0.11, 0.42, 0.72, light);
      a.ball(0.64, 0.13, 0.38, 0.035, _gold);
    case ObjKind.window:
      a.box(0, 0, 1, 0.12, 0, 0.36, c);
      a.box(0, 0, 1, 0.12, 0.84, 1.05, c);
      a.box(0, 0, 0.2, 0.12, 0.36, 0.84, c);
      a.box(0.8, 0, 1, 0.12, 0.36, 0.84, c);
      a.box(0.2, 0.04, 0.8, 0.08, 0.36, 0.84, _glass);
      a.box(0.48, 0.03, 0.52, 0.09, 0.36, 0.84, _white);
      a.box(0.15, 0.08, 0.85, 0.2, 0.32, 0.37, _white);
      a.box(0, 0, 1, 0.14, 1.05, 1.1, _white);
    case ObjKind.painting:
      a.box(0, 0, 1, 0.12, 0, 1.05, _mix(_white, c, 0.15));
      a.box(0.18, 0.12, 0.82, 0.17, 0.36, 0.86, c);
      a.box(0.24, 0.17, 0.76, 0.18, 0.42, 0.8, const Color(0xFFA9DDF5));
      a.box(0.24, 0.17, 0.76, 0.185, 0.42, 0.56, _leaf);
      a.ball(0.62, 0.19, 0.72, 0.05, _gold);
    case ObjKind.roof:
      for (final (x, y) in [(0.12, 0.12), (0.88, 0.12), (0.12, 0.88), (0.88, 0.88)]) {
        a.cyl(x, y, 0.04, 0, 0.72, _wood, 6);
      }
      a.box(0.05, 0.05, 0.95, 0.95, 0.66, 0.74, _white);
      a.gable(-0.04, -0.04, 1.04, 1.04, 0.74, 0.46, c);
    case ObjKind.stairs:
      for (var i = 0; i < 4; i++) {
        a.box(0.1, 0, 0.9, 1 - i * 0.25, i * 0.2, (i + 1) * 0.2, i.isEven ? c : light);
      }
    case ObjKind.floor:
      a.box(0.03, 0.03, 0.97, 0.97, 0, 0.06, c);
      a.box(0.2, 0.2, 0.8, 0.8, 0.06, 0.07, light);
    case ObjKind.column:
      a.box(0.24, 0.24, 0.76, 0.76, 0, 0.1, _white);
      a.cyl(0.5, 0.5, 0.17, 0.1, 1.08, c);
      a.box(0.22, 0.22, 0.78, 0.78, 1.08, 1.18, _white);
    case ObjKind.bridge:
      a.box(0, 0.22, 1, 0.78, 0.16, 0.25, _wood);
      for (var x = 0.0; x < 1; x += 0.2) {
        a.box(x + 0.02, 0.22, x + 0.17, 0.78, 0.25, 0.27, _mix(_wood, _white, 0.15));
      }
      for (final y in [0.22, 0.74]) {
        a.box(0, y, 1, y + 0.04, 0.46, 0.51, c);
        for (final x in [0.04, 0.48, 0.92]) {
          a.box(x, y, x + 0.04, y + 0.04, 0.25, 0.46, c);
        }
      }
    case ObjKind.balcony:
      a.box(0, 0, 1, 0.12, 0, 1.05, _mix(_white, c, 0.12));
      a.box(0.05, 0.12, 0.95, 0.62, 0.42, 0.5, _white);
      a.box(0.45, 0.12, 0.55, 0.45, 0.2, 0.42, _white);
      a.box(0.05, 0.58, 0.95, 0.62, 0.5, 0.75, c);
      a.box(0.05, 0.12, 0.09, 0.62, 0.5, 0.75, c);
      a.box(0.91, 0.12, 0.95, 0.62, 0.5, 0.75, c);
    case ObjKind.bed:
      a.box(0.12, 0.08, 0.88, 0.16, 0, 0.62, _darkWood);
      a.box(0.13, 0.16, 0.87, 0.94, 0, 0.2, _wood);
      a.box(0.15, 0.17, 0.85, 0.92, 0.2, 0.32, _white);
      a.box(0.22, 0.2, 0.78, 0.38, 0.32, 0.4, _white);
      a.box(0.14, 0.42, 0.86, 0.93, 0.28, 0.37, c);
    case ObjKind.sofa:
      a.box(0.08, 0.22, 0.92, 0.84, 0, 0.24, dark);
      a.box(0.08, 0.18, 0.92, 0.36, 0.24, 0.6, c);
      a.box(0.18, 0.36, 0.82, 0.82, 0.24, 0.33, light);
      a.box(0.08, 0.36, 0.2, 0.84, 0.24, 0.42, c);
      a.box(0.8, 0.36, 0.92, 0.84, 0.24, 0.42, c);
    case ObjKind.chair:
      for (final (x, y) in [(0.3, 0.3), (0.66, 0.3), (0.3, 0.66), (0.66, 0.66)]) {
        a.box(x, y, x + 0.05, y + 0.05, 0, 0.28, _darkWood);
      }
      a.box(0.27, 0.27, 0.73, 0.73, 0.28, 0.35, c);
      a.box(0.27, 0.26, 0.73, 0.33, 0.35, 0.78, c);
    case ObjKind.table:
      for (final (x, y) in [(0.2, 0.2), (0.75, 0.2), (0.2, 0.75), (0.75, 0.75)]) {
        a.box(x, y, x + 0.06, y + 0.06, 0, 0.42, _darkWood);
      }
      a.box(0.14, 0.14, 0.86, 0.86, 0.42, 0.49, c);
      a.cyl(0.5, 0.5, 0.06, 0.49, 0.62, _white, 8);
      a.ball(0.5, 0.5, 0.66, 0.06, _gold);
    case ObjKind.cabinet:
      a.box(0.1, 0.12, 0.9, 0.62, 0, 0.74, c);
      a.box(0.08, 0.1, 0.92, 0.64, 0.74, 0.8, _white);
      a.box(0.14, 0.62, 0.48, 0.64, 0.08, 0.68, light);
      a.box(0.52, 0.62, 0.86, 0.64, 0.08, 0.68, light);
      a.ball(0.44, 0.66, 0.4, 0.03, _gold);
      a.ball(0.56, 0.66, 0.4, 0.03, _gold);
    case ObjKind.lamp:
      a.cyl(0.5, 0.5, 0.15, 0, 0.05, shadowTint);
      a.cyl(0.5, 0.5, 0.03, 0.05, 0.72, _gold, 6);
      a.ball(0.5, 0.5, 0.78, 0.13, const Color(0xFFFFF1B8));
      a.cyl(0.5, 0.5, 0.2, 0.74, 0.96, c);
    case ObjKind.shelf:
      a.box(0.08, 0.1, 0.92, 0.42, 0, 1.0, c);
      const books = [Color(0xFFFF8F7A), Color(0xFF8EC5FF), Color(0xFFFFCF5C), Color(0xFF8FE0B8), Color(0xFFB9A3F0)];
      for (var s = 0; s < 3; s++) {
        for (var i = 0; i < 5; i++) {
          final x = 0.14 + i * 0.15;
          a.box(x, 0.38, x + 0.11, 0.44, 0.1 + s * 0.3, 0.32 + s * 0.3 - (i % 2) * 0.05, books[(i + s * 2) % 5]);
        }
      }
    case ObjKind.rug:
      a.cyl(0.5, 0.5, 0.44, 0, 0.03, c, 16);
      a.cyl(0.5, 0.5, 0.32, 0.03, 0.04, light, 16);
      a.cyl(0.5, 0.5, 0.16, 0.04, 0.05, c, 12);
    case ObjKind.plant:
      a.cyl(0.5, 0.5, 0.16, 0, 0.26, c, 10);
      a.cyl(0.5, 0.5, 0.18, 0.26, 0.3, light, 10);
      a.ball(0.5, 0.5, 0.5, 0.2, _leaf);
      a.ball(0.38, 0.56, 0.42, 0.13, _mix(_leaf, _white, 0.15));
      a.ball(0.6, 0.42, 0.66, 0.12, _mix(_leaf, shadowTint, 0.1));
    case ObjKind.flower:
      a.box(0.14, 0.3, 0.86, 0.7, 0, 0.18, _wood);
      a.box(0.16, 0.32, 0.84, 0.68, 0.18, 0.2, const Color(0xFF8C6A4E));
      for (var i = 0; i < 5; i++) {
        final x = 0.24 + i * 0.13, y = i.isEven ? 0.42 : 0.58;
        a.ball(x, y, 0.27, 0.07, _leaf);
        a.ball(x, y, 0.36, 0.075, c);
      }
    case ObjKind.clock:
      a.box(0.28, 0.22, 0.72, 0.58, 0, 1.02, c);
      a.box(0.25, 0.2, 0.75, 0.6, 1.02, 1.1, dark);
      a.box(0.34, 0.58, 0.66, 0.6, 0.66, 0.94, _white);
      a.box(0.49, 0.6, 0.51, 0.61, 0.78, 0.9, shadowTint);
      a.box(0.38, 0.58, 0.62, 0.6, 0.12, 0.56, light);
      a.ball(0.5, 0.61, 0.26, 0.05, _gold);
    case ObjKind.vase:
      a.cyl(0.5, 0.5, 0.13, 0, 0.12, c, 10);
      a.cyl(0.5, 0.5, 0.19, 0.12, 0.38, c, 10);
      a.cyl(0.5, 0.5, 0.09, 0.38, 0.52, light, 10);
      a.ball(0.46, 0.5, 0.64, 0.08, const Color(0xFFFF8F7A));
      a.ball(0.56, 0.46, 0.7, 0.07, _gold);
    case ObjKind.fountain:
      a.cyl(0.5, 0.5, 0.44, 0, 0.16, c, 16);
      a.cyl(0.5, 0.5, 0.37, 0.16, 0.165, const Color(0xFF9FDBFF), 16);
      a.cyl(0.5, 0.5, 0.07, 0.165, 0.5, _white, 8);
      a.cyl(0.5, 0.5, 0.18, 0.5, 0.56, c, 12);
      a.ball(0.5, 0.5, 0.64, 0.07, const Color(0xFFBFE9FF));
    case ObjKind.tree:
      final canopy = _mix(_leaf, c, 0.5);
      a.cyl(0.5, 0.5, 0.07, 0, 0.45, _darkWood, 6);
      a.ball(0.5, 0.5, 0.78, 0.33, canopy);
      a.ball(0.36, 0.58, 0.6, 0.2, _mix(canopy, _white, 0.12));
      a.ball(0.62, 0.4, 1.02, 0.18, _mix(canopy, _white, 0.2));
    case ObjKind.bush:
      final g = _mix(_leaf, c, 0.45);
      a.ball(0.42, 0.5, 0.2, 0.24, g);
      a.ball(0.62, 0.42, 0.18, 0.18, _mix(g, shadowTint, 0.1));
      a.ball(0.55, 0.62, 0.24, 0.16, _mix(g, _white, 0.15));
    case ObjKind.rock:
      final s = _mix(_stone, c, 0.35);
      a.prism(const [(0.2, 0.35), (0.45, 0.18), (0.75, 0.3), (0.8, 0.62), (0.52, 0.82), (0.24, 0.66)], 0, 0.22, s);
      a.prism(const [(0.32, 0.38), (0.5, 0.28), (0.66, 0.4), (0.62, 0.6), (0.4, 0.62)], 0.22, 0.4, _mix(s, _white, 0.15));
    case ObjKind.water:
      final w = _mix(const Color(0xFF7CC8F2), c, 0.3);
      a.box(0, 0, 1, 1, 0, 0.05, w);
      a.box(0.2, 0.3, 0.5, 0.34, 0.05, 0.055, _mix(w, _white, 0.6));
      a.box(0.5, 0.64, 0.8, 0.68, 0.05, 0.055, _mix(w, _white, 0.6));
    case ObjKind.path:
      final p = _mix(const Color(0xFFEDE3D2), c, 0.3);
      a.box(0, 0, 1, 1, 0, 0.03, p);
      for (final (x, y) in [(0.12, 0.14), (0.56, 0.2), (0.3, 0.56), (0.66, 0.62)]) {
        a.box(x, y, x + 0.28, y + 0.24, 0.03, 0.06, _mix(p, _white, 0.35));
      }
    case ObjKind.fence:
      for (final x in [0.06, 0.47, 0.88]) {
        a.box(x, 0.02, x + 0.07, 0.1, 0, 0.5, c);
      }
      a.box(0, 0.04, 1, 0.08, 0.14, 0.2, c);
      a.box(0, 0.04, 1, 0.08, 0.32, 0.38, c);
    case ObjKind.cloud:
      final w = _mix(_white, c, 0.3);
      a.ball(0.38, 0.5, 1.0, 0.2, w);
      a.ball(0.6, 0.48, 1.06, 0.24, _mix(w, _white, 0.4));
      a.ball(0.72, 0.6, 0.94, 0.15, w);
  }
  return a;
}

/// Panels and floor-level objects cast no blob shadow at the cell centre.
const _flat = {ObjKind.wall, ObjKind.door, ObjKind.window, ObjKind.painting, ObjKind.balcony, ObjKind.fence, ObjKind.floor, ObjKind.path, ObjKind.water, ObjKind.rug, ObjKind.bridge, ObjKind.stairs};

final _artCache = <(ObjKind, int), _Art>{};
_Art _art(ObjKind k, Color c) => _artCache.putIfAbsent((k, c.toARGB32()), () => _build(k, c));

const _view = (1.0, 1.0, 1.25);
const _light = (0.55, 0.25, 0.8);

double _dot(V3 a, V3 b) => a.$1 * b.$1 + a.$2 * b.$2 + a.$3 * b.$3;

Color _shade(Color c, V3 n) {
  final b = 0.7 + 0.35 * _dot(n, _light);
  return b >= 0.95 ? _mix(c, _white, (b - 0.95) * 1.5) : _mix(shadowTint, c, b.clamp(0.0, 1.0));
}

/// Draws one object standing on cell ([gx], [gy]).
///
/// [angle] is the rotation in quarter turns (fractional while animating);
/// [lift] raises it (dragging, preview drop); [scale] pops it in.
void drawObject(
  Canvas canvas,
  Iso iso,
  ObjKind kind,
  Color color,
  double gx,
  double gy, {
  double angle = 0,
  double lift = 0,
  double scale = 1,
  double opacity = 1,
  bool shadow = true,
}) {
  final art = _art(kind, color);
  final a = angle * pi / 2, ca = cos(a), sa = sin(a);
  V3 world(V3 p) {
    final dx = (p.$1 - 0.5) * scale, dy = (p.$2 - 0.5) * scale;
    return (gx + 0.5 + dx * ca - dy * sa, gy + 0.5 + dx * sa + dy * ca, p.$3 * scale + lift);
  }

  if (shadow && !_flat.contains(kind)) {
    final c = iso.p(gx + 0.5, gy + 0.5);
    final shrink = 1 / (1 + lift);
    canvas.drawOval(
      Rect.fromCenter(center: c, width: iso.tw * 0.5 * scale * shrink, height: iso.tw * 0.25 * scale * shrink),
      Paint()..color = shadowTint.withValues(alpha: 0.12 * opacity),
    );
  }
  final ordered = [...art.prims]
    ..sort((p, q) {
      final pc = world(p.centre), qc = world(q.centre);
      final d = (pc.$1 + pc.$2) - (qc.$1 + qc.$2);
      return d.abs() > 0.02 ? d.sign.toInt() : pc.$3.compareTo(qc.$3);
    });
  final paint = Paint()..isAntiAlias = true;
  final edge = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = max(0.6, iso.tw / 90)
    ..strokeJoin = StrokeJoin.round;
  for (final prim in ordered) {
    final b = prim.ball;
    if (b != null) {
      final w = world(b);
      final centre = iso.p(w.$1, w.$2, w.$3);
      final r = prim.radius * scale * iso.tw * 0.72;
      final c = prim.ballColor!;
      paint.shader = Gradient.radial(
        centre.translate(-r * 0.35, -r * 0.4),
        r * 1.5,
        [_mix(c, _white, 0.35).withValues(alpha: opacity), c.withValues(alpha: opacity), _mix(c, shadowTint, 0.35).withValues(alpha: opacity)],
        const [0, 0.5, 1],
      );
      canvas.drawCircle(centre, r, paint);
      paint.shader = null;
      continue;
    }
    final wc = world(prim.centre);
    for (var i = 0; i < prim.faces.length; i++) {
      final pts = [for (final v in prim.faces[i]) world(v)];
      // Normal from the first three corners, flipped to point away from the solid.
      final u = (pts[1].$1 - pts[0].$1, pts[1].$2 - pts[0].$2, pts[1].$3 - pts[0].$3);
      final v = (pts[2].$1 - pts[0].$1, pts[2].$2 - pts[0].$2, pts[2].$3 - pts[0].$3);
      var n = (u.$2 * v.$3 - u.$3 * v.$2, u.$3 * v.$1 - u.$1 * v.$3, u.$1 * v.$2 - u.$2 * v.$1);
      final len = sqrt(_dot(n, n));
      if (len < 1e-9) continue;
      n = (n.$1 / len, n.$2 / len, n.$3 / len);
      final fc = _centroid(pts);
      if (_dot(n, (fc.$1 - wc.$1, fc.$2 - wc.$2, fc.$3 - wc.$3)) < 0) n = (-n.$1, -n.$2, -n.$3);
      if (_dot(n, _view) <= 0) continue;
      final path = Path();
      for (var j = 0; j < pts.length; j++) {
        final s = iso.p(pts[j].$1, pts[j].$2, pts[j].$3);
        j == 0 ? path.moveTo(s.dx, s.dy) : path.lineTo(s.dx, s.dy);
      }
      path.close();
      final col = _shade(prim.colors[i], n);
      canvas.drawPath(path, paint..color = col.withValues(alpha: opacity));
      if (!prim.smooth) canvas.drawPath(path, edge..color = _mix(col, shadowTint, 0.3).withValues(alpha: 0.3 * opacity));
    }
  }
}

/// Recorded pictures of resting objects, so a still board costs little to draw.
class ArtCache {
  final _pics = <(ObjKind, int, int, int), Picture>{};
  double _tw = 0;

  void draw(Canvas canvas, Iso iso, ObjKind k, Color c, int x, int y, int rot) {
    if (iso.tw != _tw) clear();
    _tw = iso.tw;
    final key = (k, c.toARGB32(), rot % k.rotPeriod, 0);
    final pic = _pics[key] ??= () {
      final rec = PictureRecorder();
      drawObject(Canvas(rec), Iso(iso.tw, Offset.zero), k, c, 0, 0, angle: (rot % k.rotPeriod).toDouble());
      return rec.endRecording();
    }();
    if (_pics.length > 240) {
      _pics.remove(_pics.keys.first)?.dispose();
    }
    final o = iso.p(x.toDouble(), y.toDouble());
    canvas.save();
    canvas.translate(o.dx, o.dy);
    canvas.drawPicture(pic);
    canvas.restore();
  }

  void clear() {
    for (final p in _pics.values) {
      p.dispose();
    }
    _pics.clear();
  }
}
