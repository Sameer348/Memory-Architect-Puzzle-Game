import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../game/memory_architect_game.dart';
import '../../game/systems/building_system.dart';
import '../../models/level_model.dart';
import '../../models/object_model.dart';
import '../../models/player_progress.dart';
import '../../services/audio_service.dart';
import '../../services/local_storage_service.dart';
import '../../widgets/common.dart';
import '../gameplay/build_panel.dart';

/// Saved designs and a button to start a new one.
class FreeBuildScreen extends StatelessWidget {
  const FreeBuildScreen({super.key});

  Future<void> _new(BuildContext context) async {
    final choice = await showDialog<(int, int)>(context: context, builder: (_) => const _NewDialog());
    if (choice != null && context.mounted) {
      await Navigator.of(context).push(appRoute(FreeBuildEditor(cols: choice.$1, rows: choice.$1, world: choice.$2)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = LocalStorageService.instance;
    return AppPage(
      title: 'Free Build',
      world: 3,
      child: ListenableBuilder(
        listenable: store,
        builder: (context, _) => Constrained(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
            children: [
              SoftCard(
                child: Column(
                  children: [
                    const Text('Build anything you like', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 4),
                    const Text(
                      'No timer, no score. New objects unlock as you explore worlds, or early with coins.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.inkSoft),
                    ),
                    const SizedBox(height: 14),
                    PillButton(label: 'New design', icon: Icons.add_rounded, color: AppColors.lavender, onPressed: () => _new(context)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (store.creations.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Your saved designs will appear here.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.inkSoft),
                  ),
                )
              else
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.9,
                  children: [for (final c in store.creations) _CreationTile(c)],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CreationTile extends StatelessWidget {
  const _CreationTile(this.c);
  final Creation c;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Open ${c.name}',
    child: GestureDetector(
      onTap: () => Navigator.of(context).push(appRoute(FreeBuildEditor(cols: c.cols, rows: c.rows, world: c.world, existing: c))),
      child: SoftCard(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            Expanded(
              child: MiniScene(pieces: c.pieces, cols: c.cols, rows: c.rows, world: c.world, bob: false),
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    c.name,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  tooltip: 'Delete ${c.name}',
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (d) => AlertDialog(
                        title: Text('Delete "${c.name}"?'),
                        content: const Text('This design will be removed from this device. This cannot be undone.'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
                          TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Delete')),
                        ],
                      ),
                    );
                    if (ok == true) await LocalStorageService.instance.deleteCreation(c.id);
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _NewDialog extends StatefulWidget {
  const _NewDialog();

  @override
  State<_NewDialog> createState() => _NewDialogState();
}

class _NewDialogState extends State<_NewDialog> {
  int size = 6, world = 1;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('New design'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Island size', style: TextStyle(fontWeight: FontWeight.w800)),
        Wrap(
          spacing: 6,
          children: [
            for (final s in [5, 6, 7, 8]) ChoiceChip(label: Text('$s×$s'), selected: size == s, onSelected: (_) => setState(() => size = s)),
          ],
        ),
        const SizedBox(height: 10),
        const Text('Scenery', style: TextStyle(fontWeight: FontWeight.w800)),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            for (final w in WorldInfo.all) ChoiceChip(label: Text(w.name), selected: world == w.number, onSelected: (_) => setState(() => world = w.number)),
          ],
        ),
      ],
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
      FilledButton(onPressed: () => Navigator.pop(context, (size, world)), child: const Text('Start')),
    ],
  );
}

/// Relaxed editor: the build board without preview or scoring.
class FreeBuildEditor extends StatefulWidget {
  const FreeBuildEditor({super.key, required this.cols, required this.rows, required this.world, this.existing});
  final int cols, rows, world;
  final Creation? existing;

  @override
  State<FreeBuildEditor> createState() => _FreeBuildEditorState();
}

class _FreeBuildEditorState extends State<FreeBuildEditor> {
  final store = LocalStorageService.instance;
  late final game = MemoryArchitectGame(cols: widget.cols, rows: widget.rows, theme: WorldTheme.of(widget.world), reducedMotion: store.reducedMotion);
  late final session = BuildSession(cols: widget.cols, rows: widget.rows, start: widget.existing?.pieces ?? const []);
  late int _savedCount = session.pieces.length;
  bool _dirty = false;

  @override
  void initState() {
    super.initState();
    game.board.showBuild(session);
    session.addListener(_onEvent);
  }

  void _onEvent() {
    _dirty = true;
    switch (session.lastEvent) {
      case BuildEvent.place || BuildEvent.move:
        AudioService.instance.play(Sfx.place);
      case BuildEvent.rotate:
        AudioService.instance.play(Sfx.rotate);
      case BuildEvent.paint:
        AudioService.instance.play(Sfx.paint);
      case BuildEvent.remove:
        AudioService.instance.play(Sfx.remove);
      default:
        break;
    }
  }

  @override
  void dispose() {
    session.removeListener(_onEvent);
    session.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final ctrl = TextEditingController(text: widget.existing?.name ?? 'My design ${store.creations.length + 1}');
    final name = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Save design'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          maxLength: 24,
          decoration: const InputDecoration(labelText: 'Name'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(d, ctrl.text.trim()), child: const Text('Save')),
        ],
      ),
    );
    ctrl.dispose();
    if (name == null || name.isEmpty) return;
    await store.saveCreation(
      Creation(
        id: widget.existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
        name: name,
        cols: widget.cols,
        rows: widget.rows,
        world: widget.world,
        pieces: [for (final p in session.pieces) p.copyWith(locked: false)],
      ),
    );
    _dirty = false;
    _savedCount = session.pieces.length;
    AudioService.instance.play(Sfx.star);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Saved "$name" ($_savedCount objects)')));
  }

  Future<void> _unlock(ObjKind k) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text('Unlock ${k.label}?'),
        content: Text('Spend ${k.unlockCost} gameplay coins (you have ${store.progress.coins}). It also unlocks for free when you reach world ${k.world}.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Not now')),
          FilledButton(onPressed: store.progress.coins >= k.unlockCost ? () => Navigator.pop(d, true) : null, child: const Text('Unlock')),
        ],
      ),
    );
    if (ok == true && await store.buyKind(k)) {
      AudioService.instance.play(Sfx.coin);
      setState(() {});
    }
  }

  Future<bool> _confirmLeave() async {
    if (!_dirty) return true;
    final leave = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Leave without saving?'),
        content: const Text('Unsaved changes to this design will be lost.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Keep building')),
          TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Leave')),
        ],
      ),
    );
    return leave == true;
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) async {
      if (didPop) return;
      if (await _confirmLeave() && context.mounted) Navigator.of(context).pop();
    },
    child: Scaffold(
      body: SkyBackdrop(
        world: widget.world,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
                child: Row(
                  children: [
                    RoundButton(icon: Icons.arrow_back_rounded, tooltip: 'Back', onPressed: () => Navigator.of(context).maybePop()),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        widget.existing?.name ?? 'Free Build',
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    StatChip(icon: Icons.toll_rounded, value: '${store.progress.coins}', color: AppColors.coral, label: 'coins'),
                    const SizedBox(width: 8),
                    RoundButton(icon: Icons.layers_clear_rounded, tooltip: 'Clear all', onPressed: session.clearAll),
                  ],
                ),
              ),
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(child: GameWidget(game: game)),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 8,
                      child: Center(child: SelectionBar(session: session)),
                    ),
                  ],
                ),
              ),
              BuildPanel(
                session: session,
                tray: ObjKind.values,
                doneLabel: 'Save design',
                onDone: _save,
                isLocked: (k) => !store.isKindUnlocked(k),
                onLockedTap: _unlock,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
