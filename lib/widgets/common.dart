import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/theme.dart';
import '../game/components/object_art.dart';
import '../models/object_model.dart';
import '../services/audio_service.dart';
import '../services/local_storage_service.dart';

void tapFeedback([Sfx s = Sfx.click]) {
  AudioService.instance.play(s);
  if (LocalStorageService.instance.haptics) HapticFeedback.selectionClick();
}

bool reduceMotion(BuildContext context) => LocalStorageService.instance.reducedMotion || MediaQuery.of(context).disableAnimations;

/// Pastel sky with slow drifting clouds.
class SkyBackdrop extends StatefulWidget {
  const SkyBackdrop({super.key, this.world = 1, required this.child});
  final int world;
  final Widget child;

  @override
  State<SkyBackdrop> createState() => _SkyBackdropState();
}

class _SkyBackdropState extends State<SkyBackdrop> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 60))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = reduceMotion(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(child: CustomPaint(painter: _SkyPainter(still ? null : _c, WorldTheme.of(widget.world)))),
        widget.child,
      ],
    );
  }
}

class _SkyPainter extends CustomPainter {
  _SkyPainter(this.anim, this.theme) : super(repaint: anim);
  final Animation<double>? anim;
  final WorldTheme theme;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: theme.sky).createShader(rect));
    canvas.drawCircle(
      Offset(size.width * 0.82, size.height * 0.12),
      size.width * 0.32,
      Paint()
        ..shader = RadialGradient(colors: [Colors.white.withValues(alpha: 0.7), Colors.white.withValues(alpha: 0)])
            .createShader(Rect.fromCircle(center: Offset(size.width * 0.82, size.height * 0.12), radius: size.width * 0.32)),
    );
    final t = anim?.value ?? 0.2;
    final rng = Random(4);
    final p = Paint()..color = Colors.white.withValues(alpha: 0.55);
    for (var i = 0; i < 6; i++) {
      final speed = 0.5 + rng.nextDouble();
      final w = size.width * (0.18 + rng.nextDouble() * 0.16);
      final x = ((rng.nextDouble() + t * speed) % 1.3 - 0.15) * size.width;
      final y = size.height * (0.06 + rng.nextDouble() * 0.85);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, y), width: w, height: w * 0.28), Radius.circular(w)), p);
      canvas.drawCircle(Offset(x - w * 0.12, y - w * 0.1), w * 0.17, p);
      canvas.drawCircle(Offset(x + w * 0.12, y - w * 0.07), w * 0.13, p);
    }
  }

  @override
  bool shouldRepaint(_SkyPainter old) => old.theme != theme;
}

/// Chunky pill button with a soft 3D lip that presses down.
class PillButton extends StatefulWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color = AppColors.coral,
    this.width = 260,
    this.height = 58,
    this.textColor = Colors.white,
  });
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final Color color;
  final Color textColor;
  final double width, height;

  @override
  State<PillButton> createState() => _PillButtonState();
}

class _PillButtonState extends State<PillButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final c = enabled ? widget.color : const Color(0xFFCFCBDD);
    final lip = Color.lerp(c, AppColors.ink, 0.25)!;
    final depth = _down ? 1.5 : 5.0;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: enabled
            ? () {
                tapFeedback();
                widget.onPressed!();
              }
            : null,
        child: SizedBox(
          width: widget.width,
          height: widget.height + 5,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: widget.height,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: lip, borderRadius: BorderRadius.circular(widget.height / 2)),
                ),
              ),
              AnimatedPositioned(
                duration: const Duration(milliseconds: 90),
                curve: Curves.easeOut,
                left: 0,
                right: 0,
                top: 5 - depth,
                height: widget.height,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(widget.height / 2),
                    gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color.lerp(c, Colors.white, 0.22)!, c]),
                    boxShadow: [BoxShadow(color: c.withValues(alpha: 0.35), blurRadius: 16, offset: const Offset(0, 8))],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (widget.icon != null) ...[Icon(widget.icon, color: widget.textColor, size: 24), const SizedBox(width: 10)],
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            widget.label,
                            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: widget.textColor, letterSpacing: 0.3),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Round white icon button, 48×48 minimum target.
class RoundButton extends StatelessWidget {
  const RoundButton({super.key, required this.icon, required this.tooltip, required this.onPressed, this.color = AppColors.ink, this.badge, this.size = 48});
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color color;
  final String? badge;
  final double size;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: Colors.white.withValues(alpha: onPressed == null ? 0.5 : 0.92),
          shape: const CircleBorder(),
          elevation: 0,
          shadowColor: AppColors.ink.withValues(alpha: 0.2),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed == null
                ? null
                : () {
                    tapFeedback();
                    onPressed!();
                  },
            child: SizedBox(
              width: size,
              height: size,
              child: Icon(icon, color: onPressed == null ? color.withValues(alpha: 0.35) : color, size: size * 0.5),
            ),
          ),
        ),
        if (badge != null)
          Positioned(
            right: -4,
            top: -4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.coral,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: Text(
                badge!,
                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
              ),
            ),
          ),
      ],
    ),
  );
}

class StarRow extends StatelessWidget {
  const StarRow({super.key, required this.stars, this.size = 16});
  final int stars;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$stars of 3 stars',
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++)
          Icon(
            i < stars ? Icons.star_rounded : Icons.star_outline_rounded,
            size: size,
            color: i < stars ? AppColors.gold : AppColors.inkSoft.withValues(alpha: 0.4),
          ),
      ],
    ),
  );
}

/// Coin or hint counter chip.
class StatChip extends StatelessWidget {
  const StatChip({super.key, required this.icon, required this.value, required this.color, required this.label});
  final IconData icon;
  final String value, label;
  final Color color;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$value $label',
    excludeSemantics: true,
    child: Container(
      height: 36,
      padding: const EdgeInsets.fromLTRB(6, 0, 12, 0),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.9), borderRadius: BorderRadius.circular(18)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: color,
            child: Icon(icon, size: 15, color: Colors.white),
          ),
          const SizedBox(width: 6),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
        ],
      ),
    ),
  );
}

/// Soft white card.
class SoftCard extends StatelessWidget {
  const SoftCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.color = AppColors.card});
  final Widget child;
  final EdgeInsets padding;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(24),
      boxShadow: [BoxShadow(color: AppColors.ink.withValues(alpha: 0.08), blurRadius: 24, offset: const Offset(0, 10))],
    ),
    // Own Material so ListTiles inside show their ink.
    child: Material(type: MaterialType.transparency, child: child),
  );
}

/// Screen with sky, back button and title.
class AppPage extends StatelessWidget {
  const AppPage({super.key, required this.title, required this.child, this.world = 1, this.actions = const []});
  final String title;
  final Widget child;
  final int world;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SkyBackdrop(
      world: world,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
              child: Row(
                children: [
                  RoundButton(icon: Icons.arrow_back_rounded, tooltip: 'Back', onPressed: () => Navigator.of(context).maybePop()),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: AppColors.ink),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  ...actions,
                ],
              ),
            ),
            Expanded(child: child),
          ],
        ),
      ),
    ),
  );
}

class Constrained extends StatelessWidget {
  const Constrained({super.key, required this.child, this.maxWidth = 560});
  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    ),
  );
}

/// One object drawn by the real art engine, for trays and decorations.
class ObjectThumb extends StatelessWidget {
  const ObjectThumb({super.key, required this.kind, this.color = 0, this.size = 56, this.rot = 0});
  final ObjKind kind;
  final int color;
  final double size;
  final int rot;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(size: Size.square(size), painter: _ThumbPainter(kind, color, rot)),
  );
}

class _ThumbPainter extends CustomPainter {
  _ThumbPainter(this.kind, this.color, this.rot);
  final ObjKind kind;
  final int color, rot;

  @override
  void paint(Canvas canvas, Size size) {
    final tw = size.width * 0.95;
    final iso = Iso(tw, Offset(size.width / 2, size.height * 0.66 - tw / 4));
    drawObject(canvas, iso, kind, paintColor(color), 0, 0, angle: rot.toDouble());
  }

  @override
  bool shouldRepaint(_ThumbPainter old) => old.kind != kind || old.color != color || old.rot != rot;
}

/// A small finished scene on an island, used for the logo and world cards.
class MiniScene extends StatefulWidget {
  const MiniScene({super.key, required this.pieces, required this.cols, required this.rows, this.world = 1, this.bob = true});
  final List<Piece> pieces;
  final int cols, rows, world;
  final bool bob;

  @override
  State<MiniScene> createState() => _MiniSceneState();
}

class _MiniSceneState extends State<MiniScene> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 4));

  @override
  void initState() {
    super.initState();
    if (widget.bob) _c.repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = reduceMotion(context) || !widget.bob;
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, child) => Transform.translate(offset: Offset(0, still ? 0 : (Curves.easeInOut.transform(_c.value) - 0.5) * 8), child: child),
        child: CustomPaint(painter: _ScenePainter(widget), size: Size.infinite),
      ),
    );
  }
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.w);
  final MiniScene w;

  @override
  void paint(Canvas canvas, Size size) {
    final span = (w.cols + w.rows) / 2;
    final tw = min(size.width * 0.9 / span, size.height * 0.85 / (span / 2 + 1.4));
    final theme = WorldTheme.of(w.world);
    final iso = Iso(tw, Offset(size.width / 2 + (w.rows - w.cols) * tw / 4, size.height / 2 - span * tw / 4 + tw * 0.25));
    final c = w.cols.toDouble(), r = w.rows.toDouble();
    Path poly(List<Offset> pts) {
      final p = Path()..moveTo(pts[0].dx, pts[0].dy);
      for (final o in pts.skip(1)) {
        p.lineTo(o.dx, o.dy);
      }
      return p..close();
    }

    final paint = Paint();
    final tip = iso.p(c / 2 + 0.5, r / 2 + 0.5, -0.4 - (c + r) * 0.2 - 0.3);
    canvas.drawPath(poly([iso.p(0, r, -0.4), iso.p(c, r, -0.4), iso.p(c, 0, -0.4), tip]), paint..color = Color.lerp(theme.side, AppColors.ink, 0.4)!);
    canvas.drawPath(poly([iso.p(0, r), iso.p(c, r), iso.p(c, r, -0.4), iso.p(0, r, -0.4)]), paint..color = Color.lerp(theme.side, AppColors.ink, 0.12)!);
    canvas.drawPath(poly([iso.p(c, 0), iso.p(c, r), iso.p(c, r, -0.4), iso.p(c, 0, -0.4)]), paint..color = theme.side);
    canvas.drawPath(poly([iso.p(0, 0), iso.p(c, 0), iso.p(c, r), iso.p(0, r)]), paint..color = theme.top);
    final sorted = [...w.pieces]..sort((a, b) => (a.x + a.y).compareTo(b.x + b.y));
    for (final p in sorted) {
      drawObject(canvas, iso, p.kind, paintColor(p.color), p.x.toDouble(), p.y.toDouble(), angle: p.rot.toDouble());
    }
  }

  @override
  bool shouldRepaint(_ScenePainter old) => old.w.pieces != w.pieces;
}

/// Logo scene: a little cottage on a floating island.
const logoScene = [
  Piece(x: 0, y: 0, kind: ObjKind.wall, color: 0),
  Piece(x: 1, y: 0, kind: ObjKind.window, color: 0),
  Piece(x: 0, y: 1, kind: ObjKind.door, color: 3, rot: 3),
  Piece(x: 2, y: 0, kind: ObjKind.tree, color: 4),
  Piece(x: 1, y: 1, kind: ObjKind.sofa, color: 2, rot: 2),
  Piece(x: 2, y: 2, kind: ObjKind.flower, color: 5),
  Piece(x: 0, y: 2, kind: ObjKind.lamp, color: 1),
  Piece(x: 2, y: 1, kind: ObjKind.roof, color: 1, rot: 1),
];
