import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../game/systems/building_system.dart';
import '../../models/object_model.dart';
import '../../widgets/common.dart';

enum _Tab { objects, paint, room }

/// Bottom tool panel: object tray, paint swatches, room colours, undo/redo.
class BuildPanel extends StatefulWidget {
  const BuildPanel({
    super.key,
    required this.session,
    required this.tray,
    required this.doneLabel,
    required this.onDone,
    this.objects = true,
    this.room = false,
    this.isLocked,
    this.onLockedTap,
  });

  final BuildSession session;
  final List<ObjKind> tray;
  final String doneLabel;
  final VoidCallback onDone;
  final bool objects, room;

  /// Free Build: objects not yet unlocked show a coin price.
  final bool Function(ObjKind)? isLocked;
  final void Function(ObjKind)? onLockedTap;

  @override
  State<BuildPanel> createState() => _BuildPanelState();
}

class _BuildPanelState extends State<BuildPanel> {
  late _Tab _tab = widget.objects ? _Tab.objects : _Tab.paint;

  BuildSession get s => widget.session;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: s,
    builder: (context, _) => Container(
      padding: EdgeInsets.fromLTRB(12, 10, 12, 10 + MediaQuery.of(context).padding.bottom * 0.6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.95),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [BoxShadow(color: AppColors.ink.withValues(alpha: 0.12), blurRadius: 24, offset: const Offset(0, -6))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              // Scrolls so three labelled tabs still fit next to undo/redo on 360px phones.
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      if (widget.objects) _tabChip(_Tab.objects, 'Objects', Icons.category_rounded),
                      _tabChip(_Tab.paint, 'Paint', Icons.palette_rounded),
                      if (widget.room) _tabChip(_Tab.room, 'Room', Icons.wallpaper_rounded),
                    ],
                  ),
                ),
              ),
              RoundButton(icon: Icons.undo_rounded, tooltip: 'Undo', size: 42, onPressed: s.canUndo ? s.undo : null),
              const SizedBox(width: 6),
              RoundButton(icon: Icons.redo_rounded, tooltip: 'Redo', size: 42, onPressed: s.canRedo ? s.redo : null),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 88,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: switch (_tab) {
                _Tab.objects => _objects(),
                _Tab.paint => _swatches(s.paint, s.setPaint, key: const ValueKey('paint')),
                _Tab.room => _room(),
              },
            ),
          ),
          const SizedBox(height: 8),
          PillButton(label: widget.doneLabel, icon: Icons.check_rounded, color: AppColors.navy, width: double.infinity, height: 52, onPressed: widget.onDone),
        ],
      ),
    ),
  );

  Widget _tabChip(_Tab t, String label, IconData icon) {
    final on = _tab == t;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Semantics(
        selected: on,
        button: true,
        label: label,
        excludeSemantics: true,
        child: GestureDetector(
          onTap: () {
            tapFeedback();
            setState(() => _tab = t);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(color: on ? AppColors.navy : const Color(0xFFF1EDF8), borderRadius: BorderRadius.circular(20)),
            child: Row(
              children: [
                Icon(icon, size: 18, color: on ? Colors.white : AppColors.inkSoft),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(fontWeight: FontWeight.w800, color: on ? Colors.white : AppColors.inkSoft),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _objects() => ListView.separated(
    key: const ValueKey('objects'),
    scrollDirection: Axis.horizontal,
    itemCount: widget.tray.length,
    separatorBuilder: (_, _) => const SizedBox(width: 8),
    itemBuilder: (context, i) {
      final k = widget.tray[i];
      final on = s.trayKind == k;
      final locked = widget.isLocked?.call(k) ?? false;
      return Semantics(
        button: true,
        selected: on,
        label: locked ? '${k.label}, locked, ${k.unlockCost} coins' : k.label,
        excludeSemantics: true,
        child: GestureDetector(
          onTap: () {
            tapFeedback();
            if (locked) {
              widget.onLockedTap?.call(k);
            } else {
              s.chooseTray(k);
            }
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: 72,
            decoration: BoxDecoration(
              color: on ? const Color(0xFFFFF1D6) : const Color(0xFFF7F4FB),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: on ? AppColors.gold : Colors.transparent, width: 2.5),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Opacity(
                      opacity: locked ? 0.35 : 1,
                      child: ObjectThumb(kind: k, color: s.paint, size: 54),
                    ),
                    Text(
                      k.label,
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
                if (locked)
                  Positioned(
                    top: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(color: AppColors.coral, borderRadius: BorderRadius.circular(8)),
                      child: Text(
                        '${k.unlockCost}',
                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );

  Widget _swatches(int? current, void Function(int) pick, {Key? key, double size = 46}) => Center(
    key: key,
    child: Wrap(
      spacing: 8,
      runSpacing: 6,
      alignment: WrapAlignment.center,
      children: [
        for (var c = 0; c < Palette.count; c++)
          Semantics(
            button: true,
            selected: current == c,
            label: Palette.names[c],
            excludeSemantics: true,
            child: GestureDetector(
              onTap: () => pick(c),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: Palette.colors[c],
                  shape: BoxShape.circle,
                  border: Border.all(color: current == c ? AppColors.ink : Colors.white, width: current == c ? 3.5 : 3),
                  boxShadow: [BoxShadow(color: Palette.colors[c].withValues(alpha: 0.6), blurRadius: current == c ? 12 : 4)],
                ),
                child: current == c ? Icon(Icons.check_rounded, color: c == 6 ? Colors.white : AppColors.ink, size: 20) : null,
              ),
            ),
          ),
      ],
    ),
  );

  Widget _room() => Column(
    key: const ValueKey('room'),
    mainAxisAlignment: MainAxisAlignment.center,
    children: [_roomRow('Walls', s.wall, s.setWall), const SizedBox(height: 6), _roomRow('Floor', s.floor, s.setFloor)],
  );

  Widget _roomRow(String label, int? current, void Function(int) pick) => Row(
    children: [
      SizedBox(
        width: 48,
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
      ),
      Expanded(child: _swatches(current, pick, size: 34)),
    ],
  );
}

/// Floating toolbar for the selected object.
class SelectionBar extends StatelessWidget {
  const SelectionBar({super.key, required this.session, this.allowPaintLocked = false});
  final BuildSession session;
  final bool allowPaintLocked;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: session,
    builder: (context, _) {
      final p = session.selected;
      return AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        transitionBuilder: (c, a) => FadeTransition(
          opacity: a,
          child: ScaleTransition(scale: Tween(begin: 0.9, end: 1.0).animate(a), child: c),
        ),
        child: p == null
            ? const SizedBox(key: ValueKey('none'), height: 52)
            : Container(
                key: ValueKey(p.id),
                height: 52,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                  color: AppColors.navy,
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: [BoxShadow(color: AppColors.navy.withValues(alpha: 0.3), blurRadius: 14, offset: const Offset(0, 6))],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(width: 10),
                    if (p.locked)
                      const Padding(
                        padding: EdgeInsets.only(right: 6),
                        child: Icon(Icons.lock_rounded, color: AppColors.mint, size: 18),
                      ),
                    Text(
                      p.kind.label,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(width: 6),
                    if (!p.locked && p.kind.rotatable) _btn(Icons.rotate_right_rounded, 'Rotate', session.rotate),
                    if (!p.locked) _btn(Icons.delete_outline_rounded, 'Remove', session.remove),
                    _btn(Icons.close_rounded, 'Deselect', () => session.tapCell(p.x, p.y)),
                  ],
                ),
              ),
      );
    },
  );

  Widget _btn(IconData i, String tip, VoidCallback f) => IconButton(
    tooltip: tip,
    onPressed: () {
      tapFeedback();
      f();
    },
    icon: Icon(i, color: Colors.white),
  );
}
