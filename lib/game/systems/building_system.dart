import 'package:flutter/foundation.dart';

import '../../models/object_model.dart';

enum BuildEvent { place, move, rotate, paint, remove, select, undo, redo, blocked }

class _Snapshot {
  const _Snapshot(this.pieces, this.wall, this.floor);
  final List<Piece> pieces;
  final int? wall, floor;
}

/// Everything the player has built, with undo/redo. Pure state: the Flame
/// board draws it and the Flutter HUD edits it.
class BuildSession extends ChangeNotifier {
  BuildSession({required this.cols, required this.rows, List<Piece> start = const [], this.paintLocked = false, this.wall, this.floor}) {
    for (final p in start) {
      pieces.add(p.copyWith(id: ++_ids));
    }
  }

  final int cols, rows;

  /// Color Memory: locked shapes may still be repainted.
  final bool paintLocked;
  final List<Piece> pieces = [];
  int? wall, floor;

  ObjKind? trayKind;
  int paint = 0;
  int? selectedId;

  /// Last action, for sounds and animation in the UI.
  BuildEvent? lastEvent;

  final _undo = <_Snapshot>[];
  final _redo = <_Snapshot>[];
  int _ids = 0;
  static const _maxHistory = 80;

  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;
  Piece? get selected => selectedId == null ? null : pieces.where((p) => p.id == selectedId).firstOrNull;
  bool inBounds(int x, int y) => x >= 0 && y >= 0 && x < cols && y < rows;
  Piece? at(int x, int y) => pieces.where((p) => p.x == x && p.y == y).firstOrNull;

  void _emit(BuildEvent e) {
    lastEvent = e;
    notifyListeners();
  }

  void _save() {
    _undo.add(_Snapshot(List.of(pieces), wall, floor));
    if (_undo.length > _maxHistory) _undo.removeAt(0);
    _redo.clear();
  }

  void _restore(_Snapshot s) {
    pieces
      ..clear()
      ..addAll(s.pieces);
    wall = s.wall;
    floor = s.floor;
    if (selected == null) selectedId = null;
  }

  void chooseTray(ObjKind? k) {
    trayKind = trayKind == k ? null : k;
    selectedId = null;
    _emit(BuildEvent.select);
  }

  /// Tap on a cell: select what is there, or place the tray object.
  void tapCell(int x, int y) {
    if (!inBounds(x, y)) return;
    final hit = at(x, y);
    if (hit != null) {
      selectedId = selectedId == hit.id ? null : hit.id;
      _emit(BuildEvent.select);
      return;
    }
    final k = trayKind;
    if (k == null) {
      selectedId = null;
      _emit(BuildEvent.select);
      return;
    }
    _save();
    final p = Piece(x: x, y: y, kind: k, color: paint, id: ++_ids);
    pieces.add(p);
    selectedId = p.id;
    _emit(BuildEvent.place);
  }

  /// Drag-and-drop. Returns false when the target is taken or off-grid.
  bool move(int id, int x, int y) {
    final i = pieces.indexWhere((p) => p.id == id);
    if (i < 0) return false;
    final p = pieces[i];
    if (p.x == x && p.y == y) return true;
    if (p.locked || !inBounds(x, y) || at(x, y) != null) {
      _emit(BuildEvent.blocked);
      return false;
    }
    _save();
    pieces[i] = p.copyWith(x: x, y: y);
    selectedId = id;
    _emit(BuildEvent.move);
    return true;
  }

  void rotate() {
    final s = selected;
    if (s == null || s.locked) return;
    _save();
    _replace(s.copyWith(rot: (s.rot + 1) % 4));
    _emit(BuildEvent.rotate);
  }

  /// Sets the brush colour and repaints the selected object.
  void setPaint(int c) {
    paint = c;
    final s = selected;
    if (s == null || s.color == c || (s.locked && !paintLocked)) {
      _emit(BuildEvent.select);
      return;
    }
    _save();
    _replace(s.copyWith(color: c));
    _emit(BuildEvent.paint);
  }

  void remove() {
    final s = selected;
    if (s == null || s.locked) return;
    _save();
    pieces.removeWhere((p) => p.id == s.id);
    selectedId = null;
    _emit(BuildEvent.remove);
  }

  void setWall(int c) {
    if (wall == c) return;
    _save();
    wall = c;
    _emit(BuildEvent.paint);
  }

  void setFloor(int c) {
    if (floor == c) return;
    _save();
    floor = c;
    _emit(BuildEvent.paint);
  }

  /// Hint: puts the correct piece on its cell, locked, replacing what was there.
  void reveal(Piece correct) {
    _save();
    pieces.removeWhere((p) => p.x == correct.x && p.y == correct.y);
    final p = correct.copyWith(id: ++_ids, locked: true);
    pieces.add(p);
    selectedId = null;
    _emit(BuildEvent.place);
  }

  void clearAll() {
    if (pieces.every((p) => p.locked)) return;
    _save();
    pieces.removeWhere((p) => !p.locked);
    selectedId = null;
    _emit(BuildEvent.remove);
  }

  void undo() {
    if (_undo.isEmpty) return;
    _redo.add(_Snapshot(List.of(pieces), wall, floor));
    _restore(_undo.removeLast());
    _emit(BuildEvent.undo);
  }

  void redo() {
    if (_redo.isEmpty) return;
    _undo.add(_Snapshot(List.of(pieces), wall, floor));
    _restore(_redo.removeLast());
    _emit(BuildEvent.redo);
  }

  void _replace(Piece p) {
    final i = pieces.indexWhere((e) => e.id == p.id);
    if (i >= 0) pieces[i] = p;
  }
}
