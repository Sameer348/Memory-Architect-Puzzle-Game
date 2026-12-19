import 'dart:math';

import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../game/systems/evaluation_system.dart';
import '../../models/level_model.dart';
import '../../services/audio_service.dart';
import '../../widgets/common.dart';
import '../levels/levels_screen.dart' show modeIcon;

/// Dimmed full-screen layer with a centred card.
class _Scrim extends StatelessWidget {
  const _Scrim({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.ink.withValues(alpha: 0.35),
    child: SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Constrained(maxWidth: 420, child: child),
        ),
      ),
    ),
  );
}

class IntroCard extends StatelessWidget {
  const IntroCard({super.key, required this.level, required this.onStart, required this.onBack, this.daily = false});
  final Level level;
  final VoidCallback onStart, onBack;
  final bool daily;

  @override
  Widget build(BuildContext context) {
    final theme = WorldTheme.of(level.world);
    return _Scrim(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Duration(milliseconds: reduceMotion(context) ? 0 : 420),
        curve: Curves.easeOutBack,
        builder: (_, t, child) => Transform.scale(
          scale: 0.9 + 0.1 * t,
          child: Opacity(opacity: t.clamp(0, 1), child: child),
        ),
        child: SoftCard(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: theme.accent.withValues(alpha: 0.25),
                child: Icon(modeIcon(level.mode), color: AppColors.ink, size: 30),
              ),
              const SizedBox(height: 12),
              Text(
                daily ? 'DAILY CHALLENGE' : level.mode.title.toUpperCase(),
                style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2, fontSize: 12, color: AppColors.inkSoft),
              ),
              const SizedBox(height: 4),
              Text(
                level.name,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              Text(
                level.mode.blurb,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 15, color: AppColors.inkSoft),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  _fact(Icons.widgets_rounded, '${level.pieces.length} objects'),
                  _fact(Icons.visibility_rounded, '${level.preview}s to observe'),
                  if (level.time > 0) _fact(Icons.timer_rounded, '${level.time}s to build'),
                  if (level.stages > 1) _fact(Icons.layers_rounded, '${level.stages} stages'),
                  if (level.isRoom) _fact(Icons.wallpaper_rounded, 'walls & floor count'),
                ],
              ),
              const SizedBox(height: 20),
              PillButton(label: 'Start observing', icon: Icons.visibility_rounded, width: double.infinity, onPressed: onStart),
              TextButton(onPressed: onBack, child: const Text('Back')),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fact(IconData i, String t) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(color: const Color(0xFFF3EFFA), borderRadius: BorderRadius.circular(14)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(i, size: 16, color: AppColors.inkSoft),
        const SizedBox(width: 5),
        Text(t, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
      ],
    ),
  );
}

class PauseMenu extends StatelessWidget {
  const PauseMenu({super.key, required this.onResume, required this.onRestart, required this.onQuit});
  final VoidCallback onResume, onRestart, onQuit;

  @override
  Widget build(BuildContext context) => _Scrim(
    child: SoftCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Paused', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
          const SizedBox(height: 18),
          PillButton(label: 'Resume', icon: Icons.play_arrow_rounded, width: double.infinity, onPressed: onResume),
          const SizedBox(height: 10),
          PillButton(label: 'Restart', icon: Icons.replay_rounded, color: AppColors.blue, width: double.infinity, onPressed: onRestart),
          const SizedBox(height: 10),
          PillButton(label: 'Quit level', icon: Icons.logout_rounded, color: const Color(0xFFB7B3CF), width: double.infinity, onPressed: onQuit),
        ],
      ),
    ),
  );
}

/// "Observe" pill with a draining countdown ring.
class ObserveBadge extends StatelessWidget {
  const ObserveBadge({super.key, required this.progress, required this.seconds, this.stage});
  final Animation<double> progress;
  final int seconds;
  final String? stage;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: progress,
    builder: (context, _) {
      final left = ((1 - progress.value) * seconds).ceil();
      return Semantics(
        liveRegion: true,
        label: 'Observe. $left seconds left',
        excludeSemantics: true,
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 6, 16, 6),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(30),
            boxShadow: [BoxShadow(color: AppColors.ink.withValues(alpha: 0.1), blurRadius: 14)],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 44,
                height: 44,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircularProgressIndicator(
                      value: 1 - progress.value,
                      strokeWidth: 5,
                      color: left <= 3 ? AppColors.coral : AppColors.mint,
                      backgroundColor: const Color(0xFFEDE8F6),
                    ),
                    TweenAnimationBuilder<double>(
                      key: ValueKey(left),
                      tween: Tween(begin: 1.4, end: 1),
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutBack,
                      builder: (_, s, child) => Transform.scale(scale: s, child: child),
                      child: Text('$left', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('OBSERVE', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2)),
                  Text(
                    stage == null ? 'Remember every detail' : 'Stage $stage',
                    style: const TextStyle(fontSize: 12, color: AppColors.inkSoft, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

class TimerPill extends StatelessWidget {
  const TimerPill({super.key, required this.controller, required this.seconds});
  final Animation<double> controller;
  final int seconds;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (_, _) {
      final left = ((1 - controller.value) * seconds).ceil();
      final urgent = left <= 10;
      return Semantics(
        label: '$left seconds left',
        excludeSemantics: true,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(color: urgent ? AppColors.coral : Colors.white, borderRadius: BorderRadius.circular(20)),
          child: Row(
            children: [
              Icon(Icons.timer_rounded, size: 18, color: urgent ? Colors.white : AppColors.ink),
              const SizedBox(width: 4),
              Text(
                '${left ~/ 60}:${(left % 60).toString().padLeft(2, '0')}',
                style: TextStyle(fontWeight: FontWeight.w900, color: urgent ? Colors.white : AppColors.ink, fontFeatures: const [FontFeature.tabularFigures()]),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class BuildBanner extends StatelessWidget {
  const BuildBanner({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1000),
      builder: (_, t, child) {
        final inT = Curves.easeOutBack.transform((t / 0.35).clamp(0, 1));
        final out = t > 0.75 ? (1 - (t - 0.75) / 0.25) : 1.0;
        return Opacity(
          opacity: out.clamp(0, 1),
          child: Transform.scale(scale: 0.6 + 0.4 * inT, child: child),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
        decoration: BoxDecoration(color: AppColors.navy, borderRadius: BorderRadius.circular(30)),
        child: const Text(
          'Now build it!',
          style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900),
        ),
      ),
    ),
  );
}

class CompareToggle extends StatelessWidget {
  const CompareToggle({super.key, required this.original, required this.onChanged});
  final bool original;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SegmentedButton<bool>(
    style: SegmentedButton.styleFrom(backgroundColor: Colors.white, selectedBackgroundColor: AppColors.navy, selectedForegroundColor: Colors.white),
    segments: const [
      ButtonSegment(value: false, label: Text('Your build'), icon: Icon(Icons.construction_rounded)),
      ButtonSegment(value: true, label: Text('Original'), icon: Icon(Icons.visibility_rounded)),
    ],
    selected: {original},
    onSelectionChanged: (s) {
      tapFeedback();
      onChanged(s.first);
    },
  );
}

/// Animated hand + one short line per tutorial step.
class TutorialHint extends StatefulWidget {
  const TutorialHint({super.key, required this.step, this.onClose});

  /// -1 = observe step shown during the preview.
  final int step;
  final VoidCallback? onClose;

  @override
  State<TutorialHint> createState() => _TutorialHintState();
}

class _TutorialHintState extends State<TutorialHint> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  static const _text = {
    -1: ('Watch closely', 'Remember each object, its colour and which way it faces.'),
    0: ('Pick, then tap', 'Choose an object below, then tap the tile where it stood.'),
    1: ('Drag to move', 'Press an object and drag it to another tile.'),
    2: ('Rotate', 'Tap an object, then the rotate button to turn it.'),
    3: ('Paint', 'Select an object, open Paint and pick its colour.'),
    4: ('Compare', 'Happy with it? Tap Done to compare with the original.'),
  };

  static const _icons = {
    -1: Icons.visibility_rounded,
    0: Icons.touch_app_rounded,
    1: Icons.pan_tool_alt_rounded,
    2: Icons.rotate_right_rounded,
    3: Icons.palette_rounded,
    4: Icons.check_circle_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final (title, body) = _text[widget.step] ?? _text[0]!;
    final still = reduceMotion(context);
    return Semantics(
      liveRegion: true,
      label: '$title. $body',
      child: SoftCard(
        padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
        child: Row(
          children: [
            AnimatedBuilder(
              animation: _c,
              builder: (_, child) {
                final t = still ? 0.0 : _c.value;
                final dx = widget.step == 1 ? sin(t * pi * 2) * 10 : 0.0;
                final dy = widget.step == 1 ? 0.0 : -((sin(t * pi * 2) + 1) * 4);
                final turn = widget.step == 2 ? t : 0.0;
                return Transform.translate(
                  offset: Offset(dx, dy),
                  child: Transform.rotate(angle: turn * pi * 2, child: child),
                );
              },
              child: CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.gold.withValues(alpha: 0.3),
                child: Icon(_icons[widget.step] ?? Icons.touch_app_rounded, color: AppColors.ink, size: 26),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                  Text(body, style: const TextStyle(fontSize: 13, color: AppColors.inkSoft)),
                ],
              ),
            ),
            if (widget.onClose != null) IconButton(tooltip: 'Dismiss tip', onPressed: widget.onClose, icon: const Icon(Icons.close_rounded)),
          ],
        ),
      ),
    );
  }
}

enum HintKind { reveal, peek, spot, colors }

class HintSheet extends StatelessWidget {
  const HintSheet({super.key, required this.hints, required this.free, required this.onPick});
  final int hints;
  final bool free;
  final void Function(HintKind) onPick;

  @override
  Widget build(BuildContext context) {
    final can = free || hints > 0;
    Widget tile(HintKind k, IconData i, String t, String d) => ListTile(
      enabled: can,
      leading: CircleAvatar(
        backgroundColor: AppColors.gold.withValues(alpha: 0.3),
        child: Icon(i, color: AppColors.ink),
      ),
      title: Text(t, style: const TextStyle(fontWeight: FontWeight.w800)),
      subtitle: Text(d),
      trailing: Text(free ? 'FREE' : '1 💡', style: const TextStyle(fontWeight: FontWeight.w900)),
      onTap: () => onPick(k),
    );
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(8, 14, 8, 12 + MediaQuery.of(context).padding.bottom),
      child: Material(
        type: MaterialType.transparency,
        // Scrolls on short phones, where a bottom sheet is capped at 9/16 of the screen.
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(free ? 'Hints are free while you learn' : 'Hints: $hints left', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
              if (!can) const Padding(padding: EdgeInsets.all(8), child: Text('Earn hints with 3-star levels and daily challenges.')),
              tile(HintKind.reveal, Icons.auto_fix_high_rounded, 'Reveal an object', 'Places one correct object for you'),
              tile(HintKind.peek, Icons.visibility_rounded, 'Quick peek', 'See the original for two seconds'),
              tile(HintKind.spot, Icons.my_location_rounded, 'Highlight a spot', 'Shows a tile that still needs work'),
              tile(HintKind.colors, Icons.palette_rounded, 'Reveal colours', 'Shows every colour for a moment'),
            ],
          ),
        ),
      ),
    );
  }
}

/// Score, stars, coins and the next action.
class ResultCard extends StatefulWidget {
  const ResultCard({
    super.key,
    required this.result,
    required this.mode,
    required this.coins,
    required this.newBest,
    required this.isLast,
    required this.onNext,
    required this.onRetry,
    required this.onLevels,
  });
  final Evaluation result;
  final GameMode mode;
  final int coins;
  final bool newBest, isLast;
  final VoidCallback onNext, onRetry, onLevels;

  @override
  State<ResultCard> createState() => _ResultCardState();
}

class _ResultCardState extends State<ResultCard> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1900));
  int _starsShown = 0;

  @override
  void initState() {
    super.initState();
    _c.addListener(() {
      // Stars land one by one after the percentage counts up.
      final want = ((_c.value - 0.45) / 0.15).floor().clamp(0, widget.result.stars);
      if (want > _starsShown) {
        setState(() => _starsShown = want);
        AudioService.instance.play(Sfx.star);
      }
    });
    _c.forward();
    if (widget.coins > 0) Future<void>.delayed(const Duration(milliseconds: 1500), () => AudioService.instance.play(Sfx.coin));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.result;
    final pass = r.passed;
    if (reduceMotion(context) && _c.isAnimating) {
      _c.value = 1;
      _starsShown = r.stars;
    }
    return Container(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 12 + MediaQuery.of(context).padding.bottom * 0.6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [BoxShadow(color: AppColors.ink.withValues(alpha: 0.12), blurRadius: 24, offset: const Offset(0, -6))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(pass ? 'Level Complete!' : 'Not quite…', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < 3; i++)
                AnimatedScale(
                  scale: i < _starsShown ? 1 : 0.7,
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.elasticOut,
                  child: Icon(
                    i < _starsShown ? Icons.star_rounded : Icons.star_outline_rounded,
                    size: i == 1 ? 54 : 44,
                    color: i < _starsShown ? AppColors.gold : const Color(0xFFDAD5E8),
                  ),
                ),
            ],
          ),
          AnimatedBuilder(
            animation: _c,
            builder: (_, _) {
              final t = Curves.easeOutCubic.transform((_c.value / 0.45).clamp(0, 1));
              return Text(
                '${(r.percent * t).round()}% accurate',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.navy),
              );
            },
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: [
              if (widget.mode != GameMode.color) _chip(Icons.widgets_rounded, 'Objects ${r.correctType}/${r.total}', AppColors.blue),
              _chip(Icons.palette_rounded, 'Colours ${r.correctColor}/${r.total}', AppColors.lavender),
              if (r.extras > 0) _chip(Icons.add_circle_outline_rounded, '${r.extras} extra', AppColors.coral),
              if (widget.coins > 0) _chip(Icons.toll_rounded, '+${widget.coins} coins', AppColors.gold),
              if (widget.newBest) _chip(Icons.emoji_events_rounded, 'New best!', AppColors.mint),
            ],
          ),
          if (!pass)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'You need ${(thresholds(widget.mode)[0] * 100).round()}% to pass. Check the original, then try again.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.inkSoft),
              ),
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              RoundButton(icon: Icons.grid_view_rounded, tooltip: 'Levels', onPressed: widget.onLevels),
              const SizedBox(width: 8),
              RoundButton(icon: Icons.replay_rounded, tooltip: 'Replay', onPressed: widget.onRetry),
              const SizedBox(width: 12),
              Expanded(
                child: pass
                    ? PillButton(
                        label: widget.isLast ? 'Done' : 'Next level',
                        icon: Icons.arrow_forward_rounded,
                        width: double.infinity,
                        height: 54,
                        onPressed: widget.onNext,
                      )
                    : PillButton(
                        label: 'Try again',
                        icon: Icons.replay_rounded,
                        color: AppColors.blue,
                        width: double.infinity,
                        height: 54,
                        onPressed: widget.onRetry,
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip(IconData i, String t, Color c) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(color: c.withValues(alpha: 0.22), borderRadius: BorderRadius.circular(14)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(i, size: 15, color: AppColors.ink),
        const SizedBox(width: 4),
        Text(t, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
      ],
    ),
  );
}

/// Short burst of pastel confetti.
class Confetti extends StatefulWidget {
  const Confetti({super.key});

  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600))..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _ConfettiPainter(_c), size: Size.infinite);
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.a) : super(repaint: a);
  final Animation<double> a;
  static const _cols = [AppColors.coral, AppColors.gold, AppColors.mint, AppColors.blue, AppColors.lavender];

  @override
  void paint(Canvas canvas, Size size) {
    final t = a.value;
    if (t >= 1) return;
    final rng = Random(2);
    final p = Paint();
    for (var i = 0; i < 70; i++) {
      final vx = (rng.nextDouble() - 0.5) * size.width * 1.1;
      final vy = -size.height * (0.5 + rng.nextDouble() * 0.6);
      final x = size.width / 2 + vx * t;
      final y = size.height * 0.55 + vy * t + size.height * 1.3 * t * t;
      p.color = _cols[i % 5].withValues(alpha: (1 - t).clamp(0, 1));
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(t * 12 + i);
      canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-5, -3, 10, 6), const Radius.circular(2)), p);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => false;
}
