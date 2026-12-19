import 'dart:math';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../game/levels/level_loader.dart';
import '../../game/memory_architect_game.dart';
import '../../game/systems/building_system.dart';
import '../../game/systems/evaluation_system.dart';
import '../../models/level_model.dart';
import '../../models/object_model.dart';
import '../../services/audio_service.dart';
import '../../services/local_storage_service.dart';
import '../../widgets/common.dart';
import 'build_panel.dart';
import 'overlays.dart';

enum Phase { intro, preview, build, result }

class GameplayScreen extends StatefulWidget {
  const GameplayScreen({super.key, required this.level, this.dailyKey});
  final Level level;

  /// Set for the daily challenge (yyyy-mm-dd).
  final String? dailyKey;

  @override
  State<GameplayScreen> createState() => _GameplayScreenState();
}

class _GameplayScreenState extends State<GameplayScreen> with TickerProviderStateMixin {
  Level get level => widget.level;
  final store = LocalStorageService.instance;
  late final MemoryArchitectGame game;
  late BuildSession session;
  late final AnimationController _preview = AnimationController(vsync: this)..addStatusListener(_onPreviewStatus);
  late final AnimationController _timer = AnimationController(vsync: this)..addStatusListener(_onTimerStatus);
  late final _life = AppLifecycleListener(
    onHide: () {
      if (!_paused && (phase == Phase.preview || phase == Phase.build)) _pause();
    },
  );

  Phase phase = Phase.intro;
  int stage = 0;
  bool _paused = false;
  bool _banner = false;
  Evaluation? result;
  int coins = 0;
  bool newBest = false;
  int _lastTick = -1;
  int _tutorialStep = -1;

  int get stages => level.stages;
  bool get freeHints => level.tutorial != null;
  bool get colorMode => level.mode == GameMode.color;

  @override
  void initState() {
    super.initState();
    _life;
    game = MemoryArchitectGame(cols: level.cols, rows: level.rows, theme: WorldTheme.of(level.world), reducedMotion: store.reducedMotion);
    game.board
      ..roomMode = level.isRoom
      ..onBlocked = () {
        if (store.haptics) HapticFeedback.mediumImpact();
      }
      ..showPreview(const []);
    session = _newSession();
    _timer.addListener(_onTimerTick);
  }

  BuildSession _newSession() {
    final s = BuildSession(
      cols: level.cols,
      rows: level.rows,
      paintLocked: colorMode,
      // Colour Memory: every shape stands ready, unpainted.
      start: colorMode ? [for (final p in level.pieces) Piece(x: p.x, y: p.y, kind: p.kind, color: -1, rot: p.rot, locked: true)] : const [],
    );
    s.addListener(_onSessionEvent);
    return s;
  }

  @override
  void dispose() {
    _life.dispose();
    _preview.dispose();
    _timer.dispose();
    session.removeListener(_onSessionEvent);
    session.dispose();
    super.dispose();
  }

  List<Piece> _stagePieces(int s) => level.pieces.where((p) => p.stage == s).toList();
  List<Piece> _upTo(int s) => level.pieces.where((p) => p.stage <= s).toList();

  // ---------------------------------------------------------------- flow

  void _startPreview() {
    AudioService.instance.play(Sfx.whoosh);
    final pieces = stages > 1 ? _stagePieces(stage) : level.pieces;
    game.board.showPreview(pieces, wall: level.wall, floor: level.floor);
    _preview.duration = Duration(seconds: level.preview);
    _preview.forward(from: 0);
    _lastTick = -1;
    setState(() => phase = Phase.preview);
  }

  void _onPreviewStatus(AnimationStatus s) {
    if (s == AnimationStatus.completed && phase == Phase.preview) _startBuild();
  }

  Future<void> _startBuild() async {
    _preview.stop();
    AudioService.instance.play(Sfx.whoosh);
    setState(() => _banner = true);
    game.board
      ..reference = _upTo(stage)
      ..refWall = level.wall
      ..refFloor = level.floor
      ..showBuild(session);
    setState(() => phase = Phase.build);
    if (level.tutorial != null && stage == 0) _tutorialStep = level.tutorial!;
    if (level.time > 0 && stage == 0) {
      _timer.duration = Duration(seconds: level.time);
      _timer.forward(from: 0);
    }
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    if (mounted) setState(() => _banner = false);
  }

  void _onTimerTick() {
    if (phase != Phase.build) return;
    final left = ((1 - _timer.value) * level.time).ceil();
    if (left <= 5 && left != _lastTick) {
      _lastTick = left;
      AudioService.instance.play(Sfx.tick);
    }
  }

  void _onTimerStatus(AnimationStatus s) {
    if (s == AnimationStatus.completed && phase == Phase.build) _submit(timeUp: true);
  }

  void _onSessionEvent() {
    final e = session.lastEvent;
    switch (e) {
      case BuildEvent.place:
        AudioService.instance.play(Sfx.place);
        if (store.haptics) HapticFeedback.lightImpact();
      case BuildEvent.move:
        AudioService.instance.play(Sfx.place);
      case BuildEvent.rotate:
        AudioService.instance.play(Sfx.rotate);
      case BuildEvent.paint:
        AudioService.instance.play(Sfx.paint);
      case BuildEvent.remove:
        AudioService.instance.play(Sfx.remove);
      case BuildEvent.undo || BuildEvent.redo || BuildEvent.blocked || BuildEvent.select || null:
        break;
    }
    // Tutorial steps finish when the player performs them.
    final done = switch (_tutorialStep) {
      0 => e == BuildEvent.place,
      1 => e == BuildEvent.move,
      2 => e == BuildEvent.rotate,
      3 => e == BuildEvent.paint,
      _ => false,
    };
    if (done) setState(() => _tutorialStep = -1);
  }

  Future<void> _submit({bool timeUp = false}) async {
    if (phase != Phase.build) return;
    if (stage + 1 < stages && !timeUp) {
      // Next stage of a multi-stage memory puzzle.
      stage++;
      session.selectedId = null;
      _startPreview();
      return;
    }
    _timer.stop();
    final e = evaluate(level, session.pieces, wall: session.wall, floor: session.floor);
    var earned = 0;
    var best = false;
    if (widget.dailyKey != null) {
      final old = store.progress.daily[widget.dailyKey!] ?? -1;
      best = e.percent > old;
      earned = await store.recordDaily(widget.dailyKey!, e.percent, e.passed);
    } else {
      final old = store.progress.records[level.id];
      best = e.passed && (old == null || e.percent > old.percent);
      earned = coinsFor(e, old?.stars ?? 0);
      if (e.passed) await store.recordLevel(level.id, e.stars, e.percent, earned);
    }
    game.board
      ..reference = level.pieces
      ..showCompare(e.cells);
    AudioService.instance.play(e.passed ? Sfx.complete : Sfx.fail);
    if (!mounted) return;
    setState(() {
      result = e;
      coins = earned;
      newBest = best;
      phase = Phase.result;
      _tutorialStep = -1;
    });
  }

  void _pause() {
    _paused = true;
    _preview.stop();
    _timer.stop();
    game.pauseEngine();
    setState(() {});
  }

  void _resume() {
    _paused = false;
    game.resumeEngine();
    if (phase == Phase.preview) _preview.forward();
    if (phase == Phase.build && level.time > 0) _timer.forward();
    setState(() {});
  }

  void _restart() => Navigator.of(context).pushReplacement(appRoute(GameplayScreen(level: level, dailyKey: widget.dailyKey)));

  Future<void> _next() async {
    if (level.id >= LevelLoader.total || widget.dailyKey != null) {
      Navigator.of(context).pop();
      return;
    }
    final next = await LevelLoader.instance.level(level.id + 1);
    if (mounted) await Navigator.of(context).pushReplacement(appRoute(GameplayScreen(level: next)));
  }

  // ---------------------------------------------------------------- hints

  Future<void> _hint(HintKind k) async {
    Navigator.of(context).pop();
    final ref = _upTo(stage);
    final rng = Random();
    Piece? wrong() {
      final bad = ref.where((r) => session.at(r.x, r.y) != r).toList();
      return bad.isEmpty ? null : bad[rng.nextInt(bad.length)];
    }

    final target = k == HintKind.reveal || k == HintKind.spot ? wrong() : null;
    if ((k == HintKind.reveal || k == HintKind.spot) && target == null) {
      _snack('Everything so far is already right!');
      return;
    }
    if (!await store.useHint(free: freeHints)) {
      _snack('No hints left. Earn them with 3-star levels and daily challenges.');
      return;
    }
    switch (k) {
      case HintKind.reveal:
        session.reveal(target!);
      case HintKind.peek:
        game.board.peekLeft = 2.2;
      case HintKind.spot:
        game.board.highlight({(target!.x, target.y)});
        _snack('Something belongs on the glowing tile: a ${target.kind.label.toLowerCase()}.');
      case HintKind.colors:
        game.board.colorPeekLeft = 3.5;
    }
    AudioService.instance.play(Sfx.coin);
    setState(() {});
  }

  void _snack(String m) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(m), duration: const Duration(seconds: 2)));

  void _openHints() => showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (_) => HintSheet(hints: store.progress.hints, free: freeHints, onPick: _hint),
  );

  // ---------------------------------------------------------------- UI

  @override
  Widget build(BuildContext context) {
    final theme = WorldTheme.of(level.world);
    return PopScope(
      canPop: phase == Phase.intro || phase == Phase.result,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_paused) _pause();
      },
      child: Scaffold(
        body: SkyBackdrop(
          world: level.world,
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                _topBar(theme),
                Expanded(
                  child: Stack(
                    children: [
                      Positioned.fill(child: GameWidget(game: game)),
                      if (phase == Phase.preview)
                        Positioned(
                          top: 4,
                          left: 0,
                          right: 0,
                          child: Center(
                            child: ObserveBadge(progress: _preview, seconds: level.preview, stage: stages > 1 ? '${stage + 1}/$stages' : null),
                          ),
                        ),
                      if (phase == Phase.build)
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 8,
                          child: Center(child: SelectionBar(session: session)),
                        ),
                      if (phase == Phase.result && result != null)
                        Positioned(
                          top: 6,
                          left: 0,
                          right: 0,
                          child: Center(
                            child: CompareToggle(original: game.board.showOriginal, onChanged: (v) => setState(() => game.board.showOriginal = v)),
                          ),
                        ),
                      if (_banner) const Positioned.fill(child: IgnorePointer(child: BuildBanner())),
                      if (phase == Phase.build && _tutorialStep >= 0)
                        Positioned(
                          left: 16,
                          right: 16,
                          top: 4,
                          child: TutorialHint(step: _tutorialStep, onClose: () => setState(() => _tutorialStep = -1)),
                        ),
                      if (phase == Phase.preview && level.tutorial == 0) const Positioned(left: 16, right: 16, bottom: 16, child: TutorialHint(step: -1)),
                      if (phase == Phase.result && result?.passed == true && !store.reducedMotion)
                        const Positioned.fill(child: IgnorePointer(child: Confetti())),
                    ],
                  ),
                ),
                _bottom(),
              ],
            ),
          ),
        ),
      ),
    ).withOverlays(
      intro: phase == Phase.intro
          ? IntroCard(level: level, daily: widget.dailyKey != null, onStart: _startPreview, onBack: () => Navigator.of(context).pop())
          : null,
      pause: _paused ? PauseMenu(onResume: _resume, onRestart: _restart, onQuit: () => Navigator.of(context).pop()) : null,
    );
  }

  Widget _topBar(WorldTheme theme) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
    child: Row(
      children: [
        RoundButton(
          icon: phase == Phase.result || phase == Phase.intro ? Icons.close_rounded : Icons.pause_rounded,
          tooltip: phase == Phase.result || phase == Phase.intro ? 'Close' : 'Pause',
          onPressed: phase == Phase.result || phase == Phase.intro ? () => Navigator.of(context).pop() : _pause,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                level.name,
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                widget.dailyKey != null ? 'Daily · ${level.mode.title}' : 'Level ${(level.id - 1) % 20 + 1} · ${level.mode.title}',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.inkSoft),
              ),
            ],
          ),
        ),
        if (phase == Phase.build && level.time > 0) TimerPill(controller: _timer, seconds: level.time),
        if (phase == Phase.build) ...[
          const SizedBox(width: 8),
          RoundButton(
            icon: Icons.lightbulb_rounded,
            tooltip: 'Hints',
            color: const Color(0xFFE0A21A),
            badge: freeHints ? 'free' : '${store.progress.hints}',
            onPressed: _openHints,
          ),
        ],
        if (phase == Phase.preview)
          TextButton(
            onPressed: _startBuild,
            child: const Text("I'm ready", style: TextStyle(fontWeight: FontWeight.w800)),
          ),
      ],
    ),
  );

  Widget _bottom() {
    if (phase == Phase.build) {
      return BuildPanel(
        session: session,
        tray: level.tray,
        objects: !colorMode,
        room: level.isRoom,
        doneLabel: stage + 1 < stages ? 'Next stage' : 'Done',
        onDone: () => _submit(),
      );
    }
    if (phase == Phase.result && result != null) {
      return ResultCard(
        result: result!,
        mode: level.mode,
        coins: coins,
        newBest: newBest,
        isLast: level.id >= LevelLoader.total || widget.dailyKey != null,
        onNext: _next,
        onRetry: _restart,
        onLevels: () => Navigator.of(context).pop(),
      );
    }
    return SizedBox(height: MediaQuery.of(context).padding.bottom + 12);
  }
}

extension on Widget {
  /// Stacks full-screen overlays (intro, pause) above the page.
  Widget withOverlays({Widget? intro, Widget? pause}) => Stack(
    children: [
      this,
      if (intro != null) Positioned.fill(child: intro),
      if (pause != null) Positioned.fill(child: pause),
    ],
  );
}
