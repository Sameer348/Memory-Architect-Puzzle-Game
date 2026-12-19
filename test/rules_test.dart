import 'package:flutter_test/flutter_test.dart';
import 'package:memory_architect/game/systems/building_system.dart';
import 'package:memory_architect/game/systems/evaluation_system.dart';
import 'package:memory_architect/models/level_model.dart';
import 'package:memory_architect/models/object_model.dart';

Level lvl(List<Piece> pieces, {GameMode mode = GameMode.classic, int? wall, int? floor}) => Level(
  id: 1,
  world: 1,
  name: 't',
  mode: mode,
  cols: 4,
  rows: 4,
  preview: 5,
  pieces: pieces,
  tray: {for (final p in pieces) p.kind}.toList(),
  wall: wall,
  floor: floor,
);

const bed = Piece(x: 1, y: 1, kind: ObjKind.bed, color: 3, rot: 1);
const lamp = Piece(x: 2, y: 1, kind: ObjKind.lamp, color: 5);

void main() {
  group('evaluation', () {
    test('exact copy is 100% and 3 stars', () {
      final e = evaluate(lvl([bed, lamp]), [bed, lamp]);
      expect(e.percent, 100);
      expect(e.stars, 3);
    });

    test('empty build fails', () {
      final e = evaluate(lvl([bed, lamp]), []);
      expect(e.passed, isFalse);
      expect(e.cells.where((c) => c.verdict == Verdict.missing).length, 2);
    });

    test('wrong colour and rotation cost only part of a piece', () {
      final e = evaluate(lvl([bed, lamp]), [bed.copyWith(color: 0, rot: 0), lamp]);
      expect(e.accuracy, closeTo((0.55 + 1) / 2, 1e-9));
      expect(e.passed, isTrue);
    });

    test('symmetric objects ignore rotation; half-turn roofs match', () {
      const roof = Piece(x: 0, y: 0, kind: ObjKind.roof, color: 1, rot: 1);
      final e = evaluate(lvl([roof, lamp]), [roof.copyWith(rot: 3), lamp.copyWith(rot: 2)]);
      expect(e.percent, 100);
    });

    test('one cell off still earns 60%', () {
      final e = evaluate(lvl([lamp]), [lamp.copyWith(x: 3)]);
      expect(e.accuracy, closeTo(0.6, 1e-9));
      expect(e.cells.single.verdict, Verdict.close);
    });

    test('extras dilute the score', () {
      final e = evaluate(lvl([lamp]), [lamp, const Piece(x: 0, y: 3, kind: ObjKind.rock, color: 0)]);
      expect(e.extras, 1);
      expect(e.accuracy, closeTo(1 / 1.5, 1e-9));
    });

    test('colour mode scores colours only', () {
      final l = lvl([bed, lamp], mode: GameMode.color);
      expect(evaluate(l, [bed, lamp.copyWith(color: 0)]).accuracy, closeTo(0.5, 1e-9));
    });

    test('room mode counts wall and floor', () {
      final l = lvl([lamp], mode: GameMode.room, wall: 2, floor: 4);
      expect(evaluate(l, [lamp], wall: 2, floor: 4).percent, 100);
      expect(evaluate(l, [lamp], wall: 0, floor: 4).accuracy, closeTo(2 / 3, 1e-9));
    });

    test('perfect mode is stricter', () {
      final l = lvl([bed, lamp], mode: GameMode.perfect);
      expect(evaluate(l, [bed.copyWith(color: 0, rot: 0), lamp]).passed, isTrue);
      expect(evaluate(l, [bed.copyWith(color: 0, rot: 0), lamp]).stars, 1);
    });

    test('coins: first win pays fully, replays pay only for new stars', () {
      final e = evaluate(lvl([lamp]), [lamp]);
      expect(coinsFor(e, 0), 40);
      expect(coinsFor(e, 3), 0);
      expect(coinsFor(e, 1), 20);
    });
  });

  group('build session', () {
    test('place, select, rotate, paint, move, delete, undo, redo', () {
      final s = BuildSession(cols: 4, rows: 4)..chooseTray(ObjKind.chair);
      s.tapCell(1, 1);
      expect(s.pieces.single.kind, ObjKind.chair);
      s.rotate();
      s.setPaint(3);
      expect(s.selected!.rot, 1);
      expect(s.selected!.color, 3);
      expect(s.move(s.selectedId!, 2, 2), isTrue);
      expect(s.pieces.single.x, 2);
      s.remove();
      expect(s.pieces, isEmpty);
      s.undo();
      expect(s.pieces.single.x, 2);
      s.undo();
      expect(s.pieces.single.x, 1);
      s.redo();
      expect(s.pieces.single.x, 2);
    });

    test('cannot stack, leave the grid or move locked pieces', () {
      final s = BuildSession(cols: 3, rows: 3, start: [lamp.copyWith(x: 0, y: 0, locked: true)])..chooseTray(ObjKind.rock);
      s.tapCell(1, 0);
      final rock = s.selectedId!;
      expect(s.move(rock, 0, 0), isFalse);
      expect(s.move(rock, 5, 0), isFalse);
      expect(s.move(s.pieces.first.id, 2, 2), isFalse);
      s.tapCell(0, 0);
      s.remove();
      expect(s.pieces.length, 2);
    });

    test('colour mode may repaint locked shapes', () {
      final s = BuildSession(cols: 3, rows: 3, paintLocked: true, start: [lamp.copyWith(locked: true)]);
      s.tapCell(2, 1);
      s.setPaint(1);
      expect(s.pieces.single.color, 1);
    });

    test('reveal replaces a wrong piece with the locked correct one', () {
      final s = BuildSession(cols: 4, rows: 4)..chooseTray(ObjKind.rock);
      s.tapCell(2, 1);
      s.reveal(lamp);
      expect(s.pieces.single.kind, ObjKind.lamp);
      expect(s.pieces.single.locked, isTrue);
      s.undo();
      expect(s.pieces.single.kind, ObjKind.rock);
    });
  });
}
