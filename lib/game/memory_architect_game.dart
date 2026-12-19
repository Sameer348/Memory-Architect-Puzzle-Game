import 'dart:ui';

import 'package:flame/game.dart';

import '../app/theme.dart';
import 'components/board_component.dart';

/// Flame side of a level: only the board. Flutter widgets own the HUD.
class MemoryArchitectGame extends FlameGame {
  MemoryArchitectGame({required int cols, required int rows, required WorldTheme theme, bool reducedMotion = false})
    : board = BoardComponent(cols: cols, rows: rows, theme: theme)..reducedMotion = reducedMotion;

  final BoardComponent board;

  @override
  Color backgroundColor() => const Color(0x00000000);

  @override
  Future<void> onLoad() async => add(board);
}
